import 'dart:collection';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart';

import '../../../database/app_database.dart';
import '../../../../features/travel_book_v2/application/travel_book_photo_metrics_service.dart';
import 'selected_poi_memory_preview_models.dart';

abstract interface class SelectedPoiMemoryPreviewRepository {
  Future<SelectedPoiMemoryPreviewData?> load({
    required String poiStableId,
    required String poiName,
    int mediaRevision = 0,
  });
}

/// Personal-media-only lookup. Provider/Wikipedia tables are intentionally
/// absent from this query and cannot activate the selected-memory surface.
class DatabaseSelectedPoiMemoryPreviewRepository
    implements SelectedPoiMemoryPreviewRepository {
  DatabaseSelectedPoiMemoryPreviewRepository({
    required AppDatabase database,
    required TravelBookPhotoMetricsService metrics,
  }) : _database = database,
       _metrics = metrics;

  final AppDatabase _database;
  final TravelBookPhotoMetricsService _metrics;
  static const int _cacheLimit = 64;
  final LinkedHashMap<String, SelectedPoiMemoryPreviewData?> _cache =
      LinkedHashMap<String, SelectedPoiMemoryPreviewData?>();

  @override
  Future<SelectedPoiMemoryPreviewData?> load({
    required String poiStableId,
    required String poiName,
    int mediaRevision = 0,
  }) async {
    final id = poiStableId.trim();
    if (id.isEmpty) return null;
    final cacheKey = '$id\u001f$mediaRevision';
    if (_cache.containsKey(cacheKey)) {
      final cached = _cache.remove(cacheKey);
      _cache[cacheKey] = cached;
      return cached;
    }
    final rows = await _database
        .customSelect(
          '''
      SELECT ph.id photo_id, ph.memory_entry_id memory_id,
             ph.local_path, ph.thumbnail_path, ph.created_at,
             m.entry_date_time
      FROM memory_geo_links g INDEXED BY idx_memory_geo_reference
      JOIN memory_entries m ON m.id = g.memory_id
      JOIN photos ph ON ph.memory_entry_id = m.id
      WHERE g.reference_poi_stable_id = ?
      UNION ALL
      SELECT ph.id photo_id, ph.memory_entry_id memory_id,
             ph.local_path, ph.thumbnail_path, ph.created_at,
             m.entry_date_time
      FROM memory_geo_links g INDEXED BY idx_memory_geo_user_poi
      JOIN memory_entries m ON m.id = g.memory_id
      JOIN photos ph ON ph.memory_entry_id = m.id
      WHERE g.user_poi_id = ?
      ORDER BY entry_date_time DESC, created_at ASC, photo_id ASC
      ''',
          variables: <Variable<String>>[
            Variable.withString(id),
            Variable.withString(id),
          ],
          readsFrom: {_database.memoryEntries, _database.photos},
        )
        .get();
    if (rows.isEmpty) {
      _store(cacheKey, null);
      return null;
    }

    final valid = <QueryRow>[];
    final seenPhotoIds = <String>{};
    for (final row in rows) {
      if (!seenPhotoIds.add(row.read<String>('photo_id'))) continue;
      final localPath = row.read<String>('local_path').trim();
      final thumbnailPath = row.readNullable<String>('thumbnail_path')?.trim();
      if (thumbnailPath == null || thumbnailPath.isEmpty) continue;
      try {
        if (await File(localPath).exists() &&
            await File(thumbnailPath).exists() &&
            await File(thumbnailPath).length() > 0) {
          valid.add(row);
        }
      } catch (_) {
        // Stale or permission-denied user media is simply ineligible.
      }
    }
    if (valid.isEmpty) {
      _store(cacheKey, null);
      return null;
    }
    final cover = valid.first;
    final photoId = cover.read<String>('photo_id');
    final localPath = cover.read<String>('local_path');
    final thumbnailPath = cover.read<String>('thumbnail_path');
    final metric = (await _metrics.ensureMetrics(
      <({String photoId, String localPath, String? thumbnailPath})>[
        (photoId: photoId, localPath: localPath, thumbnailPath: thumbnailPath),
      ],
    ))[photoId];
    final corrected = await _visuallyCorrectedThumbnailDimensions(
      thumbnailPath,
    );
    final correctedWidth = corrected?.$1 ?? metric?.width ?? 0;
    final correctedHeight = corrected?.$2 ?? metric?.height ?? 0;
    if (correctedWidth <= 0 || correctedHeight <= 0) {
      _store(cacheKey, null);
      return null;
    }

    final result = SelectedPoiMemoryPreviewData(
      poiStableId: id,
      poiName: poiName,
      photoCount: valid.length,
      coverPhotoId: photoId,
      memoryId: cover.read<String>('memory_id'),
      thumbnailPath: thumbnailPath,
      localPath: localPath,
      correctedWidth: correctedWidth,
      correctedHeight: correctedHeight,
      scopedPhotoIds: List<String>.unmodifiable(
        valid.map((row) => row.read<String>('photo_id')),
      ),
    );
    _store(cacheKey, result);
    return result;
  }

  void _store(String key, SelectedPoiMemoryPreviewData? value) {
    _cache.remove(key);
    _cache[key] = value;
    while (_cache.length > _cacheLimit) {
      _cache.remove(_cache.keys.first);
    }
  }

  /// Decodes only the bounded persistent derivative. Flutter's codec applies
  /// EXIF orientation, so the resulting dimensions describe what the user
  /// sees rather than the JPEG's raw encoded width/height fields.
  Future<(int, int)?> _visuallyCorrectedThumbnailDimensions(String path) async {
    ui.Codec? codec;
    ui.FrameInfo? frame;
    try {
      final bytes = await File(path).readAsBytes();
      codec = await ui.instantiateImageCodec(bytes);
      frame = await codec.getNextFrame();
      return (frame.image.width, frame.image.height);
    } catch (_) {
      return null;
    } finally {
      frame?.image.dispose();
      codec?.dispose();
    }
  }
}
