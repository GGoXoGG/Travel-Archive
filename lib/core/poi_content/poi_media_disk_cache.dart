import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'poi_content_models.dart';
import 'poi_content_request_session.dart';
import 'poi_content_store.dart';
import '../performance/performance_diagnostics.dart';
import '../services/provider_log_sanitizer.dart';
import '../services/wikimedia_request_headers.dart';

/// Bounded caches for view-sized Commons previews and explicitly requested
/// full-screen HD derivatives. Unbounded source originals are excluded.
class PoiMediaDiskCache {
  static const maxBytes = 64 * 1024 * 1024;
  static const maxThumbnailBytes = 8 * 1024 * 1024;
  static const maxHighDefinitionBytes = 16 * 1024 * 1024;
  static const maxHighDefinitionCacheBytes = 128 * 1024 * 1024;
  static const previewWidth = 500;
  static const highDefinitionWidth = 1280;

  final PoiContentStore _store;
  final http.Client _client;
  final Future<Directory> Function() _supportDirectory;
  final DateTime Function() _clock;
  final Duration _minimumRequestSpacing;
  final Future<void> Function(Duration) _delay;
  final Map<String, Future<File?>> _inflight = <String, Future<File?>>{};
  final Map<String, Future<File?>> _highDefinitionInflight =
      <String, Future<File?>>{};
  final Map<String, PoiMediaRequestBackoff?> _hostBackoffs =
      <String, PoiMediaRequestBackoff?>{};
  final Set<String> _loadedBackoffHosts = <String>{};
  Future<void> _requestGate = Future<void>.value();

  static const _backoffSchedule = <Duration>[
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 2),
    Duration(minutes: 5),
    Duration(minutes: 10),
  ];

  PoiMediaDiskCache(
    PoiContentStore store, {
    http.Client? client,
    Future<Directory> Function()? supportDirectory,
    DateTime Function()? clock,
    Duration minimumRequestSpacing = const Duration(milliseconds: 750),
    Future<void> Function(Duration)? delay,
  }) : _store = store,
       _client = client ?? http.Client(),
       _supportDirectory = supportDirectory ?? getApplicationSupportDirectory,
       _clock = clock ?? DateTime.now,
       _minimumRequestSpacing = minimumRequestSpacing,
       _delay = delay ?? Future<void>.delayed;

  void dispose() => _client.close();

  Future<File?> thumbnailFile(
    PoiMediaAsset asset, {
    PoiContentRequestSession? session,
  }) {
    final identity = _inflightIdentity(asset, session);
    final existing = _inflight[identity];
    if (existing != null) {
      PerformanceDiagnostics.instant('media', 'thumbnail_inflight_hit');
      return existing;
    }
    final span = PerformanceDiagnostics.begin('media', 'thumbnail_file');
    final future = _loadThumbnail(asset, session: session);
    _inflight[identity] = future;
    future.whenComplete(() {
      if (identical(_inflight[identity], future)) {
        _inflight.remove(identity);
      }
    });
    future.then(
      (file) => span.finish(
        fields: <String, Object?>{
          'available': file != null,
          'outcome': session?.isCancelled == true ? 'cancelled' : 'complete',
        },
      ),
      onError: (Object error, StackTrace _) => span.finish(error: error),
    );
    return future;
  }

  /// Returns a preview only when it is already on disk. This never performs a
  /// network request and is used to assemble an instant full-screen viewer.
  Future<File?> existingThumbnailFile(PoiMediaAsset asset) async {
    final destination = await _destinationFor(asset);
    final cachedPath = asset.thumbnailCachePath?.trim();
    if (cachedPath != null && cachedPath.isNotEmpty) {
      final cached = File(cachedPath);
      if (_sameFile(cached, destination) && await cached.exists()) {
        return cached;
      }
    }
    return await destination.exists() ? destination : null;
  }

  /// Downloads a separate 1280 px Wikimedia derivative on explicit user
  /// request. Preview and HD files have distinct identities and cache paths.
  Future<File?> highDefinitionFile(
    PoiMediaAsset asset, {
    PoiContentRequestSession? session,
  }) {
    final identity = _inflightIdentity(asset, session);
    final existing = _highDefinitionInflight[identity];
    if (existing != null) {
      PerformanceDiagnostics.instant('media', 'hd_inflight_hit');
      return existing;
    }
    final span = PerformanceDiagnostics.begin('media', 'hd_file');
    final future = _loadHighDefinition(asset, session: session);
    _highDefinitionInflight[identity] = future;
    future.whenComplete(() {
      if (identical(_highDefinitionInflight[identity], future)) {
        _highDefinitionInflight.remove(identity);
      }
    });
    future.then(
      (file) => span.finish(
        fields: <String, Object?>{
          'available': file != null,
          'outcome': session?.isCancelled == true ? 'cancelled' : 'complete',
        },
      ),
      onError: (Object error, StackTrace _) => span.finish(error: error),
    );
    return future;
  }

  Future<File?> _loadHighDefinition(
    PoiMediaAsset asset, {
    PoiContentRequestSession? session,
  }) async {
    if (session?.isCancelled == true) return null;
    final destination = await _highDefinitionDestinationFor(asset);
    if (await destination.exists()) {
      PerformanceDiagnostics.instant('media', 'hd_disk_hit');
      PrivacyDiagnostics.event('wikimedia_hd_disk_hit', provider: 'wikimedia');
      try {
        await destination.setLastModified(_clock());
      } on FileSystemException {
        // Cache recency is best effort; the valid image remains usable.
      }
      return destination;
    }

    final uri = _highDefinitionUri(asset);
    if (uri == null) return null;
    PrivacyDiagnostics.event(
      'wikimedia_hd_request_started',
      provider: 'wikimedia',
    );
    final response = await _requestThumbnail(
      uri,
      sourcePageUrl: asset.sourcePageUrl,
      session: session,
    );
    if (session?.isCancelled == true) return null;
    if (response == null ||
        response.statusCode != 200 ||
        response.bodyBytes.isEmpty ||
        response.bodyBytes.length > maxHighDefinitionBytes) {
      PrivacyDiagnostics.event(
        'wikimedia_hd_rejected_response',
        provider: 'wikimedia',
        status: response?.statusCode,
        count: response?.bodyBytes.length,
      );
      return null;
    }
    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
    if (!contentType.startsWith('image/') &&
        !_hasSupportedImageSignature(response.bodyBytes)) {
      return null;
    }

    try {
      await destination.parent.create(recursive: true);
      final temporary = File(
        '${destination.path}.${DateTime.now().microsecondsSinceEpoch}.partial',
      );
      await temporary.writeAsBytes(response.bodyBytes, flush: true);
      if (await destination.exists()) {
        await temporary.delete();
      } else {
        await temporary.rename(destination.path);
      }
      PrivacyDiagnostics.event(
        'wikimedia_hd_saved',
        provider: 'wikimedia',
        count: await destination.length(),
      );
      PerformanceDiagnostics.instant(
        'media',
        'hd_network_saved',
        fields: <String, Object?>{'byteCount': await destination.length()},
      );
      await _trimHighDefinitionCache(destination.parent);
      return destination;
    } on FileSystemException {
      return null;
    }
  }

  /// Warming remains explicit and serialized by the host gate below. The POI
  /// surface itself does not eagerly prefetch pages: the visible image always
  /// gets the first request slot.
  Future<void> prefetchThumbnails(Iterable<PoiMediaAsset> assets) async {
    final pending = <PoiMediaAsset>[];
    final seen = <String>{};
    for (final asset in assets) {
      if (seen.add(asset.assetKey)) pending.add(asset);
    }
    if (pending.isEmpty) return;

    await Future.wait<void>(
      pending.map((asset) async {
        try {
          await thumbnailFile(asset);
        } catch (_) {
          // A visible page retains its own retry affordance. Warming must
          // never surface an asynchronous cache error to the POI route.
        }
      }),
    );
  }

  /// Removes a corrupted or decoder-rejected thumbnail before retrying it.
  /// The next [thumbnailFile] call will use the identifiable Commons request
  /// path again instead of falling back to Flutter's anonymous network image.
  Future<void> invalidateThumbnail(PoiMediaAsset asset) async {
    // A manual retry must not receive the old future back. Its completion
    // handler only removes itself when still current, so a replacement request
    // remains protected from a late older completion.
    _inflight.remove(_mediaIdentity(asset));
    final targets = <File>{
      if (asset.thumbnailCachePath?.trim().isNotEmpty == true)
        File(asset.thumbnailCachePath!.trim()),
      await _destinationFor(asset),
    };
    for (final file in targets) {
      try {
        if (await file.exists()) await file.delete();
      } on FileSystemException {
        // The DB state below is still cleared, so a later request can recover.
      }
    }
    await _store.setThumbnailCache(
      canonicalKey: asset.canonicalKey,
      assetKey: asset.assetKey,
      path: null,
      bytes: null,
    );
  }

  /// Invalidates any stale bytes and starts a genuinely fresh request.
  ///
  /// This intentionally does not wait for an older timed-out socket future.
  /// The cache key is the same file, but the current in-flight entry is
  /// replaced before the new request is registered.
  Future<File?> retryThumbnail(
    PoiMediaAsset asset, {
    PoiContentRequestSession? session,
  }) async {
    _inflight.remove(_inflightIdentity(asset, session));
    try {
      await invalidateThumbnail(asset);
    } catch (_) {
      // The request below can still succeed when Android is briefly holding a
      // stale cache file open or the cache metadata write is interrupted.
    }
    return thumbnailFile(asset, session: session);
  }

  Future<File?> _loadThumbnail(
    PoiMediaAsset asset, {
    PoiContentRequestSession? session,
  }) async {
    if (session?.isCancelled == true) return null;
    final destination = await _destinationFor(asset);
    final cachedPath = asset.thumbnailCachePath?.trim();
    if (cachedPath != null && cachedPath.isNotEmpty) {
      final existing = File(cachedPath);
      if (_sameFile(existing, destination) && await existing.exists()) {
        PerformanceDiagnostics.instant('media', 'thumbnail_metadata_hit');
        PrivacyDiagnostics.event(
          'wikimedia_thumbnail_cache_hit',
          provider: 'wikimedia',
        );
        await _store.setThumbnailCache(
          canonicalKey: asset.canonicalKey,
          assetKey: asset.assetKey,
          path: existing.path,
          bytes: await existing.length(),
        );
        return existing;
      }
      await _store.setThumbnailCache(
        canonicalKey: asset.canonicalKey,
        assetKey: asset.assetKey,
        path: null,
        bytes: null,
      );
    }

    if (await destination.exists()) {
      PerformanceDiagnostics.instant('media', 'thumbnail_disk_hit');
      PrivacyDiagnostics.event(
        'wikimedia_thumbnail_disk_hit',
        provider: 'wikimedia',
      );
      final bytes = await destination.length();
      await _store.setThumbnailCache(
        canonicalKey: asset.canonicalKey,
        assetKey: asset.assetKey,
        path: destination.path,
        bytes: bytes,
      );
      return destination;
    }

    final previewUri = _previewUri(asset);
    if (previewUri == null) return null;
    final response = await _requestThumbnail(
      previewUri,
      sourcePageUrl: asset.sourcePageUrl,
      session: session,
    );
    if (session?.isCancelled == true) return null;
    if (response == null) {
      PrivacyDiagnostics.event(
        'wikimedia_thumbnail_request_failed',
        provider: 'wikimedia',
      );
      return null;
    }
    PrivacyDiagnostics.event(
      'wikimedia_thumbnail_response',
      provider: 'wikimedia',
      status: response.statusCode,
      count: response.bodyBytes.length,
    );
    if (response.statusCode != 200 ||
        response.bodyBytes.isEmpty ||
        response.bodyBytes.length > maxThumbnailBytes) {
      PrivacyDiagnostics.event(
        'wikimedia_thumbnail_rejected_response',
        provider: 'wikimedia',
        status: response.statusCode,
        count: response.bodyBytes.length,
      );
      return null;
    }
    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
    if (!contentType.startsWith('image/') &&
        !_hasSupportedImageSignature(response.bodyBytes)) {
      PrivacyDiagnostics.event(
        'wikimedia_thumbnail_rejected_signature',
        provider: 'wikimedia',
        status: response.statusCode,
      );
      return null;
    }

    try {
      await destination.parent.create(recursive: true);
      final temporary = File(
        '${destination.path}.${DateTime.now().microsecondsSinceEpoch}.partial',
      );
      await temporary.writeAsBytes(response.bodyBytes, flush: true);
      if (await destination.exists()) {
        await temporary.delete();
      } else {
        await temporary.rename(destination.path);
      }
      final bytes = await destination.length();
      await _store.setThumbnailCache(
        canonicalKey: asset.canonicalKey,
        assetKey: asset.assetKey,
        path: destination.path,
        bytes: bytes,
      );
      await _trim();
      PrivacyDiagnostics.event(
        'wikimedia_thumbnail_saved',
        provider: 'wikimedia',
        status: response.statusCode,
        count: bytes,
      );
      PerformanceDiagnostics.instant(
        'media',
        'thumbnail_network_saved',
        fields: <String, Object?>{'byteCount': bytes},
      );
      return destination;
    } on FileSystemException {
      PrivacyDiagnostics.event(
        'wikimedia_thumbnail_write_failed',
        provider: 'wikimedia',
      );
      return null;
    }
  }

  Future<http.Response?> _requestThumbnail(
    Uri uri, {
    required String sourcePageUrl,
    PoiContentRequestSession? session,
  }) async {
    final previous = _requestGate;
    final release = Completer<void>();
    _requestGate = release.future;
    if (session == null) {
      await previous;
    } else {
      await Future.any<void>([previous, session.whenCancelled]);
      if (session.isCancelled) {
        PrivacyDiagnostics.event(
          'wikimedia_thumbnail_cancelled',
          provider: 'wikimedia',
        );
        release.complete();
        return null;
      }
    }
    var issuedNetworkRequest = false;
    try {
      final backoff = await _backoffForHost(uri.host);
      if (backoff != null && backoff.retryAt.isAfter(_clock())) {
        final wait = backoff.retryAt.difference(_clock());
        PrivacyDiagnostics.event(
          'wikimedia_thumbnail_backoff_wait_started',
          provider: 'wikimedia',
          count: wait.inSeconds,
        );
        PrivacyDiagnostics.event(
          'wikimedia_thumbnail_deferred',
          provider: 'wikimedia',
          count: wait.inSeconds,
        );
        return null;
      }

      PrivacyDiagnostics.event(
        'wikimedia_thumbnail_request_started',
        provider: 'wikimedia',
      );
      issuedNetworkRequest = true;
      if (session?.isCancelled == true) return null;
      final headers = <String, String>{
        'User-Agent': WikimediaRequestHeaders.userAgent,
        'Accept': 'image/avif,image/webp,image/png,image/jpeg,image/*;q=0.8',
      };
      final referer = _commonsReferer(sourcePageUrl);
      if (referer != null) headers['Referer'] = referer;
      final request = http.AbortableRequest(
        'GET',
        uri,
        abortTrigger: session?.whenCancelled,
      )..headers.addAll(headers);
      final response = await PerformanceDiagnostics.traceAsync<http.Response>(
        'network',
        'wikimedia_thumbnail',
        () async {
          final streamed = await _client
              .send(request)
              .timeout(const Duration(seconds: 12));
          return http.Response.fromStream(streamed);
        },
        fields: const <String, Object?>{'provider': 'wikimedia'},
        resultFields: (value) => <String, Object?>{
          'status': value.statusCode,
          'bytes': value.bodyBytes.length,
        },
      );
      if (session?.isCancelled == true) return null;
      if (response.statusCode == 429 || response.statusCode == 503) {
        final failureCount = (backoff?.failureCount ?? 0) + 1;
        final retryAt = _retryAt(response.headers['retry-after'], failureCount);
        final nextBackoff = PoiMediaRequestBackoff(
          host: uri.host,
          retryAt: retryAt,
          failureCount: failureCount,
        );
        _hostBackoffs[uri.host] = nextBackoff;
        _loadedBackoffHosts.add(uri.host);
        await _store.writeMediaRequestBackoff(
          host: uri.host,
          retryAt: retryAt,
          failureCount: failureCount,
        );
        final wait = retryAt.difference(_clock());
        PrivacyDiagnostics.event(
          'wikimedia_thumbnail_rate_limited',
          provider: 'wikimedia',
          status: response.statusCode,
          count: wait.inSeconds,
        );
        return response;
      }
      if (response.statusCode == 200 && backoff != null) {
        _hostBackoffs[uri.host] = null;
        _loadedBackoffHosts.add(uri.host);
        await _store.clearMediaRequestBackoff(uri.host);
        PrivacyDiagnostics.event(
          'wikimedia_thumbnail_backoff_cleared',
          provider: 'wikimedia',
        );
      }
      return response;
    } on http.RequestAbortedException {
      PrivacyDiagnostics.event(
        'wikimedia_thumbnail_cancelled',
        provider: 'wikimedia',
      );
      return null;
    } on TimeoutException {
      PrivacyDiagnostics.event(
        'wikimedia_thumbnail_timeout',
        provider: 'wikimedia',
      );
      return null;
    } on http.ClientException {
      PrivacyDiagnostics.event(
        'wikimedia_thumbnail_client_error',
        provider: 'wikimedia',
      );
      return null;
    } finally {
      if (!issuedNetworkRequest ||
          _minimumRequestSpacing <= Duration.zero ||
          session?.isCancelled == true) {
        release.complete();
      } else {
        // Do not delay the image that just completed. Hold only the next CDN
        // request slot so a 1/2/3 image carousel cannot burst upload.wikimedia
        // requests back-to-back and trigger the 429 pattern seen on-device.
        unawaited(
          _delay(_minimumRequestSpacing).then<void>(
            (_) {
              if (!release.isCompleted) release.complete();
            },
            onError: (Object _, StackTrace _) {
              if (!release.isCompleted) release.complete();
            },
          ),
        );
      }
    }
  }

  String _inflightIdentity(
    PoiMediaAsset asset,
    PoiContentRequestSession? session,
  ) {
    final identity = _mediaIdentity(asset);
    return session == null
        ? identity
        : '$identity@${identityHashCode(session)}';
  }

  Future<PoiMediaRequestBackoff?> _backoffForHost(String host) async {
    if (_loadedBackoffHosts.add(host)) {
      _hostBackoffs[host] = await _store.readMediaRequestBackoff(host);
    }
    return _hostBackoffs[host];
  }

  DateTime _retryAt(String? retryAfter, int failureCount) {
    final now = _clock();
    final localRetryAt = now.add(
      _backoffSchedule[(failureCount - 1)
          .clamp(0, _backoffSchedule.length - 1)
          .toInt()],
    );
    final seconds = int.tryParse(retryAfter?.trim() ?? '');
    if (seconds != null) {
      final serverRetryAt = now.add(
        Duration(seconds: seconds.clamp(1, 24 * 60 * 60)),
      );
      return serverRetryAt.isAfter(localRetryAt) ? serverRetryAt : localRetryAt;
    }
    try {
      final parsed = HttpDate.parse(retryAfter ?? '');
      if (parsed.isAfter(localRetryAt)) return parsed;
    } on FormatException {
      // Fall through to the short local cooldown below.
    } on HttpException {
      // HttpDate.parse uses HttpException for an invalid or empty date.
    }
    return localRetryAt;
  }

  Future<File> _destinationFor(PoiMediaAsset asset) async {
    final base = await _supportDirectory();
    final extension = _extensionForMime(asset.mimeType);
    final name = sha256
        .convert('v3-$previewWidth|${_mediaIdentity(asset)}'.codeUnits)
        .toString();
    return File(
      path.join(base.path, 'poi_wikimedia_thumbnails', '$name.$extension'),
    );
  }

  Future<File> _highDefinitionDestinationFor(PoiMediaAsset asset) async {
    final base = await _supportDirectory();
    final extension = _extensionForMime(asset.mimeType);
    final name = sha256
        .convert('hd-$highDefinitionWidth|${_mediaIdentity(asset)}'.codeUnits)
        .toString();
    return File(path.join(base.path, 'poi_wikimedia_hd', '$name.$extension'));
  }

  Uri? _highDefinitionUri(PoiMediaAsset asset) {
    final preview = asset.thumbnailUrl.trim();
    if (preview.isEmpty) return null;
    final replaced = preview.replaceFirstMapped(
      RegExp(r'/[0-9]+px-([^/]+)$'),
      (match) => '/${highDefinitionWidth}px-${match.group(1)}',
    );
    final candidate = replaced == preview ? asset.originalUrl.trim() : replaced;
    final uri = Uri.tryParse(candidate);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return uri;
  }

  Uri? _previewUri(PoiMediaAsset asset) =>
      _derivativeUri(asset, width: previewWidth);

  String? _commonsReferer(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'commons.wikimedia.org') {
      return null;
    }
    return uri.toString();
  }

  Uri? _derivativeUri(PoiMediaAsset asset, {required int width}) {
    final preview = asset.thumbnailUrl.trim();
    if (preview.isEmpty) return null;
    final replaced = preview.replaceFirstMapped(
      RegExp(r'/[0-9]+px-([^/]+)$'),
      (match) => '/${width}px-${match.group(1)}',
    );
    final uri = Uri.tryParse(replaced);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return uri;
  }

  bool _sameFile(File left, File right) =>
      path.normalize(left.absolute.path) == path.normalize(right.absolute.path);

  Future<void> _trimHighDefinitionCache(Directory directory) async {
    List<File> files;
    try {
      files = await directory
          .list()
          .where((entry) => entry is File && !entry.path.endsWith('.partial'))
          .cast<File>()
          .toList();
    } on FileSystemException {
      return;
    }
    final entries = <({File file, int bytes, DateTime modified})>[];
    var total = 0;
    for (final file in files) {
      try {
        final stat = await file.stat();
        total += stat.size;
        entries.add((file: file, bytes: stat.size, modified: stat.modified));
      } on FileSystemException {
        // A concurrent eviction may remove a file between list and stat.
      }
    }
    entries.sort((left, right) => left.modified.compareTo(right.modified));
    for (final entry in entries) {
      if (total <= maxHighDefinitionCacheBytes) break;
      try {
        await entry.file.delete();
        total -= entry.bytes;
      } on FileSystemException {
        // Continue trimming other old entries.
      }
    }
  }

  String _mediaIdentity(PoiMediaAsset asset) {
    final sha = asset.sha1?.trim().toLowerCase();
    if (sha != null && sha.isNotEmpty) return 'sha1:$sha';
    return 'url:${asset.originalUrl.trim()}';
  }

  Future<void> _trim() async {
    final entries = await _store.cachedMediaFilesByLeastRecentUse();
    var total = 0;
    final existing = <PoiCachedMediaFile>[];
    for (final entry in entries) {
      final file = File(entry.path);
      if (!await file.exists()) {
        await _store.setThumbnailCache(
          canonicalKey: entry.canonicalKey,
          assetKey: entry.assetKey,
          path: null,
          bytes: null,
        );
        continue;
      }
      final bytes = entry.bytes > 0 ? entry.bytes : await file.length();
      total += bytes;
      existing.add(
        PoiCachedMediaFile(
          canonicalKey: entry.canonicalKey,
          assetKey: entry.assetKey,
          path: entry.path,
          bytes: bytes,
        ),
      );
    }
    for (final entry in existing) {
      if (total <= maxBytes) break;
      try {
        await File(entry.path).delete();
      } on FileSystemException {
        continue;
      }
      total -= entry.bytes;
      await _store.setThumbnailCache(
        canonicalKey: entry.canonicalKey,
        assetKey: entry.assetKey,
        path: null,
        bytes: null,
      );
    }
  }

  String _extensionForMime(String mime) => switch (mime) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    'image/gif' => 'gif',
    _ => 'jpg',
  };

  bool _hasSupportedImageSignature(List<int> bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff) {
      return true;
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0d &&
        bytes[5] == 0x0a &&
        bytes[6] == 0x1a &&
        bytes[7] == 0x0a) {
      return true;
    }
    if (bytes.length >= 6 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x38 &&
        (bytes[4] == 0x37 || bytes[4] == 0x39) &&
        bytes[5] == 0x61) {
      return true;
    }
    return bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50;
  }
}
