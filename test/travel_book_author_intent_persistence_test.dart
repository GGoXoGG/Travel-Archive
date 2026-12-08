import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/daos/trip_dao.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_editor_state_migration_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_editor_state_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  group('Travel Book durable author intent', () {
    test(
      'manual chapter, semantic, and hero intent round-trip through JSON',
      () {
        const state = TravelBookEditorState(
          memoryOrderIsManual: true,
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: <TravelBookEditorStepState>[
            TravelBookEditorStepState(
              memoryId: 'm1',
              title: 'Benim başlığım',
              titleIsManual: true,
              note: 'Benim anlatımım',
              noteIsManual: true,
              locationLabel: 'Benim konumum',
              locationLabelIsManual: true,
              dateLabel: 'Yolculuğun ilk günü',
              dateLabelIsManual: true,
              allPhotoIds: <String>['p1', 'p2', 'p3'],
              pageGroups: <TravelBookPhotoPageGroup>[
                TravelBookPhotoPageGroup(
                  id: 'g1',
                  photoIds: <String>['p1', 'p2', 'p3'],
                  heroPhotoIdOverride: 'p2',
                ),
              ],
              photoGroupingIsManual: true,
            ),
          ],
        );

        final decoded = TravelBookEditorState.fromJsonString(
          state.toJsonString(),
        );
        final step = decoded.steps.single;
        final group = step.pageGroups.single;

        expect(decoded.version, travelBookEditorStateCurrentVersion);
        expect(decoded.memoryOrderIsManual, isTrue);
        expect(step.title, 'Benim başlığım');
        expect(step.titleIsManual, isTrue);
        expect(step.note, 'Benim anlatımım');
        expect(step.noteIsManual, isTrue);
        expect(step.locationLabelIsManual, isTrue);
        expect(step.dateLabelIsManual, isTrue);
        expect(group.photoIds, const <String>['p1', 'p2', 'p3']);
        expect(group.heroPhotoIdOverride, 'p2');
      },
    );

    test(
      'semantic edit/reset APIs preserve explicit ownership until reset',
      () {
        const service = TravelBookEditorStateService();
        const initial = TravelBookEditorState(
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: <TravelBookEditorStepState>[
            TravelBookEditorStepState(
              memoryId: 'm1',
              title: 'Source title',
              note: 'Source note',
              dateLabel: 'Aug 1, 2026',
              allPhotoIds: <String>[],
              pageGroups: <TravelBookPhotoPageGroup>[],
            ),
          ],
        );

        var state = service.updateMemoryTitle(
          initial,
          memoryId: 'm1',
          title: '  Kitap başlığı  ',
        );
        state = service.updateMemoryNote(
          state,
          memoryId: 'm1',
          note: 'Satır 1  \nSatır 2   ',
        );
        state = service.updateMemoryLocationLabel(
          state,
          memoryId: 'm1',
          locationLabel: '  Konya · Türkiye ',
        );
        state = service.updateMemoryDateLabel(
          state,
          memoryId: 'm1',
          dateLabel: '  İlk gün ',
        );

        final authored = state.steps.single;
        expect(authored.title, 'Kitap başlığı');
        expect(authored.titleIsManual, isTrue);
        expect(authored.note, 'Satır 1\nSatır 2');
        expect(authored.noteIsManual, isTrue);
        expect(authored.locationLabel, 'Konya · Türkiye');
        expect(authored.locationLabelIsManual, isTrue);
        expect(authored.dateLabel, 'İlk gün');
        expect(authored.dateLabelIsManual, isTrue);

        state = service.resetMemoryTitleToSource(state, memoryId: 'm1');
        state = service.resetMemoryNoteToSource(state, memoryId: 'm1');
        state = service.resetMemoryLocationToSource(state, memoryId: 'm1');
        state = service.resetMemoryDateToSource(state, memoryId: 'm1');
        final reset = state.steps.single;
        expect(reset.titleIsManual, isFalse);
        expect(reset.noteIsManual, isFalse);
        expect(reset.locationLabelIsManual, isFalse);
        expect(reset.dateLabelIsManual, isFalse);
      },
    );

    test(
      'manual memory order survives source refresh and appends new memories',
      () {
        const service = TravelBookEditorStateService();
        final createdAt = DateTime.utc(2026, 8, 1);
        const initial = TravelBookEditorState(
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: <TravelBookEditorStepState>[
            TravelBookEditorStepState(
              memoryId: 'm1',
              title: 'One',
              dateLabel: '1',
              allPhotoIds: <String>[],
              pageGroups: <TravelBookPhotoPageGroup>[],
            ),
            TravelBookEditorStepState(
              memoryId: 'm2',
              title: 'Two',
              dateLabel: '2',
              allPhotoIds: <String>[],
              pageGroups: <TravelBookPhotoPageGroup>[],
            ),
          ],
        );

        final reordered = service.reorderMemories(initial, const <String>[
          'm2',
          'm1',
        ]);
        expect(reordered.memoryOrderIsManual, isTrue);
        expect(reordered.steps.map((step) => step.memoryId), const <String>[
          'm2',
          'm1',
        ]);

        final synced = service.syncWithSource(
          state: reordered,
          trip: TripSummary(
            id: 'trip',
            title: 'Trip',
            coverPhotoPath: null,
            createdAt: createdAt,
            startDate: createdAt,
            endDate: createdAt.add(const Duration(days: 2)),
            memoryCount: 3,
            photoCount: 0,
            placeCount: 3,
            lastMemoryAt: createdAt.add(const Duration(days: 2)),
          ),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            localeTag: 'tr-TR',
          ),
          memories: <SourceMemory>[
            SourceMemory(id: 'm1', title: 'Source One', date: createdAt),
            SourceMemory(
              id: 'm2',
              title: 'Source Two',
              date: createdAt.add(const Duration(days: 1)),
            ),
            SourceMemory(
              id: 'm3',
              title: 'Source Three',
              date: createdAt.add(const Duration(days: 2)),
            ),
          ],
          photosByMemory: const <String, List<SourcePhoto>>{
            'm1': <SourcePhoto>[],
            'm2': <SourcePhoto>[],
            'm3': <SourcePhoto>[],
          },
          photoMetrics: const <String, PhotoMetrics>{},
        );

        expect(synced.memoryOrderIsManual, isTrue);
        expect(synced.steps.map((step) => step.memoryId), const <String>[
          'm2',
          'm1',
          'm3',
        ]);
      },
    );

    test(
      'source refresh preserves manual title and note but refreshes source-owned fields',
      () {
        const service = TravelBookEditorStateService();
        final createdAt = DateTime.utc(2026, 8, 1);
        const initial = TravelBookEditorState(
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: <TravelBookEditorStepState>[
            TravelBookEditorStepState(
              memoryId: 'm1',
              title: 'Authored title',
              titleIsManual: true,
              note: 'Authored note',
              noteIsManual: true,
              placeName: 'Old place',
              countryName: 'Old country',
              locationLabel: 'Old source label',
              dateLabel: 'Old source date',
              allPhotoIds: <String>[],
              pageGroups: <TravelBookPhotoPageGroup>[],
            ),
          ],
        );

        final synced = service.syncWithSource(
          state: initial,
          trip: TripSummary(
            id: 'trip',
            title: 'Trip',
            coverPhotoPath: null,
            createdAt: createdAt,
            startDate: createdAt,
            endDate: createdAt,
            memoryCount: 1,
            photoCount: 0,
            placeCount: 1,
            lastMemoryAt: createdAt,
          ),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            localeTag: 'tr-TR',
          ),
          memories: <SourceMemory>[
            SourceMemory(
              id: 'm1',
              title: 'New source title',
              note: 'New source note',
              date: createdAt,
              placeName: 'Konya',
              countryName: 'Türkiye',
            ),
          ],
          photosByMemory: const <String, List<SourcePhoto>>{
            'm1': <SourcePhoto>[],
          },
          photoMetrics: const <String, PhotoMetrics>{},
        );

        final step = synced.steps.single;
        expect(step.title, 'Authored title');
        expect(step.titleIsManual, isTrue);
        expect(step.note, 'Authored note');
        expect(step.noteIsManual, isTrue);
        expect(step.placeName, 'Konya');
        expect(step.countryName, 'Türkiye');
        expect(step.locationLabel, 'Konya · Türkiye');
        expect(step.locationLabelIsManual, isFalse);
      },
    );

    test(
      'hero selection is durable without rewriting authored photo order',
      () {
        const service = TravelBookEditorStateService();
        const metrics = <String, PhotoMetrics>{
          'p1': PhotoMetrics(
            photoId: 'p1',
            width: 1600,
            height: 900,
            orientation: PhotoOrientation.landscape,
          ),
          'p2': PhotoMetrics(
            photoId: 'p2',
            width: 900,
            height: 1400,
            orientation: PhotoOrientation.portrait,
          ),
          'p3': PhotoMetrics(
            photoId: 'p3',
            width: 1500,
            height: 1000,
            orientation: PhotoOrientation.landscape,
          ),
        };
        const initial = TravelBookEditorState(
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: <TravelBookEditorStepState>[
            TravelBookEditorStepState(
              memoryId: 'm1',
              title: 'Memory',
              dateLabel: 'Aug 1, 2026',
              allPhotoIds: <String>['p1', 'p2', 'p3'],
              pageGroups: <TravelBookPhotoPageGroup>[
                TravelBookPhotoPageGroup(
                  id: 'g1',
                  photoIds: <String>['p1', 'p2', 'p3'],
                ),
              ],
            ),
          ],
        );

        final changed = service.setPhotoGroupHero(
          initial,
          memoryId: 'm1',
          groupId: 'g1',
          photoMetrics: metrics,
          photoId: 'p2',
        );
        final group = changed.steps.single.pageGroups.single;

        expect(group.photoIds, const <String>['p1', 'p2', 'p3']);
        expect(group.heroPhotoIdOverride, 'p2');
        expect(changed.steps.single.photoGroupingIsManual, isTrue);

        expect(
          () => service.setPhotoGroupHero(
            initial,
            memoryId: 'm1',
            groupId: 'g1',
            photoMetrics: metrics,
            photoId: 'missing',
          ),
          throwsArgumentError,
        );
      },
    );

    test(
      'source sync keeps hero identity but releases a layout that no longer makes it dominant',
      () {
        const service = TravelBookEditorStateService();
        final createdAt = DateTime.utc(2026, 8, 1);
        const initial = TravelBookEditorState(
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: <TravelBookEditorStepState>[
            TravelBookEditorStepState(
              memoryId: 'm1',
              title: 'Memory',
              dateLabel: 'Aug 1, 2026',
              allPhotoIds: <String>['p1', 'p2'],
              pageGroups: <TravelBookPhotoPageGroup>[
                TravelBookPhotoPageGroup(
                  id: 'g1',
                  photoIds: <String>['p1', 'p2'],
                  heroPhotoIdOverride: 'p2',
                  layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
                ),
              ],
              photoGroupingIsManual: true,
            ),
          ],
        );
        final photos = <SourcePhoto>[
          SourcePhoto(
            id: 'p1',
            memoryId: 'm1',
            localPath: '/p1.jpg',
            createdAt: createdAt,
          ),
          SourcePhoto(
            id: 'p2',
            memoryId: 'm1',
            localPath: '/p2.jpg',
            createdAt: createdAt.add(const Duration(minutes: 1)),
          ),
        ];
        const metrics = <String, PhotoMetrics>{
          'p1': PhotoMetrics(
            photoId: 'p1',
            width: 1000,
            height: 1500,
            orientation: PhotoOrientation.portrait,
          ),
          'p2': PhotoMetrics(
            photoId: 'p2',
            width: 1000,
            height: 1500,
            orientation: PhotoOrientation.portrait,
          ),
        };

        final synced = service.syncWithSource(
          state: initial,
          trip: TripSummary(
            id: 'trip',
            title: 'Trip',
            coverPhotoPath: null,
            createdAt: createdAt,
            startDate: createdAt,
            endDate: createdAt,
            memoryCount: 1,
            photoCount: 2,
            placeCount: 1,
            lastMemoryAt: createdAt,
          ),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            localeTag: 'tr-TR',
          ),
          memories: <SourceMemory>[
            SourceMemory(id: 'm1', title: 'Memory', date: createdAt),
          ],
          photosByMemory: <String, List<SourcePhoto>>{'m1': photos},
          photoMetrics: metrics,
        );

        final group = synced.steps.single.pageGroups.single;
        expect(group.heroPhotoIdOverride, 'p2');
        expect(group.layoutVariantOverride, isNull);
        expect(group.layoutPlanIdOverride, isNull);
        expect(group.photoIds, const <String>['p1', 'p2']);
      },
    );

    test(
      'migration keeps hero with its photo when an oversized legacy group splits',
      () {
        const migration = TravelBookEditorStateMigrationService();
        final photoIds = <String>[for (var i = 1; i <= 8; i++) 'p$i'];
        final legacy = TravelBookEditorState(
          version: 7,
          cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
          settings: const TravelBookBookSettings(),
          steps: <TravelBookEditorStepState>[
            TravelBookEditorStepState(
              memoryId: 'm1',
              title: 'Memory',
              dateLabel: '2026',
              allPhotoIds: photoIds,
              photoGroupingIsManual: true,
              pageGroups: <TravelBookPhotoPageGroup>[
                TravelBookPhotoPageGroup(
                  id: 'g1',
                  photoIds: photoIds,
                  heroPhotoIdOverride: 'p7',
                ),
              ],
            ),
          ],
        );

        final migrated = migration.migrate(legacy);
        expect(migrated.version, travelBookEditorStateCurrentVersion);
        expect(migrated.steps.single.pageGroups, hasLength(2));
        expect(
          migrated.steps.single.pageGroups.first.heroPhotoIdOverride,
          isNull,
        );
        expect(migrated.steps.single.pageGroups.last.heroPhotoIdOverride, 'p7');
        expect(
          migration.migrate(migrated).toJsonString(),
          migrated.toJsonString(),
        );
      },
    );

    test(
      'source sync structurally migrates legacy state before merging source data',
      () {
        const service = TravelBookEditorStateService();
        final createdAt = DateTime.utc(2026, 8, 1);
        final ids = <String>[
          for (var index = 1; index <= 8; index++) 'p$index',
        ];
        final legacy = TravelBookEditorState(
          version: 7,
          cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
          settings: const TravelBookBookSettings(),
          steps: <TravelBookEditorStepState>[
            TravelBookEditorStepState(
              memoryId: 'm1',
              title: 'Legacy',
              dateLabel: '2026',
              allPhotoIds: ids,
              photoGroupingIsManual: true,
              pageGroups: <TravelBookPhotoPageGroup>[
                TravelBookPhotoPageGroup(
                  id: 'oversized',
                  photoIds: ids,
                  heroPhotoIdOverride: 'p7',
                ),
              ],
            ),
          ],
        );
        final photos = <SourcePhoto>[
          for (var index = 0; index < ids.length; index++)
            SourcePhoto(
              id: ids[index],
              memoryId: 'm1',
              localPath: '/${ids[index]}.jpg',
              createdAt: createdAt.add(Duration(minutes: index)),
            ),
        ];
        final metrics = <String, PhotoMetrics>{
          for (final id in ids)
            id: PhotoMetrics(
              photoId: id,
              width: 1600,
              height: 1200,
              orientation: PhotoOrientation.landscape,
            ),
        };

        final synced = service.syncWithSource(
          state: legacy,
          trip: TripSummary(
            id: 'trip',
            title: 'Trip',
            coverPhotoPath: null,
            createdAt: createdAt,
            startDate: createdAt,
            endDate: createdAt,
            memoryCount: 1,
            photoCount: ids.length,
            placeCount: 1,
            lastMemoryAt: createdAt,
          ),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            localeTag: 'tr-TR',
          ),
          memories: <SourceMemory>[
            SourceMemory(id: 'm1', title: 'Source', date: createdAt),
          ],
          photosByMemory: <String, List<SourcePhoto>>{'m1': photos},
          photoMetrics: metrics,
        );

        final step = synced.steps.single;
        expect(synced.version, travelBookEditorStateCurrentVersion);
        expect(step.pageGroups, hasLength(2));
        expect(step.pageGroups.first.photoIds, ids.take(6).toList());
        expect(step.pageGroups.last.photoIds, ids.skip(6).toList());
        expect(step.pageGroups.first.heroPhotoIdOverride, isNull);
        expect(step.pageGroups.last.heroPhotoIdOverride, 'p7');
        expect(step.photoGroupingIsManual, isTrue);
      },
    );

    test('source sync fails closed for a future editor schema', () {
      const service = TravelBookEditorStateService();
      final createdAt = DateTime.utc(2026, 8, 1);
      const future = TravelBookEditorState(
        version: travelBookEditorStateCurrentVersion + 1,
        cover: TravelBookCoverConfig(title: 'Future', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Future'),
        settings: TravelBookBookSettings(),
        steps: <TravelBookEditorStepState>[],
      );

      expect(
        () => service.syncWithSource(
          state: future,
          trip: TripSummary(
            id: 'trip',
            title: 'Trip',
            coverPhotoPath: null,
            createdAt: createdAt,
            startDate: createdAt,
            endDate: createdAt,
            memoryCount: 0,
            photoCount: 0,
            placeCount: 0,
            lastMemoryAt: createdAt,
          ),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            localeTag: 'tr-TR',
          ),
          memories: const <SourceMemory>[],
          photosByMemory: const <String, List<SourcePhoto>>{},
          photoMetrics: const <String, PhotoMetrics>{},
        ),
        throwsUnsupportedError,
      );
    });
  });
}
