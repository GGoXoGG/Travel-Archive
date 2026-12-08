import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/database/database_files.dart';
import 'package:travel_archive/core/database/daos/memory_dao.dart';
import 'package:travel_archive/core/media/media_reference_store.dart';
import 'package:travel_archive/core/media/media_trash_service.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/services/backup_service.dart';
import 'package:travel_archive/core/services/memory_creation_service.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MemoryCreationService', () {
    late AppDatabase db;
    late MemoryDao memoryDao;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      memoryDao = MemoryDao(db);
      await db.customSelect('SELECT 1').getSingle();
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'persists memory and photo rows and propagates visited status',
      () async {
        final store = _FakeMemoryPhotoStore();
        final service = MemoryCreationService(
          database: db,
          memoryDao: memoryDao,
          geoContextResolver: _testGeoResolver,
          statusPropagator: StatusPropagationMemoryAdapter(
            StatusPropagationService(database: db),
          ),
          photoStore: store,
        );

        final result = await service.createMemory(
          const MemoryCreationRequest(
            poiId: 'poi_hagia_sophia',
            title: 'Morning visit',
            note: 'Quiet and bright',
            entryDateTime: 1710000000000,
            rating: 5,
            photos: <MemoryCreationPhotoInput>[
              MemoryCreationPhotoInput(
                sourcePath: '/tmp/source-one.jpg',
                createdAt: 1710000000100,
              ),
            ],
          ),
        );

        final memories = await db.select(db.memoryEntries).get();
        final photos = await db.select(db.photos).get();
        final link = await db
            .customSelect(
              'SELECT * FROM memory_geo_links WHERE memory_id=?',
              variables: [Variable.withString(memories.single.id)],
            )
            .getSingle();
        expect(result.memoryId, isNotEmpty);
        expect(result.photoCount, 1);
        expect(result.propagationResult.newStatus, 'visited');
        expect(memories, hasLength(1));
        expect(memories.single.title, 'Morning visit');
        expect(memories.single.note, 'Quiet and bright');
        expect(photos, hasLength(1));
        expect(photos.single.memoryEntryId, memories.single.id);
        expect(photos.single.localPath, contains('/photos/'));
        expect(photos.single.thumbnailPath, contains('/thumbs/'));
        expect(
          link.read<String>('reference_poi_stable_id'),
          'poi_hagia_sophia',
        );
        expect(link.read<String>('destination_stable_id'), 'dest:istanbul');
        expect(link.read<String>('country_iso2'), 'TR');
        final legacyPoiTable = await db
            .customSelect(
              "SELECT 1 FROM sqlite_master WHERE type='table' AND name='pois'",
            )
            .get();
        expect(legacyPoiTable, isEmpty);
        expect(store.deleted, isEmpty);
      },
    );

    test(
      'clears the originating full-form draft in the create transaction',
      () async {
        await db.customStatement('''
        INSERT INTO memory_drafts (id, poi_id, note, updated_at)
        VALUES ('draft', 'poi_hagia_sophia', 'Pending', 1)
      ''');
        final service = MemoryCreationService(
          database: db,
          memoryDao: memoryDao,
          geoContextResolver: _testGeoResolver,
          statusPropagator: _NoopPropagator(),
        );

        await service.createMemory(
          const MemoryCreationRequest(
            poiId: 'poi_hagia_sophia',
            note: 'Committed',
            entryDateTime: 1710000000000,
            clearDraftOnSuccess: true,
          ),
        );

        expect(await db.select(db.memoryEntries).get(), hasLength(1));
        expect(await db.select(db.memoryDrafts).get(), isEmpty);
      },
    );

    test(
      'accepts a place-led memory with every optional field empty',
      () async {
        final service = MemoryCreationService(
          database: db,
          memoryDao: memoryDao,
          geoContextResolver: _testGeoResolver,
          statusPropagator: _NoopPropagator(),
        );

        final result = await service.createMemory(
          const MemoryCreationRequest(
            poiId: 'poi_hagia_sophia',
            entryDateTime: 1710000000000,
          ),
        );

        final memory = await memoryDao.getMemory(result.memoryId);
        expect(memory.poiId, 'poi_hagia_sophia');
        expect(memory.title, null);
        expect(memory.note, null);
        expect(memory.rating, null);
        expect(result.photoCount, 0);
      },
    );

    test('skips repeated imported asset fingerprints idempotently', () async {
      final store = _FakeMemoryPhotoStore();
      final service = MemoryCreationService(
        database: db,
        memoryDao: memoryDao,
        geoContextResolver: _testGeoResolver,
        statusPropagator: _NoopPropagator(),
        photoStore: store,
      );

      final first = await service.createMemory(
        const MemoryCreationRequest(
          poiId: 'poi_hagia_sophia',
          entryDateTime: 1710000000000,
          photos: <MemoryCreationPhotoInput>[
            MemoryCreationPhotoInput(
              sourcePath: '/tmp/source-one.jpg',
              createdAt: 1710000000100,
              fingerprint: 'asset-1|1710000000100',
            ),
          ],
        ),
      );
      final second = await service.createMemory(
        const MemoryCreationRequest(
          poiId: 'poi_hagia_sophia',
          entryDateTime: 1710000000000,
          photos: <MemoryCreationPhotoInput>[
            MemoryCreationPhotoInput(
              sourcePath: '/tmp/source-one.jpg',
              createdAt: 1710000000100,
              fingerprint: 'asset-1|1710000000100',
            ),
          ],
        ),
      );

      final memories = await db.select(db.memoryEntries).get();
      final photos = await db.select(db.photos).get();

      expect(second.memoryId, first.memoryId);
      expect(second.skippedDuplicatePhotoCount, 1);
      expect(memories, hasLength(1));
      expect(photos, hasLength(1));
      expect(store.persisted, hasLength(1));
    });

    test('dedupes repeated fingerprints within one create request', () async {
      final store = _FakeMemoryPhotoStore();
      final service = MemoryCreationService(
        database: db,
        memoryDao: memoryDao,
        geoContextResolver: _testGeoResolver,
        statusPropagator: _NoopPropagator(),
        photoStore: store,
      );

      final result = await service.createMemory(
        const MemoryCreationRequest(
          poiId: 'poi_hagia_sophia',
          note: 'One memory with duplicate picks',
          entryDateTime: 1710000000000,
          photos: <MemoryCreationPhotoInput>[
            MemoryCreationPhotoInput(
              sourcePath: '/tmp/source-one.jpg',
              createdAt: 1710000000100,
              fingerprint: 'asset-1|1710000000100',
            ),
            MemoryCreationPhotoInput(
              sourcePath: '/tmp/source-one-copy.jpg',
              createdAt: 1710000000100,
              fingerprint: 'asset-1|1710000000100',
            ),
          ],
        ),
      );

      final photos = await db.select(db.photos).get();

      expect(result.photoCount, 1);
      expect(result.skippedDuplicatePhotoCount, 1);
      expect(photos, hasLength(1));
      expect(store.persisted, hasLength(1));
    });

    test('dedupes identical file content from separate entry paths', () async {
      final dir = await Directory.systemTemp.createTemp('memory_content_id_');
      addTearDown(() => dir.delete(recursive: true));
      final firstFile = File('${dir.path}/imported.jpg')
        ..writeAsBytesSync(<int>[8, 6, 7, 5, 3, 0, 9]);
      final secondFile = File('${dir.path}/quick-add-copy.jpg')
        ..writeAsBytesSync(<int>[8, 6, 7, 5, 3, 0, 9]);
      final store = _FakeMemoryPhotoStore();
      final service = MemoryCreationService(
        database: db,
        memoryDao: memoryDao,
        geoContextResolver: _testGeoResolver,
        statusPropagator: _NoopPropagator(),
        photoStore: store,
      );

      final first = await service.createMemory(
        MemoryCreationRequest(
          poiId: 'poi_hagia_sophia',
          entryDateTime: 1710000000000,
          photos: <MemoryCreationPhotoInput>[
            MemoryCreationPhotoInput(
              sourcePath: firstFile.path,
              createdAt: 1710000000100,
            ),
          ],
        ),
      );
      final second = await service.createMemory(
        MemoryCreationRequest(
          poiId: 'poi_hagia_sophia',
          entryDateTime: 1710000000200,
          photos: <MemoryCreationPhotoInput>[
            MemoryCreationPhotoInput(
              sourcePath: secondFile.path,
              createdAt: 1710000000300,
            ),
          ],
        ),
      );

      expect(second.memoryId, first.memoryId);
      expect(second.skippedDuplicatePhotoCount, 1);
      expect(await db.select(db.memoryEntries).get(), hasLength(1));
      expect(await db.select(db.photos).get(), hasLength(1));
      expect(store.persisted, hasLength(1));
    });

    test(
      'rolls back inserts and cleans files when propagation fails',
      () async {
        await db.customStatement('''
          INSERT INTO memory_drafts (id, poi_id, note, updated_at)
          VALUES ('draft', 'poi_hagia_sophia', 'Keep on failure', 1)
        ''');
        final store = _FakeMemoryPhotoStore();
        final service = MemoryCreationService(
          database: db,
          memoryDao: memoryDao,
          geoContextResolver: _testGeoResolver,
          statusPropagator: _ThrowingPropagator(),
          photoStore: store,
        );

        await expectLater(
          service.createMemory(
            const MemoryCreationRequest(
              poiId: 'poi_hagia_sophia',
              entryDateTime: 1710000000000,
              clearDraftOnSuccess: true,
              photos: <MemoryCreationPhotoInput>[
                MemoryCreationPhotoInput(
                  sourcePath: '/tmp/source-one.jpg',
                  createdAt: 1710000000100,
                ),
              ],
            ),
          ),
          throwsA(isA<StateError>()),
        );

        final memories = await db.select(db.memoryEntries).get();
        final photos = await db.select(db.photos).get();
        final links = await db
            .customSelect('SELECT * FROM memory_geo_links')
            .get();
        final drafts = await db.select(db.memoryDrafts).get();

        expect(memories, isEmpty);
        expect(photos, isEmpty);
        expect(links, isEmpty);
        expect(drafts, hasLength(1));
        expect(store.persisted, hasLength(1));
        expect(store.deleted, hasLength(1));
        expect(
          store.deleted.single.localPath,
          store.persisted.single.localPath,
        );
      },
    );

    test(
      'cleans previously stored files when a later photo staging fails',
      () async {
        final store = _FakeMemoryPhotoStore(failOnCall: 2);
        final service = MemoryCreationService(
          database: db,
          memoryDao: memoryDao,
          geoContextResolver: _testGeoResolver,
          statusPropagator: _NoopPropagator(),
          photoStore: store,
        );

        await expectLater(
          service.createMemory(
            const MemoryCreationRequest(
              poiId: 'poi_hagia_sophia',
              entryDateTime: 1710000000000,
              photos: <MemoryCreationPhotoInput>[
                MemoryCreationPhotoInput(
                  sourcePath: '/tmp/source-one.jpg',
                  createdAt: 1710000000100,
                ),
                MemoryCreationPhotoInput(
                  sourcePath: '/tmp/source-two.jpg',
                  createdAt: 1710000000200,
                ),
              ],
            ),
          ),
          throwsA(isA<StateError>()),
        );

        final memories = await db.select(db.memoryEntries).get();
        final photos = await db.select(db.photos).get();

        expect(memories, isEmpty);
        expect(photos, isEmpty);
        expect(store.persisted, hasLength(1));
        expect(store.deleted, hasLength(1));
        expect(
          store.deleted.single.localPath,
          store.persisted.single.localPath,
        );
      },
    );

    test(
      'removing an unshared edit photo stages it, marks the catalogue and excludes it from backup',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'memory_edit_media_',
        );
        addTearDown(() => root.delete(recursive: true));
        final database = AppDatabase.forTesting(
          NativeDatabase(
            File('${root.path}/${AppDatabaseFiles.sqliteFileName}'),
          ),
        );
        addTearDown(database.close);
        final localMemoryDao = MemoryDao(database);
        await database.customSelect('SELECT 1').getSingle();
        final original = File('${root.path}/photos/photo-a.jpg');
        final thumb = File('${root.path}/thumbs/photo-a.jpg');
        await original.parent.create(recursive: true);
        await thumb.parent.create(recursive: true);
        await original.writeAsString('original');
        await thumb.writeAsString('thumb');
        await database
            .into(database.memoryEntries)
            .insert(
              MemoryEntriesCompanion.insert(
                id: 'memory-a',
                poiId: const Value('poi_hagia_sophia'),
                entryDateTime: 1,
              ),
            );
        await localMemoryDao.insertPhoto(
          PhotosCompanion.insert(
            id: 'photo-a',
            memoryEntryId: 'memory-a',
            localPath: original.path,
            thumbnailPath: Value(thumb.path),
            createdAt: 1,
          ),
        );
        final references = MediaReferenceStore(database);
        await references.registerMemoryPhoto(
          photoId: 'photo-a',
          localPath: original.path,
          thumbnailPath: thumb.path,
        );
        final service = MemoryCreationService(
          database: database,
          memoryDao: localMemoryDao,
          geoContextResolver: _testGeoResolver,
          statusPropagator: _NoopPropagator(),
          mediaReferences: references,
          operations: Patch5OperationStore(database),
          mediaTrash: MediaTrashService(
            documentsDirectoryProvider: () async => root,
          ),
        );

        final result = await service.updateMemory(
          const MemoryUpdateRequest(
            memoryId: 'memory-a',
            entryDateTime: 2,
            photoIdsToDelete: ['photo-a'],
          ),
        );

        expect(result.deletedPhotoCount, 1);
        expect(await original.exists(), isFalse);
        expect(await thumb.exists(), isFalse);
        expect(await localMemoryDao.getPhotosByMemory('memory-a'), isEmpty);
        final asset = await database
            .customSelect(
              'SELECT state FROM patch5_media_assets WHERE original_path = ?',
              variables: [Variable.withString(original.path)],
            )
            .getSingle();
        expect(asset.read<String>('state'), 'trashed');
        final backup = await BackupService(
          database: database,
          documentsDirectoryProvider: () async => root,
          temporaryDirectoryProvider: () async => root,
        ).exportBackup();
        expect(backup.success, isTrue);
        final archive = ZipDecoder().decodeBytes(
          await File(backup.filePath!).readAsBytes(),
          verify: true,
        );
        final names = archive
            .where((entry) => entry.isFile)
            .map((entry) => entry.name);
        expect(names, isNot(contains('photos/photo-a.jpg')));
        expect(names, isNot(contains('thumbs/photo-a.jpg')));
      },
    );

    test(
      'removing one of two shared edit photos retains the physical media',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'memory_edit_shared_',
        );
        addTearDown(() => root.delete(recursive: true));
        final original = File('${root.path}/photos/shared.jpg');
        await original.parent.create(recursive: true);
        await original.writeAsString('shared');
        await db
            .into(db.memoryEntries)
            .insert(
              MemoryEntriesCompanion.insert(
                id: 'memory-a',
                poiId: const Value('poi_hagia_sophia'),
                entryDateTime: 1,
              ),
            );
        await db
            .into(db.memoryEntries)
            .insert(
              MemoryEntriesCompanion.insert(
                id: 'memory-b',
                poiId: const Value('poi_hagia_sophia'),
                entryDateTime: 1,
              ),
            );
        await memoryDao.insertPhoto(
          PhotosCompanion.insert(
            id: 'photo-a',
            memoryEntryId: 'memory-a',
            localPath: original.path,
            createdAt: 1,
          ),
        );
        await memoryDao.insertPhoto(
          PhotosCompanion.insert(
            id: 'photo-b',
            memoryEntryId: 'memory-b',
            localPath: original.path,
            createdAt: 1,
          ),
        );
        final references = MediaReferenceStore(db);
        await references.registerMemoryPhoto(
          photoId: 'photo-a',
          localPath: original.path,
        );
        await references.registerMemoryPhoto(
          photoId: 'photo-b',
          localPath: original.path,
        );

        await MemoryCreationService(
          database: db,
          memoryDao: memoryDao,
          geoContextResolver: _testGeoResolver,
          statusPropagator: _NoopPropagator(),
          mediaReferences: references,
          operations: Patch5OperationStore(db),
          mediaTrash: MediaTrashService(
            documentsDirectoryProvider: () async => root,
          ),
        ).updateMemory(
          const MemoryUpdateRequest(
            memoryId: 'memory-a',
            entryDateTime: 2,
            photoIdsToDelete: ['photo-a'],
          ),
        );

        expect(await original.readAsString(), 'shared');
        expect(await memoryDao.getPhotosByMemory('memory-b'), hasLength(1));
        final asset = await db
            .customSelect(
              'SELECT state FROM patch5_media_assets WHERE original_path = ?',
              variables: [Variable.withString(original.path)],
            )
            .getSingle();
        expect(asset.read<String>('state'), 'active');
      },
    );

    test(
      'removing one duplicate-path photo keeps the surviving same-Memory reference',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'memory_edit_same_owner_shared_',
        );
        addTearDown(() => root.delete(recursive: true));
        final original = File('${root.path}/photos/duplicate.jpg');
        await original.parent.create(recursive: true);
        await original.writeAsString('shared-within-memory');
        await db
            .into(db.memoryEntries)
            .insert(
              MemoryEntriesCompanion.insert(
                id: 'memory-duplicate',
                poiId: const Value('poi_hagia_sophia'),
                entryDateTime: 1,
              ),
            );
        for (final id in ['photo-keep', 'photo-remove']) {
          await memoryDao.insertPhoto(
            PhotosCompanion.insert(
              id: id,
              memoryEntryId: 'memory-duplicate',
              localPath: original.path,
              createdAt: 1,
            ),
          );
        }
        final references = MediaReferenceStore(db);
        for (final id in ['photo-keep', 'photo-remove']) {
          await references.registerMemoryPhoto(
            photoId: id,
            localPath: original.path,
          );
        }

        await MemoryCreationService(
          database: db,
          memoryDao: memoryDao,
          geoContextResolver: _testGeoResolver,
          statusPropagator: _NoopPropagator(),
          mediaReferences: references,
          operations: Patch5OperationStore(db),
          mediaTrash: MediaTrashService(
            documentsDirectoryProvider: () async => root,
          ),
        ).updateMemory(
          const MemoryUpdateRequest(
            memoryId: 'memory-duplicate',
            entryDateTime: 2,
            photoIdsToDelete: ['photo-remove'],
          ),
        );

        expect(await original.readAsString(), 'shared-within-memory');
        expect(
          await memoryDao.getPhotosByMemory('memory-duplicate'),
          hasLength(1),
        );
        final state = await db
            .customSelect(
              'SELECT state FROM patch5_media_assets WHERE original_path = ?',
              variables: [Variable.withString(original.path)],
            )
            .getSingle();
        expect(state.read<String>('state'), 'active');
      },
    );

    test(
      'completed journal failure after update commit never cleans new photos',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'memory_postcommit_photo_',
        );
        addTearDown(() => root.delete(recursive: true));
        await db
            .into(db.memoryEntries)
            .insert(
              MemoryEntriesCompanion.insert(
                id: 'memory-postcommit',
                poiId: const Value('poi_hagia_sophia'),
                entryDateTime: 1,
              ),
            );
        final oldOriginal = File('${root.path}/photos/old.jpg');
        final oldThumb = File('${root.path}/thumbs/old.jpg');
        await oldOriginal.parent.create(recursive: true);
        await oldThumb.parent.create(recursive: true);
        await oldOriginal.writeAsString('old-original');
        await oldThumb.writeAsString('old-thumb');
        await memoryDao.insertPhoto(
          PhotosCompanion.insert(
            id: 'old-photo',
            memoryEntryId: 'memory-postcommit',
            localPath: oldOriginal.path,
            thumbnailPath: Value(oldThumb.path),
            createdAt: 1,
          ),
        );
        final references = MediaReferenceStore(db);
        await references.registerMemoryPhoto(
          photoId: 'old-photo',
          localPath: oldOriginal.path,
          thumbnailPath: oldThumb.path,
        );
        final photoStore = _FakeMemoryPhotoStore();
        final operations = _FailingCompletedOperationStore(db);
        final service = MemoryCreationService(
          database: db,
          memoryDao: memoryDao,
          geoContextResolver: _testGeoResolver,
          statusPropagator: _NoopPropagator(),
          photoStore: photoStore,
          mediaReferences: references,
          operations: operations,
          mediaTrash: MediaTrashService(
            documentsDirectoryProvider: () async => root,
          ),
        );

        final result = await service.updateMemory(
          const MemoryUpdateRequest(
            memoryId: 'memory-postcommit',
            entryDateTime: 2,
            addedPhotos: [
              MemoryCreationPhotoInput(
                sourcePath: '/tmp/new-photo.jpg',
                createdAt: 2,
              ),
            ],
            photoIdsToDelete: ['old-photo'],
          ),
        );

        expect(result.addedPhotoCount, 1);
        expect(result.deletedPhotoCount, 1);
        expect(photoStore.deleted, isEmpty);
        final photos = await memoryDao.getPhotosByMemory('memory-postcommit');
        expect(photos, hasLength(1));
        expect(photos.single.localPath, contains('/photos/'));
        expect(operations.completedFailures, 1);
        final journal = await db
            .customSelect(
              "SELECT state FROM patch5_operation_journal "
              "WHERE kind = 'memory_update_photo_removal'",
            )
            .getSingle();
        expect(journal.read<String>('state'), 'databaseCommitted');
      },
    );

    test('photo-led import can create an unassigned memory safely', () async {
      final photoStore = _FakeMemoryPhotoStore();
      final service = MemoryCreationService(
        database: db,
        memoryDao: memoryDao,
        geoContextResolver: _testGeoResolver,
        statusPropagator: _ThrowingPropagator(),
        photoStore: photoStore,
      );

      final result = await service.createMemory(
        const MemoryCreationRequest(
          poiId: null,
          title: 'Imported day',
          entryDateTime: 1720000000000,
          photos: <MemoryCreationPhotoInput>[
            MemoryCreationPhotoInput(
              sourcePath: '/tmp/imported.jpg',
              createdAt: 1720000000000,
            ),
          ],
        ),
      );

      final memory = await memoryDao.getMemory(result.memoryId);
      expect(memory.poiId == null, isTrue);
      expect(memory.travelPlaceId == null, isTrue);
      expect(result.photoCount, 1);
    });
  });
}

Future<MemoryGeoContext?> _testGeoResolver(String poiId) async {
  if (poiId != 'poi_hagia_sophia') return null;
  return const MemoryGeoContext(
    destinationStableId: 'dest:istanbul',
    countryIso2: 'TR',
    referencePoiStableId: 'poi_hagia_sophia',
    snapshotName: 'Hagia Sophia',
    snapshotLat: 41.0086,
    snapshotLon: 28.9802,
    snapshotCategoryKey: 'historic',
  );
}

class _FakeMemoryPhotoStore implements MemoryPhotoStore {
  final int? failOnCall;
  final List<StoredMemoryPhoto> persisted = <StoredMemoryPhoto>[];
  final List<StoredMemoryPhoto> deleted = <StoredMemoryPhoto>[];

  _FakeMemoryPhotoStore({this.failOnCall});

  @override
  Future<StoredMemoryPhoto> persistPhoto({
    required String photoId,
    required String sourcePath,
    required int createdAt,
  }) async {
    final callNumber = persisted.length + 1;
    if (failOnCall != null && callNumber == failOnCall) {
      throw StateError('photo staging failed');
    }

    final photo = StoredMemoryPhoto(
      id: photoId,
      localPath: '/photos/$photoId.jpg',
      thumbnailPath: '/thumbs/$photoId.jpg',
      createdAt: createdAt,
    );
    persisted.add(photo);
    return photo;
  }

  @override
  Future<void> deleteStoredPhotos(Iterable<StoredMemoryPhoto> photos) async {
    deleted.addAll(photos);
  }
}

class _FailingCompletedOperationStore extends Patch5OperationStore {
  _FailingCompletedOperationStore(super.database);

  int completedFailures = 0;

  @override
  Future<void> mark(
    String id,
    Patch5OperationState state, {
    String? errorCode,
  }) {
    if (state == Patch5OperationState.completed) {
      completedFailures++;
      throw StateError('completed journal write failed');
    }
    return super.mark(id, state, errorCode: errorCode);
  }
}

class _ThrowingPropagator implements MemoryCreationStatusPropagator {
  @override
  Future<PropagationResult> onMemoryAdded({required String poiId}) {
    throw StateError('propagation failed');
  }
}

class _NoopPropagator implements MemoryCreationStatusPropagator {
  @override
  Future<PropagationResult> onMemoryAdded({required String poiId}) async {
    return PropagationResult();
  }
}
