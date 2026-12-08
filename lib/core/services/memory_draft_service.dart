import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import '../database/app_database.dart';
import '../models/memory_photo_input.dart';

/// Auto-saves and restores memory drafts from the DB.
///
/// Rules:
/// - Single-row table (key = "draft")
/// - Debounced/throttled saves (caller handles debounce)
/// - Photo temp paths validated on restore (missing files dropped silently)
class MemoryDraftService {
  final AppDatabase _db;

  MemoryDraftService(this._db);

  /// Save or update the current draft.
  Future<bool> saveDraft({
    String? poiId,
    String? placeId,
    String? countryId,
    String? tripId,
    String? title,
    String? note,
    int? entryDateTime,
    int? rating,
    List<String>? photoTempPaths,
    List<MemoryPhotoInput>? photoInputs,
  }) async {
    try {
      final resolvedPhotoInputs =
          photoInputs ??
          (photoTempPaths ?? const <String>[])
              .map(MemoryPhotoInput.file)
              .toList(growable: false);
      final pathsJson = resolvedPhotoInputs.isEmpty
          ? null
          : jsonEncode(
              resolvedPhotoInputs
                  .map(
                    (photo) => <String, Object?>{
                      'kind': photo.isAsset ? 'asset' : 'file',
                      'id': photo.assetId ?? photo.filePath,
                      'takenAt': photo.takenAt,
                    },
                  )
                  .toList(growable: false),
            );

      await _db
          .into(_db.memoryDrafts)
          .insertOnConflictUpdate(
            MemoryDraftsCompanion.insert(
              id: 'draft',
              updatedAt: DateTime.now().millisecondsSinceEpoch,
              poiId: Value(poiId),
              placeId: Value(placeId),
              countryId: Value(countryId),
              tripId: Value(tripId),
              title: Value(title),
              note: Value(note),
              entryDateTime: Value(entryDateTime),
              rating: Value(rating),
              photoTempPathsJson: Value(pathsJson),
            ),
          );

      if (kDebugMode) debugPrint('📝 Draft saved');
      return true;
    } catch (e) {
      if (kDebugMode) debugPrint('draft_save_failed type=${e.runtimeType}');
      return false;
    }
  }

  /// Load the current draft.
  /// Returns null if no draft exists.
  /// Validates photo paths — missing files are silently dropped.
  Future<MemoryDraftData?> loadDraft() async {
    try {
      final row = await (_db.select(
        _db.memoryDrafts,
      )..where((t) => t.id.equals('draft'))).getSingleOrNull();

      if (row == null) return null;

      // Validate & filter photo paths
      final validPhotoInputs = <MemoryPhotoInput>[];
      final photoJson = row.photoTempPathsJson;
      if (photoJson != null) {
        try {
          final decoded = jsonDecode(photoJson);
          final rawInputs = decoded is List ? decoded : const <dynamic>[];
          for (final rawInput in rawInputs) {
            if (rawInput is String) {
              if (await File(rawInput).exists()) {
                validPhotoInputs.add(MemoryPhotoInput.file(rawInput));
              } else {
                if (kDebugMode) debugPrint('draft_missing_photo_dropped');
              }
              continue;
            }
            if (rawInput is! Map) continue;
            final kind = rawInput['kind']?.toString();
            final id = rawInput['id']?.toString().trim();
            final rawTakenAt = rawInput['takenAt'];
            final takenAt = rawTakenAt is num
                ? rawTakenAt.toInt()
                : int.tryParse(rawTakenAt?.toString() ?? '');
            if (id == null || id.isEmpty) continue;
            if (kind == 'asset') {
              validPhotoInputs.add(
                MemoryPhotoInput.asset(id, takenAt: takenAt),
              );
            } else if (await File(id).exists()) {
              validPhotoInputs.add(MemoryPhotoInput.file(id, takenAt: takenAt));
            } else {
              if (kDebugMode) debugPrint('draft_missing_photo_dropped');
            }
          }
        } catch (e) {
          if (kDebugMode) {
            debugPrint('draft_photo_metadata_invalid type=${e.runtimeType}');
          }
        }
      }

      if (kDebugMode) {
        debugPrint('📝 Draft loaded (${validPhotoInputs.length} photos)');
      }
      return MemoryDraftData(
        poiId: row.poiId,
        placeId: row.placeId,
        countryId: row.countryId,
        tripId: row.tripId,
        title: row.title,
        note: row.note,
        entryDateTime: row.entryDateTime,
        rating: row.rating,
        photoInputs: validPhotoInputs,
        updatedAt: row.updatedAt,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('draft_load_failed type=${e.runtimeType}');
      return null;
    }
  }

  /// Clear the saved draft (called after successful memory save).
  Future<void> clearDraft() async {
    await (_db.delete(
      _db.memoryDrafts,
    )..where((t) => t.id.equals('draft'))).go();
    if (kDebugMode) debugPrint('🗑️ Draft cleared');
  }

  /// Check if a draft exists.
  Future<bool> hasDraft() async {
    final draft = await loadDraft();
    if (draft == null) return false;
    return draft.isRestorable;
  }
}

/// Parsed draft data with validated photo paths.
class MemoryDraftData {
  final String? poiId;
  final String? placeId;
  final String? countryId;
  final String? tripId;
  final String? title;
  final String? note;
  final int? entryDateTime;
  final int? rating;
  final List<MemoryPhotoInput> photoInputs;
  final int updatedAt;

  const MemoryDraftData({
    this.poiId,
    this.placeId,
    this.countryId,
    this.tripId,
    this.title,
    this.note,
    this.entryDateTime,
    this.rating,
    this.photoInputs = const [],
    required this.updatedAt,
  });

  List<String> get photoTempPaths => photoInputs
      .where((photo) => photo.isFile)
      .map((photo) => photo.filePath!)
      .toList(growable: false);

  bool get hasContent =>
      (title?.trim().isNotEmpty ?? false) ||
      (note?.trim().isNotEmpty ?? false) ||
      entryDateTime != null ||
      rating != null ||
      photoInputs.isNotEmpty ||
      (tripId?.trim().isNotEmpty ?? false);

  // First-use drafts can precede place selection. Restoring opens the editor
  // with saving disabled until the person chooses a geographic context.
  bool get isRestorable => hasContent;

  bool get isEmpty => !hasContent;
}
