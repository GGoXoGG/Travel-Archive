import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_media_preflight_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  const service = TravelBookMediaPreflightService();

  test(
    'thumbnail fallback is promoted before layout and missing media is removed',
    () async {
      final dir = await Directory.systemTemp.createTemp('tb-preflight-');
      addTearDown(() => dir.delete(recursive: true));
      final thumb = File('${dir.path}/thumb.jpg');
      await thumb.writeAsBytes(const [1, 2, 3]);

      final state = TravelBookEditorState(
        cover: const TravelBookCoverConfig(
          title: 'Trip',
          yearLabel: '2026',
          coverPhotoId: 'missing',
        ),
        titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
        settings: const TravelBookBookSettings(),
        steps: const [
          TravelBookEditorStepState(
            memoryId: 'm1',
            title: 'Memory',
            dateLabel: '2026',
            allPhotoIds: ['fallback', 'missing'],
            pageGroups: [
              TravelBookPhotoPageGroup(
                id: 'g1',
                photoIds: ['fallback', 'missing'],
              ),
            ],
          ),
        ],
      );
      final result = service.prepare(
        editorState: state,
        photosByMemory: {
          'm1': [
            SourcePhoto(
              id: 'fallback',
              memoryId: 'm1',
              localPath: '${dir.path}/gone.jpg',
              thumbnailPath: thumb.path,
              createdAt: DateTime.utc(2026),
            ),
            SourcePhoto(
              id: 'missing',
              memoryId: 'm1',
              localPath: '${dir.path}/missing.jpg',
              createdAt: DateTime.utc(2026),
            ),
          ],
        },
        photoMetrics: const {
          'fallback': PhotoMetrics(
            photoId: 'fallback',
            width: 100,
            height: 100,
            orientation: PhotoOrientation.square,
          ),
          'missing': PhotoMetrics(
            photoId: 'missing',
            width: 100,
            height: 100,
            orientation: PhotoOrientation.square,
          ),
        },
      );

      expect(result.availablePhotoIds, {'fallback'});
      expect(result.editorState.steps.single.includedPhotoIds, ['fallback']);
      expect(result.editorState.cover.coverPhotoId, 'fallback');
      expect(result.photosByMemory['m1']!.single.localPath, thumb.path);
      expect(result.photoMetrics.keys.toSet(), {'fallback'});
      expect(
        result.issues.map((issue) => issue.code),
        containsAll(['thumbnail_fallback', 'missing_media']),
      );
    },
  );

  test(
    'missing media removes empty ghost groups and invalidates their layout locks',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'tb-preflight-ghost-group-',
      );
      addTearDown(() => dir.delete(recursive: true));
      final surviving = File('${dir.path}/surviving.jpg');
      await surviving.writeAsBytes(const [1, 2, 3, 4]);

      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'm1',
            title: 'Memory',
            dateLabel: '2026',
            allPhotoIds: ['gone', 'survives'],
            pageGroups: [
              TravelBookPhotoPageGroup(
                id: 'gone-group',
                photoIds: ['gone'],
                layoutVariantOverride:
                    TravelBookLayoutVariant.heroCaptionEditorial,
                layoutPlanIdOverride: 'v4:stale:1;0,0,1,1',
              ),
              TravelBookPhotoPageGroup(
                id: 'surviving-group',
                photoIds: ['survives'],
              ),
            ],
            photoGroupingIsManual: true,
          ),
        ],
      );

      final result = service.prepare(
        editorState: state,
        photosByMemory: {
          'm1': [
            SourcePhoto(
              id: 'gone',
              memoryId: 'm1',
              localPath: '${dir.path}/gone.jpg',
              createdAt: DateTime.utc(2026),
            ),
            SourcePhoto(
              id: 'survives',
              memoryId: 'm1',
              localPath: surviving.path,
              createdAt: DateTime.utc(2026),
            ),
          ],
        },
        photoMetrics: const {
          'gone': PhotoMetrics(
            photoId: 'gone',
            width: 1000,
            height: 1000,
            orientation: PhotoOrientation.square,
          ),
          'survives': PhotoMetrics(
            photoId: 'survives',
            width: 1600,
            height: 1000,
            orientation: PhotoOrientation.landscape,
          ),
        },
      );

      final step = result.editorState.steps.single;
      expect(step.photoGroupingIsManual, isTrue);
      expect(step.pageGroups, hasLength(1));
      expect(step.pageGroups.single.id, 'surviving-group');
      expect(step.pageGroups.single.photoIds, ['survives']);
      expect(step.includedPhotoIds, ['survives']);
      expect(
        result.issues.map((issue) => issue.code),
        contains('missing_media'),
      );
    },
  );

  test(
    'manual selection stays intentionally empty after its last asset disappears',
    () {
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'm1',
            title: 'Memory',
            dateLabel: '2026',
            allPhotoIds: ['gone'],
            pageGroups: [
              TravelBookPhotoPageGroup(id: 'only', photoIds: ['gone']),
            ],
            photoGroupingIsManual: true,
          ),
        ],
      );

      final result = service.prepare(
        editorState: state,
        photosByMemory: {
          'm1': [
            SourcePhoto(
              id: 'gone',
              memoryId: 'm1',
              localPath: '/definitely/not/present.jpg',
              createdAt: DateTime.utc(2026),
            ),
          ],
        },
        photoMetrics: const {
          'gone': PhotoMetrics(
            photoId: 'gone',
            width: 1000,
            height: 1000,
            orientation: PhotoOrientation.square,
          ),
        },
      );

      final step = result.editorState.steps.single;
      expect(step.photoGroupingIsManual, isTrue);
      expect(step.pageGroups, isEmpty);
      expect(step.allPhotoIds, isEmpty);
      expect(step.includedPhotoIds, isEmpty);
    },
  );

  test(
    'manual empty selection does not resurrect an unselected cover asset',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'tb-preflight-manual-empty-',
      );
      addTearDown(() => dir.delete(recursive: true));
      final photo = File('${dir.path}/photo.jpg');
      await photo.writeAsBytes(const [1, 2, 3, 4]);

      final state = TravelBookEditorState(
        cover: const TravelBookCoverConfig(
          title: 'Trip',
          yearLabel: '2026',
          coverPhotoId: 'gone-cover',
        ),
        titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
        settings: const TravelBookBookSettings(),
        steps: const [
          TravelBookEditorStepState(
            memoryId: 'm1',
            title: 'Memory',
            dateLabel: '2026',
            allPhotoIds: ['available-but-unselected'],
            pageGroups: [],
            photoGroupingIsManual: true,
          ),
        ],
      );
      final result = service.prepare(
        editorState: state,
        photosByMemory: {
          'm1': [
            SourcePhoto(
              id: 'available-but-unselected',
              memoryId: 'm1',
              localPath: photo.path,
              createdAt: DateTime.utc(2026),
            ),
          ],
        },
        photoMetrics: const {
          'available-but-unselected': PhotoMetrics(
            photoId: 'available-but-unselected',
            width: 1600,
            height: 1000,
            orientation: PhotoOrientation.landscape,
          ),
        },
      );

      expect(result.editorState.steps.single.includedPhotoIds, isEmpty);
      expect(result.editorState.cover.coverPhotoId, isNull);
    },
  );

  test(
    'cross-memory photo references are removed instead of leaking media between memories',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'tb-preflight-cross-memory-',
      );
      addTearDown(() => dir.delete(recursive: true));
      final photo = File('${dir.path}/m2.jpg');
      await photo.writeAsBytes(const [1, 2, 3, 4]);

      final state = TravelBookEditorState(
        cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
        settings: const TravelBookBookSettings(),
        steps: const [
          TravelBookEditorStepState(
            memoryId: 'm1',
            title: 'Memory 1',
            dateLabel: '2026',
            allPhotoIds: ['photo-m2'],
            pageGroups: [
              TravelBookPhotoPageGroup(id: 'g1', photoIds: ['photo-m2']),
            ],
          ),
        ],
      );
      final result = service.prepare(
        editorState: state,
        photosByMemory: {
          'm2': [
            SourcePhoto(
              id: 'photo-m2',
              memoryId: 'm2',
              localPath: photo.path,
              createdAt: DateTime.utc(2026),
            ),
          ],
        },
        photoMetrics: const {
          'photo-m2': PhotoMetrics(
            photoId: 'photo-m2',
            width: 1600,
            height: 1000,
            orientation: PhotoOrientation.landscape,
          ),
        },
      );

      expect(result.availablePhotoIds, {'photo-m2'});
      expect(result.editorState.steps.single.allPhotoIds, isEmpty);
      expect(result.editorState.steps.single.includedPhotoIds, isEmpty);
    },
  );

  test('duplicate durable photo ids fail closed before composition', () async {
    final dir = await Directory.systemTemp.createTemp(
      'tb-preflight-duplicate-id-',
    );
    addTearDown(() => dir.delete(recursive: true));
    final first = File('${dir.path}/first.jpg');
    final second = File('${dir.path}/second.jpg');
    await first.writeAsBytes(const [1, 2, 3]);
    await second.writeAsBytes(const [4, 5, 6]);

    final state = TravelBookEditorState(
      cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
      titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
      settings: const TravelBookBookSettings(),
      steps: const [
        TravelBookEditorStepState(
          memoryId: 'm1',
          title: 'Memory 1',
          dateLabel: '2026',
          allPhotoIds: ['duplicate'],
          pageGroups: [
            TravelBookPhotoPageGroup(id: 'g1', photoIds: ['duplicate']),
          ],
        ),
      ],
    );
    final result = service.prepare(
      editorState: state,
      photosByMemory: {
        'm1': [
          SourcePhoto(
            id: 'duplicate',
            memoryId: 'm1',
            localPath: first.path,
            createdAt: DateTime.utc(2026),
          ),
        ],
        'm2': [
          SourcePhoto(
            id: 'duplicate',
            memoryId: 'm2',
            localPath: second.path,
            createdAt: DateTime.utc(2026),
          ),
        ],
      },
      photoMetrics: const {
        'duplicate': PhotoMetrics(
          photoId: 'duplicate',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape,
        ),
      },
    );

    expect(result.availablePhotoIds, isEmpty);
    expect(result.editorState.steps.single.includedPhotoIds, isEmpty);
    expect(
      result.issues.where((issue) => issue.code == 'ambiguous_media_id'),
      hasLength(2),
    );
  });

  test('bucket/source memory mismatch is rejected', () async {
    final dir = await Directory.systemTemp.createTemp(
      'tb-preflight-owner-mismatch-',
    );
    addTearDown(() => dir.delete(recursive: true));
    final photo = File('${dir.path}/photo.jpg');
    await photo.writeAsBytes(const [1, 2, 3]);

    final state = TravelBookEditorState(
      cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
      titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
      settings: const TravelBookBookSettings(),
      steps: const [],
    );
    final result = service.prepare(
      editorState: state,
      photosByMemory: {
        'm1': [
          SourcePhoto(
            id: 'wrong-owner',
            memoryId: 'm2',
            localPath: photo.path,
            createdAt: DateTime.utc(2026),
          ),
        ],
      },
      photoMetrics: const {
        'wrong-owner': PhotoMetrics(
          photoId: 'wrong-owner',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape,
        ),
      },
    );

    expect(result.availablePhotoIds, isEmpty);
    expect(
      result.issues.map((issue) => issue.code),
      contains('media_memory_mismatch'),
    );
  });

  test(
    'content URI is rejected before File-based renderers reserve a slot',
    () {
      final state = TravelBookEditorState(
        cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
        settings: const TravelBookBookSettings(),
        steps: const [
          TravelBookEditorStepState(
            memoryId: 'm1',
            title: 'Memory',
            dateLabel: '2026',
            allPhotoIds: ['uri-photo'],
            pageGroups: [
              TravelBookPhotoPageGroup(id: 'g1', photoIds: ['uri-photo']),
            ],
          ),
        ],
      );

      final result = service.prepare(
        editorState: state,
        photosByMemory: {
          'm1': [
            SourcePhoto(
              id: 'uri-photo',
              memoryId: 'm1',
              localPath: 'content://media/external/images/42',
              createdAt: DateTime.utc(2026),
            ),
          ],
        },
        photoMetrics: const {
          'uri-photo': PhotoMetrics(
            photoId: 'uri-photo',
            width: 1600,
            height: 1000,
            orientation: PhotoOrientation.landscape,
          ),
        },
      );

      expect(result.availablePhotoIds, isEmpty);
      expect(result.editorState.steps.single.includedPhotoIds, isEmpty);
      expect(
        result.issues.map((issue) => issue.code),
        contains('missing_media'),
      );
    },
  );
}
