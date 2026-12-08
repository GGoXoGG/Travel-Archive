import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/travel_book_dao.dart';
import '../domain/travel_book_types.dart';

/// Caches photo dimensions and orientation to avoid re-probing disk
/// on every book generation.
class TravelBookPhotoMetricsService {
  final TravelBookDao _dao;

  /// Production keeps this enabled so cached geometry can never outlive the
  /// actual print asset. Tests with synthetic database-only media may disable
  /// it explicitly; doing so is intentionally opt-in and never the app default.
  final bool verifySourceFreshness;

  const TravelBookPhotoMetricsService(
    this._dao, {
    this.verifySourceFreshness = true,
  });

  /// Ensures metrics are cached for the given photo IDs.
  /// Returns all metrics (from cache or freshly probed).
  Future<Map<String, PhotoMetrics>> ensureMetrics(
    List<({String photoId, String localPath, String? thumbnailPath})> photos,
  ) async {
    final photoIds = photos.map((p) => p.photoId).toList();
    final cached = await _dao.getPhotoMetricsBatch(photoIds);
    final cachedMap = {for (final m in cached) m.photoId: m};

    final result = <String, PhotoMetrics>{};
    final missing =
        <({String photoId, String localPath, String? thumbnailPath})>[];

    for (final photo in photos) {
      final existing = cachedMap[photo.photoId];
      PhotoOrientation? cachedOrientation;
      if (existing != null && existing.width > 0 && existing.height > 0) {
        try {
          cachedOrientation = PhotoOrientation.values.byName(
            existing.orientation,
          );
        } catch (_) {
          cachedOrientation = null;
        }
      }

      if (existing != null && cachedOrientation != null) {
        if (!verifySourceFreshness) {
          result[photo.photoId] = PhotoMetrics(
            photoId: existing.photoId,
            width: existing.width,
            height: existing.height,
            orientation: cachedOrientation,
            dominantColorHex: existing.dominantColorHex,
          );
          continue;
        }

        // A metric row is only a cache, never proof that the current print
        // asset still has the same geometry. Two real-world transitions matter
        // for a no-crop book:
        //
        // 1. the original disappears and export falls back to a cropped/square
        //    thumbnail; keeping the old original ratio would create visible
        //    letterboxing even though the layout solver itself is exact;
        // 2. an edited/replaced original keeps the same durable photo id while
        //    its on-disk dimensions change.
        //
        // Prefer the original. Cache freshness is keyed to a deterministic
        // source-revision token derived from the *active path*, file size and
        // modification timestamp. This matters because the schema has no
        // explicit source-path column: a cached square thumbnail must become
        // stale when an older original later reappears, even when that
        // original's mtime predates the cache row. Legacy timestamp-only rows
        // also fail this token comparison once and are repaired lazily.
        final originalPath = await _existingFilePath(photo.localPath);
        final thumbnailPath = await _existingFilePath(photo.thumbnailPath);
        final activePath = originalPath ?? thumbnailPath;
        if (activePath == null) {
          // Never resurrect a deleted/corrupt asset merely because a stale
          // database metric still exists. Media preflight needs the absence to
          // reflow the page instead of reserving a ghost photo slot.
          missing.add(photo);
          continue;
        }
        final activeRevision = await _fileRevisionToken(activePath);
        final needsProbe =
            activeRevision == null || activeRevision != existing.updatedAt;
        if (!needsProbe) {
          result[photo.photoId] = PhotoMetrics(
            photoId: existing.photoId,
            width: existing.width,
            height: existing.height,
            orientation: cachedOrientation,
            dominantColorHex: existing.dominantColorHex,
          );
          continue;
        }
      }
      missing.add(photo);
    }

    // Bound concurrent file probes. A gallery page can contain close to one
    // hundred photos; decoding their headers all at once creates needless
    // file-descriptor and buffer pressure on older phones.
    const probeBatchSize = 6;
    for (var start = 0; start < missing.length; start += probeBatchSize) {
      final batch = missing.skip(start).take(probeBatchSize).toList();
      final probed = await Future.wait(
        batch.map((photo) async {
          // Geometry must describe the asset used for final print. Prefer the
          // original whenever it still exists; thumbnails may be center-cropped
          // or otherwise transformed and can therefore report a different
          // aspect ratio. Only probe the thumbnail as a true media fallback.
          final originalPath = await _existingFilePath(photo.localPath);
          final thumbnailPath = await _existingFilePath(photo.thumbnailPath);
          final path = originalPath ?? thumbnailPath;
          final dimensions = path == null ? null : await _probeDimensions(path);
          final sourceRevision = path == null || dimensions == null
              ? null
              : await _fileRevisionToken(path);
          return (
            photo: photo,
            dimensions: dimensions,
            sourceRevision: sourceRevision,
          );
        }),
      );
      final companions = <TravelBookPhotoMetricsCompanion>[];
      for (final entry in probed) {
        final dimensions = entry.dimensions;
        // A missing/corrupt image is not a square photo. Fabricating 1200x1200
        // metrics here used to let media preflight reserve a perfectly valid
        // looking photo slot that the renderer could never decode, producing
        // an empty panel. Leave the metric absent so preflight can remove
        // the asset and reflow the page.
        if (dimensions == null) continue;
        final (width, height) = dimensions;
        final orientation = PhotoOrientation.fromDimensions(width, height);
        companions.add(
          TravelBookPhotoMetricsCompanion(
            photoId: Value(entry.photo.photoId),
            width: Value(width),
            height: Value(height),
            orientation: Value(orientation.name),
            // `updatedAt` is a cache revision token, not publication metadata.
            // Encoding active source identity here avoids a DB migration while
            // keeping thumbnail/original swaps geometry-safe.
            updatedAt: Value(
              entry.sourceRevision ?? DateTime.now().millisecondsSinceEpoch,
            ),
          ),
        );
        result[entry.photo.photoId] = PhotoMetrics(
          photoId: entry.photo.photoId,
          width: width,
          height: height,
          orientation: orientation,
        );
      }
      await _dao.upsertPhotoMetricsBatch(companions);
    }

    return result;
  }

  /// Get cached metrics for a single photo (returns null if not cached).
  Future<PhotoMetrics?> getMetrics(String photoId) async {
    final row = await _dao.getPhotoMetrics(photoId);
    if (row == null || row.width <= 0 || row.height <= 0) return null;
    PhotoOrientation orientation;
    try {
      orientation = PhotoOrientation.values.byName(row.orientation);
    } catch (_) {
      // Corrupt legacy cache rows are cache misses, not fatal book-generation
      // errors. ensureMetrics() can probe the source again and repair them.
      return null;
    }
    return PhotoMetrics(
      photoId: row.photoId,
      width: row.width,
      height: row.height,
      orientation: orientation,
      dominantColorHex: row.dominantColorHex,
    );
  }

  Future<String?> _existingFilePath(String? raw) async {
    final value = raw?.trim();
    if (value == null || value.isEmpty || value.startsWith('content://')) {
      return null;
    }
    try {
      final path = value.startsWith('file://')
          ? Uri.parse(value).toFilePath()
          : value;
      final file = File(path);
      return await file.exists() && await file.length() > 0 ? path : null;
    } catch (_) {
      return null;
    }
  }

  Future<int?> _fileRevisionToken(String path) async {
    try {
      final file = File(path);
      final stat = await file.stat();
      if (stat.type != FileSystemEntityType.file || stat.size <= 0) return null;

      // FNV-1a-style 63-bit token. Include the normalized active path so a
      // thumbnail and original with coincidentally identical mtime/length are
      // still different cache revisions. The positive 63-bit mask keeps the
      // value safe for SQLite INTEGER on every supported mobile platform.
      const mask = 0x7FFFFFFFFFFFFFFF;
      var hash = 0x6CBF29CE4842223;
      void mixInt(int value) {
        hash ^= value & mask;
        hash = (hash * 0x100000001B3) & mask;
      }

      for (final codeUnit in path.codeUnits) {
        mixInt(codeUnit);
      }
      mixInt(stat.size);
      mixInt(stat.modified.millisecondsSinceEpoch);
      return hash & mask;
    } catch (_) {
      return null;
    }
  }

  /// Probes actual pixel dimensions from a file on disk.
  Future<(int, int)?> _probeDimensions(String path) async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      buffer = await ui.ImmutableBuffer.fromFilePath(path);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      return (descriptor.width, descriptor.height);
    } catch (_) {
      return null;
    } finally {
      descriptor?.dispose();
      buffer?.dispose();
    }
  }
}
