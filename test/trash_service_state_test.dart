import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/media/media_asset_purge_service.dart';
import 'package:travel_archive/core/media/media_reference_store.dart';
import 'package:travel_archive/core/media/media_trash_service.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/core/trash/trash_service.dart';
import 'package:travel_archive/features/memory/application/memory_photo_reversibility_service.dart';
import 'package:travel_archive/features/memory/application/memory_reversibility_service.dart';
import 'package:travel_archive/features/poi/application/poi_reversibility_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_reversibility_service.dart';
import 'package:travel_archive/features/trips/application/trip_reversibility_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'corrupt and failed-expiry Trash entries remain observable and retryable',
    () async {
      final root = await Directory.systemTemp.createTemp('trash_state_test_');
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(() async {
        await db.close();
        if (await root.exists()) await root.delete(recursive: true);
      });
      final operations = Patch5OperationStore(db);
      final mediaTrash = MediaTrashService(
        documentsDirectoryProvider: () async => root,
      );
      final references = MediaReferenceStore(db);
      final status = StatusPropagationService(database: db);
      final service = TrashService(
        database: db,
        memories: MemoryReversibilityService(
          database: db,
          operations: operations,
          mediaTrash: mediaTrash,
          mediaReferences: references,
          statusPropagation: status,
        ),
        photos: MemoryPhotoReversibilityService(
          database: db,
          operations: operations,
          mediaTrash: mediaTrash,
          mediaReferences: references,
        ),
        trips: TripReversibilityService(
          database: db,
          operations: operations,
          mediaTrash: mediaTrash,
          mediaReferences: references,
        ),
        pois: PoiReversibilityService(
          database: db,
          operations: operations,
          statusPropagation: status,
        ),
        travelBooks: TravelBookReversibilityService(
          database: db,
          operations: operations,
        ),
        mediaPurge: MediaAssetPurgeService(
          database: db,
          operations: operations,
          references: references,
          trash: mediaTrash,
        ),
        clock: () => DateTime.fromMillisecondsSinceEpoch(10),
      );

      for (final id in [
        'op-corrupt',
        'op-failed',
        'op-healthy',
        'op-unknown',
      ]) {
        await operations.prepare(
          id: id,
          kind: 'test_trash',
          idempotencyKey: id,
          payload: const {},
        );
      }

      await db.customStatement('''
      INSERT INTO patch5_trash_entries
        (id, operation_id, entity_kind, entity_id, snapshot_json, trashed_at, purge_after)
      VALUES
        ('corrupt', 'op-corrupt', 'memory', 'memory-corrupt', '{bad', 1, 1),
        ('failed-expiry', 'op-failed', 'memory', 'memory-failed',
         '{"files":[{"originalPath":"/missing.jpg","trashPath":"/also-missing.jpg"}]}',
         1, 1),
        ('healthy', 'op-healthy', 'trip', 'trip-healthy', '{"title":"Healthy trip"}', 1, 100)
        ,('unknown', 'op-unknown', 'future_kind', 'future-entity',
          '{future-payload-is-intentionally-not-json', 1, 1)
    ''');

      final first = await service.loadActiveItems();
      expect(
        first.map((item) => item.id),
        containsAll(['corrupt', 'failed-expiry', 'healthy', 'unknown']),
      );
      expect(
        first.firstWhere((item) => item.id == 'corrupt').state,
        TrashItemState.corruptSnapshot,
      );
      expect(
        first.firstWhere((item) => item.id == 'failed-expiry').state,
        TrashItemState.expiredPendingPurge,
      );
      expect(
        first.firstWhere((item) => item.id == 'unknown').state,
        TrashItemState.unknownEntityKind,
      );

      await service.purgeExpired();
      final afterFirstPurge = await service.loadActiveItems();
      expect(
        afterFirstPurge.map((item) => item.id),
        containsAll(['corrupt', 'failed-expiry', 'healthy', 'unknown']),
      );

      // A repeated pass is idempotent and a bad entry does not hide a healthy
      // future-retention entry.
      await service.purgeExpired();
      final afterSecondPurge = await service.loadActiveItems();
      expect(
        afterSecondPurge.map((item) => item.id),
        containsAll(['corrupt', 'failed-expiry', 'healthy', 'unknown']),
      );

      // A fresh service instance models restart: unknown rows remain a
      // recoverable projection without attempting to deserialize the payload.
      final restarted = TrashService(
        database: db,
        memories: MemoryReversibilityService(
          database: db,
          operations: operations,
          mediaTrash: mediaTrash,
          mediaReferences: references,
          statusPropagation: status,
        ),
        photos: MemoryPhotoReversibilityService(
          database: db,
          operations: operations,
          mediaTrash: mediaTrash,
          mediaReferences: references,
        ),
        trips: TripReversibilityService(
          database: db,
          operations: operations,
          mediaTrash: mediaTrash,
          mediaReferences: references,
        ),
        pois: PoiReversibilityService(
          database: db,
          operations: operations,
          statusPropagation: status,
        ),
        travelBooks: TravelBookReversibilityService(
          database: db,
          operations: operations,
        ),
        mediaPurge: MediaAssetPurgeService(
          database: db,
          operations: operations,
          references: references,
          trash: mediaTrash,
        ),
        clock: () => DateTime.fromMillisecondsSinceEpoch(10),
      );
      final unknown = (await restarted.loadActiveItems()).firstWhere(
        (item) => item.id == 'unknown',
      );
      expect(unknown.isRestorable, isFalse);
      expect(await service.restore(unknown), isA<OperationRejected<String>>());

      // Bulk empty is confirmed by the UI, but future entity kinds still need
      // an item-specific permanent-delete decision.
      final bulk = await service.empty([unknown]);
      expect(bulk.deleted, 0);
      expect(bulk.recoveryRequired, 1);
      expect(
        (await service.loadActiveItems()).map((item) => item.id),
        contains('unknown'),
      );

      // Explicit deletion only removes the selected durable row; its opaque
      // future payload is never decoded by the Trash projection.
      final deleted = await service.deletePermanently(unknown);
      expect(deleted.isDeleted, isTrue);
      final remaining = await service.loadActiveItems();
      expect(remaining.map((item) => item.id), isNot(contains('unknown')));
      expect(
        remaining.map((item) => item.id),
        containsAll(['corrupt', 'healthy']),
      );
    },
  );
}
