import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'poi_content_models.dart';

/// Disposable VNext POI content/media cache.
///
/// The cache is intentionally a separate SQLite database under application
/// support. It is never part of AppDatabase and is therefore naturally
/// excluded from user backup/restore.
class PoiContentStore {
  static const int _schemaVersion = 3;
  static const int _textBudgetBytes = 16 * 1024 * 1024;
  static const Duration _cacheTtl = Duration(days: 30);

  final int Function() _now;
  final Future<Directory> Function() _supportDirectory;
  final String? _pathOverride;
  Database? _database;
  Future<Database>? _opening;

  PoiContentStore({
    int Function()? now,
    Future<Directory> Function()? supportDirectory,
    String? pathOverride,
  }) : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch),
       _supportDirectory = supportDirectory ?? getApplicationSupportDirectory,
       _pathOverride = pathOverride;

  Future<Database> _db() {
    final open = _opening;
    if (open != null) return open;
    final future = _open();
    _opening = future;
    return future;
  }

  Future<Database> _open() async {
    final dbPath =
        _pathOverride ??
        path.join((await _supportDirectory()).path, 'geo_cache.db');
    await Directory(path.dirname(dbPath)).create(recursive: true);
    final db = sqlite3.open(dbPath);
    db.execute('PRAGMA busy_timeout=5000');
    db.execute('PRAGMA journal_mode=WAL');
    db.execute('PRAGMA synchronous=NORMAL');
    db.execute('PRAGMA auto_vacuum=INCREMENTAL');
    _ensureSchema(db);
    _database = db;
    return db;
  }

  void _ensureSchema(Database db) {
    final version = db.select('PRAGMA user_version').first.values.first as int;
    if (version != 0 && version != _schemaVersion) {
      // Disposable cache: incompatible revisions are recreated rather than
      // migrated or mixed with user-truth history.
      for (final table in const [
        'provider_host_backoff',
        'media_file_cache',
        'commons_asset_cache',
        'poi_media_route_overrides',
        'wikipedia_route_overrides',
        'poi_text_cache',
        'cache_meta',
      ]) {
        db.execute('DROP TABLE IF EXISTS $table');
      }
    }
    db.execute('''CREATE TABLE IF NOT EXISTS cache_meta(
      key TEXT NOT NULL PRIMARY KEY,value TEXT NOT NULL) WITHOUT ROWID''');
    db.execute('''CREATE TABLE IF NOT EXISTS poi_text_cache(
      poi_stable_id TEXT NOT NULL,requested_locale TEXT NOT NULL,
      resolved_locale TEXT NOT NULL,source_kind INTEGER NOT NULL,title TEXT,
      body TEXT,source_url TEXT,fetched_at INTEGER NOT NULL,expires_at INTEGER NOT NULL,
      last_accessed_at INTEGER NOT NULL,byte_length INTEGER NOT NULL DEFAULT 0,
      failure_code TEXT,retry_at INTEGER,
      PRIMARY KEY(poi_stable_id,requested_locale)) WITHOUT ROWID''');
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_text_cache_lru ON poi_text_cache(last_accessed_at,poi_stable_id)',
    );
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_text_cache_expiry ON poi_text_cache(expires_at,poi_stable_id)',
    );
    db.execute('''CREATE TABLE IF NOT EXISTS wikipedia_route_overrides(
      poi_stable_id TEXT NOT NULL,locale TEXT NOT NULL,page_id INTEGER,title TEXT,
      fetched_at INTEGER NOT NULL,expires_at INTEGER NOT NULL,failure_code TEXT,
      retry_at INTEGER,PRIMARY KEY(poi_stable_id,locale)) WITHOUT ROWID''');
    db.execute(
      '''CREATE TABLE IF NOT EXISTS poi_media_route_overrides(
      poi_stable_id TEXT NOT NULL,position INTEGER NOT NULL CHECK(position BETWEEN 0 AND 4),
      commons_page_id INTEGER NOT NULL CHECK(commons_page_id > 0),fetched_at INTEGER NOT NULL,expires_at INTEGER NOT NULL,
      PRIMARY KEY(poi_stable_id,position),UNIQUE(poi_stable_id,commons_page_id)) WITHOUT ROWID''',
    );
    db.execute(
      '''CREATE TABLE IF NOT EXISTS commons_asset_cache(
      commons_page_id INTEGER NOT NULL PRIMARY KEY,file_title TEXT NOT NULL,
      thumbnail_url TEXT NOT NULL,original_url TEXT NOT NULL,source_page_url TEXT NOT NULL,
      mime_type TEXT NOT NULL,width INTEGER NOT NULL,height INTEGER NOT NULL,sha1 TEXT,
      author TEXT,credit TEXT,description TEXT,license_name TEXT,license_url TEXT,
      attribution_required INTEGER NOT NULL DEFAULT 1 CHECK(attribution_required IN (0,1)),
      fetched_at INTEGER NOT NULL,expires_at INTEGER NOT NULL,last_accessed_at INTEGER NOT NULL)''',
    );
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_commons_cache_lru ON commons_asset_cache(last_accessed_at,commons_page_id)',
    );
    db.execute(
      '''CREATE TABLE IF NOT EXISTS media_file_cache(
      commons_page_id INTEGER NOT NULL PRIMARY KEY,local_path TEXT NOT NULL,
      byte_length INTEGER NOT NULL,sha1 TEXT,cached_at INTEGER NOT NULL,
      expires_at INTEGER NOT NULL,last_accessed_at INTEGER NOT NULL,etag TEXT,last_modified TEXT)''',
    );
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_media_file_lru ON media_file_cache(last_accessed_at,commons_page_id)',
    );
    db.execute('''CREATE TABLE IF NOT EXISTS provider_host_backoff(
      provider_key TEXT NOT NULL,host TEXT NOT NULL,failure_count INTEGER NOT NULL,
      retry_at INTEGER NOT NULL,updated_at INTEGER NOT NULL,
      PRIMARY KEY(provider_key,host)) WITHOUT ROWID''');
    db.execute('PRAGMA user_version=$_schemaVersion');
  }

  Future<CanonicalPoi?> readCanonicalPoi(String poiId) async {
    final db = await _db();
    final rows = db.select('SELECT value FROM cache_meta WHERE key=?', [
      'identity:$poiId',
    ]);
    if (rows.isEmpty) return null;
    try {
      final raw =
          jsonDecode(rows.first['value'] as String) as Map<String, dynamic>;
      return CanonicalPoi(
        poiId: poiId,
        canonicalKey: raw['canonicalKey'] as String? ?? 'poi:$poiId',
        wikidataId: raw['wikidataId'] as String?,
        commonsCategory: raw['commonsCategory'] as String?,
        resolutionSource: raw['resolutionSource'] as String? ?? 'geo_vnext',
        resolvedAt: raw['resolvedAt'] as int? ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> upsertCanonicalPoi(CanonicalPoi poi) async {
    final db = await _db();
    db.execute(
      'INSERT INTO cache_meta(key,value) VALUES(?,?) ON CONFLICT(key) DO UPDATE SET value=excluded.value',
      [
        'identity:${poi.poiId}',
        jsonEncode({
          'canonicalKey': poi.canonicalKey,
          'wikidataId': poi.wikidataId,
          'commonsCategory': poi.commonsCategory,
          'resolutionSource': poi.resolutionSource,
          'resolvedAt': poi.resolvedAt,
        }),
      ],
    );
  }

  Future<StoredPoiContent?> readContent({
    required String canonicalKey,
    required String requestedLanguage,
  }) async {
    final db = await _db();
    final stableId = _stableId(canonicalKey);
    final locale = _locale(requestedLanguage);
    final rows = db.select(
      '''SELECT * FROM poi_text_cache
      WHERE poi_stable_id=? AND requested_locale=? LIMIT 1''',
      [stableId, locale],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final now = _now();
    db.execute(
      'UPDATE poi_text_cache SET last_accessed_at=? WHERE poi_stable_id=? AND requested_locale=?',
      [now, stableId, locale],
    );
    final failure = row['failure_code'] as String?;
    final title = row['title'] as String?;
    final body = row['body'] as String?;
    final hasContent =
        (title?.trim().isNotEmpty ?? false) ||
        (body?.trim().isNotEmpty ?? false);
    final status = failure == '__empty__'
        ? PoiContentStatus.empty
        : failure != null
        ? PoiContentStatus.retryableError
        : PoiContentStatus.ready;
    final content = hasContent
        ? PoiContent(
            canonicalKey: canonicalKey,
            requestedLanguage: locale,
            resolvedLanguage: row['resolved_locale'] as String,
            languageOrigin: (row['resolved_locale'] as String) == locale
                ? PoiContentLanguageOrigin.exact
                : PoiContentLanguageOrigin.englishFallback,
            title: title,
            body: body,
            source: (row['source_kind'] as int) == 1 ? 'wikipedia' : 'wikidata',
            sourceUrl: row['source_url'] as String?,
            fetchedAt: row['fetched_at'] as int,
            expiresAt: row['expires_at'] as int,
          )
        : null;
    return StoredPoiContent(
      status: status,
      content: content,
      expiresAt: row['expires_at'] as int,
      retryAt: row['retry_at'] as int?,
      failureCode: failure == '__empty__' ? null : failure,
    );
  }

  Future<void> writeContent({
    required String canonicalKey,
    required String requestedLanguage,
    required PoiContentStatus status,
    PoiContent? content,
    required int expiresAt,
    int? retryAt,
    String? failureCode,
  }) async {
    final db = await _db();
    final stableId = _stableId(canonicalKey);
    final locale = _locale(requestedLanguage);
    final now = _now();
    final title = content?.title;
    final body = content?.body;
    final byteLength = utf8.encode('${title ?? ''}${body ?? ''}').length;
    final failure = switch (status) {
      PoiContentStatus.ready => null,
      PoiContentStatus.empty => '__empty__',
      PoiContentStatus.retryableError => failureCode ?? 'retryable_error',
    };
    db.execute(
      '''INSERT INTO poi_text_cache(
      poi_stable_id,requested_locale,resolved_locale,source_kind,title,body,source_url,
      fetched_at,expires_at,last_accessed_at,byte_length,failure_code,retry_at)
      VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)
      ON CONFLICT(poi_stable_id,requested_locale) DO UPDATE SET
      resolved_locale=excluded.resolved_locale,source_kind=excluded.source_kind,
      title=excluded.title,body=excluded.body,source_url=excluded.source_url,
      fetched_at=excluded.fetched_at,expires_at=excluded.expires_at,
      last_accessed_at=excluded.last_accessed_at,byte_length=excluded.byte_length,
      failure_code=excluded.failure_code,retry_at=excluded.retry_at''',
      [
        stableId,
        locale,
        content?.resolvedLanguage ?? locale,
        content?.source == 'wikipedia' ? 1 : 2,
        title,
        body,
        content?.sourceUrl,
        content?.fetchedAt ?? now,
        expiresAt,
        now,
        byteLength,
        failure,
        retryAt,
      ],
    );
    _trimText(db);
  }

  Future<List<PoiMediaAsset>> readMedia(String canonicalKey) async {
    final db = await _db();
    final stableId = _stableId(canonicalKey);
    final now = _now();
    final rows = db.select(
      '''SELECT r.position,r.commons_page_id,a.*,
      f.local_path,f.byte_length AS file_bytes
      FROM poi_media_route_overrides r
      JOIN commons_asset_cache a ON a.commons_page_id=r.commons_page_id
      LEFT JOIN media_file_cache f ON f.commons_page_id=r.commons_page_id
      WHERE r.poi_stable_id=? AND r.expires_at>?
      ORDER BY r.position ASC''',
      [stableId, now],
    );
    for (final row in rows) {
      db.execute(
        'UPDATE commons_asset_cache SET last_accessed_at=? WHERE commons_page_id=?',
        [now, row['commons_page_id']],
      );
      if (row['local_path'] != null) {
        db.execute(
          'UPDATE media_file_cache SET last_accessed_at=? WHERE commons_page_id=?',
          [now, row['commons_page_id']],
        );
      }
    }
    return rows
        .map((row) => _mediaFromRow(canonicalKey, row))
        .toList(growable: false);
  }

  Future<void> replaceMedia(
    String canonicalKey,
    Iterable<PoiMediaAsset> assets,
  ) async {
    final db = await _db();
    db.execute('BEGIN IMMEDIATE');
    try {
      _replaceMedia(db, canonicalKey, assets);
      db.execute('COMMIT');
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }

  Future<void> writeContentAndReplaceMedia({
    required String canonicalKey,
    required String requestedLanguage,
    required PoiContentStatus status,
    PoiContent? content,
    required int expiresAt,
    required Iterable<PoiMediaAsset> media,
    int? retryAt,
    String? failureCode,
  }) async {
    await writeContent(
      canonicalKey: canonicalKey,
      requestedLanguage: requestedLanguage,
      status: status,
      content: content,
      expiresAt: expiresAt,
      retryAt: retryAt,
      failureCode: failureCode,
    );
    await replaceMedia(canonicalKey, media);
  }

  void _replaceMedia(
    Database db,
    String canonicalKey,
    Iterable<PoiMediaAsset> assets,
  ) {
    final stableId = _stableId(canonicalKey);
    final now = _now();
    db.execute('DELETE FROM poi_media_route_overrides WHERE poi_stable_id=?', [
      stableId,
    ]);
    var position = 0;
    for (final asset in assets.take(5)) {
      final pageId = _pageId(asset.assetKey);
      db.execute(
        '''INSERT INTO commons_asset_cache(
        commons_page_id,file_title,thumbnail_url,original_url,source_page_url,mime_type,
        width,height,sha1,author,credit,description,license_name,license_url,
        attribution_required,fetched_at,expires_at,last_accessed_at)
        VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)
        ON CONFLICT(commons_page_id) DO UPDATE SET
        file_title=excluded.file_title,thumbnail_url=excluded.thumbnail_url,
        original_url=excluded.original_url,source_page_url=excluded.source_page_url,
        mime_type=excluded.mime_type,width=excluded.width,height=excluded.height,
        sha1=excluded.sha1,author=excluded.author,credit=excluded.credit,
        description=excluded.description,license_name=excluded.license_name,
        license_url=excluded.license_url,attribution_required=excluded.attribution_required,
        fetched_at=excluded.fetched_at,expires_at=excluded.expires_at,
        last_accessed_at=excluded.last_accessed_at''',
        [
          pageId,
          asset.fileTitle,
          asset.thumbnailUrl,
          asset.originalUrl,
          asset.sourcePageUrl,
          asset.mimeType,
          asset.width,
          asset.height,
          asset.sha1,
          asset.author,
          asset.credit,
          asset.description,
          asset.licenseName,
          asset.licenseUrl,
          asset.attributionRequired ? 1 : 0,
          asset.fetchedAt,
          asset.expiresAt,
          now,
        ],
      );
      db.execute(
        '''INSERT INTO poi_media_route_overrides(
        poi_stable_id,position,commons_page_id,fetched_at,expires_at)
        VALUES(?,?,?,?,?)''',
        [stableId, position, pageId, asset.fetchedAt, asset.expiresAt],
      );
      position++;
    }
  }

  Future<void> setThumbnailCache({
    required String canonicalKey,
    required String assetKey,
    required String? path,
    required int? bytes,
  }) async {
    final db = await _db();
    final pageId = _pageId(assetKey);
    if (path == null || path.trim().isEmpty) {
      db.execute('DELETE FROM media_file_cache WHERE commons_page_id=?', [
        pageId,
      ]);
      return;
    }
    final now = _now();
    db.execute(
      '''INSERT INTO media_file_cache(
      commons_page_id,local_path,byte_length,sha1,cached_at,expires_at,last_accessed_at)
      VALUES(?,?,?,?,?,?,?) ON CONFLICT(commons_page_id) DO UPDATE SET
      local_path=excluded.local_path,byte_length=excluded.byte_length,
      cached_at=excluded.cached_at,expires_at=excluded.expires_at,
      last_accessed_at=excluded.last_accessed_at''',
      [
        pageId,
        path,
        bytes ?? 0,
        null,
        now,
        now + _cacheTtl.inMilliseconds,
        now,
      ],
    );
  }

  Future<PoiMediaRequestBackoff?> readMediaRequestBackoff(String host) async {
    final db = await _db();
    final rows = db.select(
      '''SELECT host,retry_at,failure_count FROM provider_host_backoff
      WHERE provider_key='wikimedia' AND host=? LIMIT 1''',
      [host],
    );
    if (rows.isEmpty) return null;
    return PoiMediaRequestBackoff(
      host: host,
      retryAt: DateTime.fromMillisecondsSinceEpoch(
        rows.first['retry_at'] as int,
      ),
      failureCount: rows.first['failure_count'] as int,
    );
  }

  Future<void> writeMediaRequestBackoff({
    required String host,
    required DateTime retryAt,
    required int failureCount,
  }) async {
    final db = await _db();
    db.execute(
      '''INSERT INTO provider_host_backoff(provider_key,host,failure_count,retry_at,updated_at)
      VALUES('wikimedia',?,?,?,?) ON CONFLICT(provider_key,host) DO UPDATE SET
      failure_count=excluded.failure_count,retry_at=excluded.retry_at,updated_at=excluded.updated_at''',
      [host, failureCount, retryAt.millisecondsSinceEpoch, _now()],
    );
  }

  Future<void> clearMediaRequestBackoff(String host) async {
    final db = await _db();
    db.execute(
      "DELETE FROM provider_host_backoff WHERE provider_key='wikimedia' AND host=?",
      [host],
    );
  }

  Future<List<PoiCachedMediaFile>> cachedMediaFilesByLeastRecentUse() async {
    final db = await _db();
    final rows = db.select(
      '''SELECT f.commons_page_id,f.local_path,f.byte_length,r.poi_stable_id
      FROM media_file_cache f LEFT JOIN poi_media_route_overrides r
      ON r.commons_page_id=f.commons_page_id
      ORDER BY f.last_accessed_at ASC,f.cached_at ASC''',
    );
    return rows
        .map(
          (row) => PoiCachedMediaFile(
            canonicalKey: 'poi:${row['poi_stable_id'] ?? ''}',
            assetKey: 'commons:${row['commons_page_id']}',
            path: row['local_path'] as String,
            bytes: row['byte_length'] as int,
          ),
        )
        .toList(growable: false);
  }

  Future<void> maintain({int batchSize = 64}) async {
    final db = await _db();
    final now = _now();
    db.execute(
      'DELETE FROM poi_text_cache WHERE (poi_stable_id,requested_locale) IN (SELECT poi_stable_id,requested_locale FROM poi_text_cache WHERE expires_at<? ORDER BY expires_at LIMIT ?)',
      [now, batchSize],
    );
    db.execute(
      'DELETE FROM wikipedia_route_overrides WHERE (poi_stable_id,locale) IN (SELECT poi_stable_id,locale FROM wikipedia_route_overrides WHERE expires_at<? ORDER BY expires_at LIMIT ?)',
      [now, batchSize],
    );
    db.execute(
      'DELETE FROM poi_media_route_overrides WHERE (poi_stable_id,position) IN (SELECT poi_stable_id,position FROM poi_media_route_overrides WHERE expires_at<? ORDER BY expires_at LIMIT ?)',
      [now, batchSize],
    );
    db.execute('PRAGMA incremental_vacuum(32)');
    _trimText(db, batchSize: batchSize);
  }

  void _trimText(Database db, {int batchSize = 64}) {
    final total =
        db
                .select(
                  'SELECT COALESCE(SUM(byte_length),0) AS bytes FROM poi_text_cache',
                )
                .first['bytes']
            as int;
    var excess = total - _textBudgetBytes;
    if (excess <= 0) return;
    final rows = db.select(
      'SELECT poi_stable_id,requested_locale,byte_length FROM poi_text_cache ORDER BY last_accessed_at ASC LIMIT ?',
      [batchSize],
    );
    for (final row in rows) {
      if (excess <= 0) break;
      db.execute(
        'DELETE FROM poi_text_cache WHERE poi_stable_id=? AND requested_locale=?',
        [row['poi_stable_id'], row['requested_locale']],
      );
      excess -= row['byte_length'] as int;
    }
  }

  PoiMediaAsset _mediaFromRow(String canonicalKey, Row row) => PoiMediaAsset(
    canonicalKey: canonicalKey,
    assetKey: 'commons:${row['commons_page_id']}',
    position: row['position'] as int,
    origin: 'wikimedia_commons',
    fileTitle: row['file_title'] as String,
    thumbnailUrl: row['thumbnail_url'] as String,
    originalUrl: row['original_url'] as String,
    sourcePageUrl: row['source_page_url'] as String,
    mimeType: row['mime_type'] as String,
    width: row['width'] as int,
    height: row['height'] as int,
    sha1: row['sha1'] as String?,
    author: row['author'] as String?,
    credit: row['credit'] as String?,
    description: row['description'] as String?,
    licenseName: (row['license_name'] as String?) ?? 'Unknown',
    licenseUrl: row['license_url'] as String?,
    attributionRequired: (row['attribution_required'] as int) != 0,
    thumbnailCachePath: row['local_path'] as String?,
    thumbnailCacheBytes: row['file_bytes'] as int?,
    fetchedAt: row['fetched_at'] as int,
    expiresAt: row['expires_at'] as int,
  );

  String _stableId(String canonicalKey) => canonicalKey.startsWith('poi:')
      ? canonicalKey.substring(4)
      : canonicalKey;
  String _locale(String value) {
    final normalized = value.trim().toLowerCase();
    return normalized.isEmpty ? 'en' : normalized;
  }

  int _pageId(String assetKey) {
    if (assetKey.startsWith('commons:')) {
      final parsed = int.tryParse(assetKey.substring(8));
      if (parsed != null) return parsed;
    }
    final digest = sha256.convert(utf8.encode(assetKey)).bytes;
    var value = 0;
    for (final byte in digest.take(7)) {
      value = (value << 8) | byte;
    }
    return value & 0x7fffffffffffffff;
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    _opening = null;
    db?.close();
  }
}

class PoiMediaRequestBackoff {
  final String host;
  final DateTime retryAt;
  final int failureCount;
  const PoiMediaRequestBackoff({
    required this.host,
    required this.retryAt,
    required this.failureCount,
  });
}

class StoredPoiContent {
  final PoiContentStatus status;
  final PoiContent? content;
  final int expiresAt;
  final int? retryAt;
  final String? failureCode;
  const StoredPoiContent({
    required this.status,
    this.content,
    required this.expiresAt,
    this.retryAt,
    this.failureCode,
  });
  bool isFreshAt(int now) => expiresAt > now;
  bool retryBlockedAt(int now) => retryAt != null && retryAt! > now;
}

class PoiCachedMediaFile {
  final String canonicalKey;
  final String assetKey;
  final String path;
  final int bytes;
  const PoiCachedMediaFile({
    required this.canonicalKey,
    required this.assetKey,
    required this.path,
    required this.bytes,
  });
}
