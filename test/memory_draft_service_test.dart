import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/memory_draft_service.dart';
import 'package:travel_archive/core/models/memory_photo_input.dart';

void main() {
  group('MemoryDraftService', () {
    late AppDatabase db;
    late MemoryDraftService service;
    late Directory tempDir;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      service = MemoryDraftService(db);
      tempDir = await Directory.systemTemp.createTemp('memory_draft_test_');
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('hasDraft only returns true for restorable draft content', () async {
      expect(await service.saveDraft(poiId: 'poi-1'), isTrue);
      expect(await service.hasDraft(), isFalse);

      await service.saveDraft(poiId: 'poi-1', note: 'Half-written story');
      expect(await service.hasDraft(), isTrue);
    });

    test(
      'destination-level draft is restorable without a synthetic POI',
      () async {
        expect(
          await service.saveDraft(
            placeId: 'dest:istanbul',
            countryId: 'TR',
            note: 'A destination memory',
          ),
          isTrue,
        );

        final draft = await service.loadDraft();
        expect(draft, isNotNull);
        expect(draft!.poiId, isNull);
        expect(draft.placeId, 'dest:istanbul');
        expect(draft.countryId, 'TR');
        expect(draft.isRestorable, isTrue);
        expect(await service.hasDraft(), isTrue);
      },
    );

    test('loads trip and existing temporary photo paths', () async {
      final photo = File('${tempDir.path}/draft.jpg');
      await photo.writeAsBytes(<int>[1, 2, 3]);

      await service.saveDraft(
        poiId: 'poi-1',
        tripId: 'trip-1',
        title: 'Draft title',
        note: 'Draft note',
        entryDateTime: 1700000000000,
        rating: 4,
        photoInputs: <MemoryPhotoInput>[
          MemoryPhotoInput.file(photo.path),
          MemoryPhotoInput.file('${tempDir.path}/missing.jpg'),
          const MemoryPhotoInput.asset('asset-1', takenAt: 1700000000000),
        ],
      );

      final draft = await service.loadDraft();

      expect(draft, isNotNull);
      expect(draft!.isRestorable, isTrue);
      expect(draft.tripId, 'trip-1');
      expect(draft.title, 'Draft title');
      expect(draft.entryDateTime, 1700000000000);
      expect(draft.photoTempPaths, [photo.path]);
      expect(draft.photoInputs.map((item) => item.stableId), [
        photo.path,
        'asset-1',
      ]);
    });

    test('keeps text fields when photo metadata is malformed', () async {
      await db
          .into(db.memoryDrafts)
          .insert(
            MemoryDraftsCompanion.insert(
              id: 'draft',
              updatedAt: 1700000000000,
              poiId: const Value('poi-1'),
              title: const Value('Safe title'),
              note: const Value('Safe story'),
              photoTempPathsJson: const Value('{invalid-json'),
            ),
          );

      final draft = await service.loadDraft();

      expect(draft, isNotNull);
      expect(draft!.title, 'Safe title');
      expect(draft.note, 'Safe story');
      expect(draft.photoInputs, isEmpty);
      expect(draft.isRestorable, isTrue);
    });

    test('reports a failed database write', () async {
      await db.customSelect('SELECT 1').get();
      await db.close();

      expect(
        await service.saveDraft(poiId: 'poi-1', note: 'Unsaved story'),
        isFalse,
      );
    });
  });
}
