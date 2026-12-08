import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/daos/trip_dao.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_editor_state_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_selection.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editorial_copy.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  group('TravelBookEditorState', () {
    test('cover backgroundColorHex round-trips via JSON', () {
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(
          title: 'Mediterranean Openings',
          backgroundColorHex: '#E9EEF5',
          backgroundColorIsManual: true,
          yearLabel: '2024',
        ),
        titlePage: TravelBookTitlePageConfig(title: 'Mediterranean Openings'),
        settings: TravelBookBookSettings(
          formatId: TravelBookFormatId.polarstepsLandscape297x210,
          pageBackgroundColorHex: '#E8EEF5',
          textColorHex: '#17324D',
        ),
        steps: <TravelBookEditorStepState>[],
      );

      final decoded = TravelBookEditorState.fromJson(state.toJson());

      expect(decoded.version, travelBookEditorStateCurrentVersion);
      expect(decoded.cover.backgroundColorHex, '#E9EEF5');
      expect(decoded.cover.backgroundColorIsManual, isTrue);
      expect(decoded.settings.pageBackgroundColorHex, '#E8EEF5');
      expect(decoded.settings.textColorHex, '#17324D');
    });

    test('legacy custom cover colors migrate as explicit author intent', () {
      final custom = TravelBookCoverConfig.fromJson(const {
        'title': 'Trip',
        'yearLabel': '2026',
        'backgroundColorHex': '#23395B',
      });
      final defaultWhite = TravelBookCoverConfig.fromJson(const {
        'title': 'Trip',
        'yearLabel': '2026',
        'backgroundColorHex': '#FFFFFF',
      });

      expect(custom.backgroundColorIsManual, isTrue);
      expect(defaultWhite.backgroundColorIsManual, isFalse);
    });

    test('blurred mode survives JSON with a retained custom color', () {
      const cover = TravelBookCoverConfig(
        title: 'Trip',
        yearLabel: '2026',
        backgroundColorHex: '#23395B',
        backgroundColorIsManual: false,
      );

      final json = cover.toJson();
      final decoded = TravelBookCoverConfig.fromJson(json);

      expect(json['backgroundColorIsManual'], isFalse);
      expect(decoded.backgroundColorHex, '#23395B');
      expect(decoded.backgroundColorIsManual, isFalse);
    });

    test('removed generated templates round-trip as durable author intent', () {
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: [],
        excludedGeneratedTemplateIds: {
          TravelBookTemplateId.coverHero,
          TravelBookTemplateId.summaryEditorial,
        },
      );

      final decoded = TravelBookEditorState.fromJsonString(
        state.toJsonString(),
      );

      expect(decoded.excludedGeneratedTemplateIds, {
        TravelBookTemplateId.coverHero,
        TravelBookTemplateId.summaryEditorial,
      });
    });

    test(
      'a removed generated page can be restored without losing exclusions',
      () {
        const state = TravelBookEditorState(
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: [],
          excludedGeneratedTemplateIds: {
            TravelBookTemplateId.coverHero,
            TravelBookTemplateId.summaryEditorial,
            TravelBookTemplateId.summaryWorldMap,
          },
        );

        final restored = const TravelBookEditorStateService()
            .includeGeneratedTemplate(
              state,
              TravelBookTemplateId.summaryWorldMap,
            );

        expect(restored.excludedGeneratedTemplateIds, {
          TravelBookTemplateId.coverHero,
          TravelBookTemplateId.summaryEditorial,
        });
      },
    );

    test('manual cover year and cleared subtitle round-trip via JSON', () {
      const cover = TravelBookCoverConfig(
        title: 'Aegean',
        subtitle: 'Summer',
        yearLabel: '2025',
      );
      final state = TravelBookEditorState(
        cover: cover.copyWith(
          subtitle: null,
          yearLabel: '2024',
          yearLabelIsManual: true,
        ),
        titlePage: const TravelBookTitlePageConfig(title: 'Aegean'),
        settings: const TravelBookBookSettings(
          formatId: TravelBookFormatId.polarstepsLandscape297x210,
        ),
        steps: const [],
      );

      final decoded = TravelBookEditorState.fromJson(state.toJson());
      expect(decoded.cover.subtitle, isNull);
      expect(decoded.cover.yearLabel, '2024');
      expect(decoded.cover.yearLabelIsManual, isTrue);
    });

    test(
      'narrative placement intent round-trips and legacy state defaults automatic',
      () {
        const step = TravelBookEditorStepState(
          memoryId: 'm-narrative',
          title: 'Anı',
          dateLabel: '2026',
          allPhotoIds: ['p1'],
          pageGroups: [
            TravelBookPhotoPageGroup(id: 'g1', photoIds: ['p1']),
          ],
          narrativePlacement: TravelBookNarrativePlacement.separateTextPage,
        );
        const state = TravelBookEditorState(
          cover: TravelBookCoverConfig(
            title: 'Trip',
            yearLabel: '2024',
            yearLabelIsManual: true,
          ),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: [step],
        );

        final decoded = TravelBookEditorState.fromJsonString(
          state.toJsonString(),
        );
        expect(
          decoded.steps.single.narrativePlacement,
          TravelBookNarrativePlacement.separateTextPage,
        );

        final legacy = TravelBookEditorStepState.fromJson({
          'memoryId': 'legacy',
          'title': 'Legacy',
          'dateLabel': '2025',
          'allPhotoIds': const <String>[],
          'pageGroups': const <Object>[],
        });
        expect(
          legacy.narrativePlacement,
          TravelBookNarrativePlacement.automatic,
        );
      },
    );

    test(
      'missing legacy step title stays empty so localized composition can own fallback',
      () {
        final decoded = TravelBookEditorStepState.fromJson({
          'memoryId': 'legacy-without-title',
          'dateLabel': '2025',
          'allPhotoIds': const <String>[],
          'pageGroups': const <Object>[],
        });

        expect(decoded.title, isEmpty);
      },
    );

    test('unknown persisted enum values deserialize loss-aversely', () {
      final decoded = TravelBookEditorState.fromJson({
        'version': 5,
        'cover': {
          'title': 'Future-ish Cover',
          'yearLabel': '2026',
          'titlePosition': 'futureCornerPosition',
        },
        'titlePage': {'title': 'Future-ish Cover'},
        'settings': {
          'formatId': 'futureBookFormat',
          'themeColorId': 'futureThemeColor',
          'showStepText': true,
        },
        'steps': [
          {
            'memoryId': 'm1',
            'title': 'Memory',
            'dateLabel': '2026',
            'allPhotoIds': const <String>[],
            'pageGroups': const <Object>[],
            'stepMeta': {'enrichmentStatus': 'futureEnrichmentStatus'},
          },
        ],
      });

      expect(
        decoded.cover.titlePosition,
        TravelBookCoverTitlePosition.centerBottom,
      );
      expect(
        decoded.settings.formatId,
        TravelBookFormatId.polarstepsLandscape297x210,
      );
      expect(decoded.settings.themeColorId, TravelBookThemeColorId.oceanBlue);
      expect(
        decoded.steps.single.stepMeta?.enrichmentStatus,
        TravelBookStepEnrichmentStatus.notAttempted,
      );
    });

    test('missing cover backgroundColorHex defaults to white', () {
      final decoded = TravelBookEditorState.fromJson({
        'version': 1,
        'cover': {'title': 'Legacy Cover', 'yearLabel': '2024'},
        'titlePage': {'title': 'Legacy Cover'},
        'settings': {
          'formatId': 'polarstepsLandscape297x210',
          'themeColorId': 'oceanBlue',
          'showStepText': true,
        },
        'steps': const <Map<String, Object?>>[],
      });

      expect(decoded.cover.backgroundColorHex, '#FFFFFF');
    });

    test('manual semantic provenance round-trips via JSON', () {
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: <TravelBookEditorStepState>[
          TravelBookEditorStepState(
            memoryId: 'm1',
            title: 'Anı',
            locationLabel: 'Elle yazılan konum',
            locationLabelIsManual: true,
            dateLabel: 'Özel tarih etiketi',
            dateLabelIsManual: true,
            allPhotoIds: <String>[],
            pageGroups: <TravelBookPhotoPageGroup>[],
          ),
        ],
      );

      final decoded = TravelBookEditorState.fromJson(state.toJson());
      final step = decoded.steps.single;
      expect(decoded.version, travelBookEditorStateCurrentVersion);
      expect(step.locationLabel, 'Elle yazılan konum');
      expect(step.locationLabelIsManual, isTrue);
      expect(step.dateLabel, 'Özel tarih etiketi');
      expect(step.dateLabelIsManual, isTrue);
    });

    test('step metadata round-trips via JSON', () {
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2024'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(
          formatId: TravelBookFormatId.polarstepsLandscape297x210,
        ),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory-1',
            title: 'Singapore',
            countryId: 'SG',
            countryName: 'Singapore',
            placeName: 'Singapore',
            poiName: 'Changi Airport',
            locationLabel: 'Singapore',
            note: 'Departed with two bags and a dream.',
            rating: 4,
            dateLabel: 'Sep 9, 2024',
            tripDayNumber: 1,
            stepMeta: TravelBookStepMetaSnapshot(
              weatherCode: 61,
              weatherLabel: 'Rain',
              temperatureC: 32,
              altitudeM: 31,
              enrichmentStatus: TravelBookStepEnrichmentStatus.complete,
            ),
            allPhotoIds: ['p1', 'p2'],
            pageGroups: [
              TravelBookPhotoPageGroup(id: 'g1', photoIds: ['p1']),
            ],
            excludedPhotoIds: ['p2'],
          ),
        ],
      );

      final decoded = TravelBookEditorState.fromJson(state.toJson());
      final step = decoded.steps.single;

      expect(step.countryId, 'SG');
      expect(step.tripDayNumber, 1);
      expect(step.rating, 4);
      expect(step.stepMeta?.weatherLabel, 'Rain');
      expect(step.stepMeta?.altitudeM, 31);
      expect(
        step.stepMeta?.enrichmentStatus,
        TravelBookStepEnrichmentStatus.complete,
      );
      expect(step.excludedPhotoIds, ['p2']);
      expect(step.includedPhotoIds, ['p1']);
    });

    test('closing page settings round-trip via JSON', () {
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(
          showClosingPage: false,
          closingPageTitle: 'A Soft Goodbye',
          closingReflectionText: 'Custom line one.\nCustom line two.',
        ),
        steps: <TravelBookEditorStepState>[],
      );

      final decoded = TravelBookEditorState.fromJson(state.toJson());

      expect(decoded.settings.showClosingPage, isFalse);
      expect(decoded.settings.closingPageTitle, 'A Soft Goodbye');
      expect(
        decoded.settings.closingReflectionText,
        'Custom line one.\nCustom line two.',
      );
    });

    test('legacy settings enable the closing page by default', () {
      final decoded = TravelBookEditorState.fromJson({
        'version': 3,
        'cover': {'title': 'Trip', 'yearLabel': '2026'},
        'titlePage': {'title': 'Trip'},
        'settings': {
          'formatId': 'polarstepsLandscape297x210',
          'themeColorId': 'oceanBlue',
          'showStepText': true,
        },
        'steps': const <Map<String, Object?>>[],
      });

      expect(decoded.settings.showClosingPage, isTrue);
      expect(decoded.settings.showWeather, isFalse);
      expect(
        decoded.settings.closingPageTitle,
        TravelBookBookSettings.defaultClosingPageTitle,
      );
      expect(
        decoded.settings.closingReflectionText,
        TravelBookBookSettings.defaultClosingReflectionText,
      );
    });

    test('weather visibility survives settings JSON and copyWith', () {
      expect(const TravelBookBookSettings().showWeather, isFalse);
      expect(
        TravelBookBookSettings.fromJson({'showWeather': true}).showWeather,
        isTrue,
      );
      const hidden = TravelBookBookSettings(showWeather: false);

      final restored = TravelBookBookSettings.fromJson(hidden.toJson());

      expect(restored.showWeather, isFalse);
      expect(restored.copyWith(showWeather: true).showWeather, isTrue);
    });

    test(
      'blank closing settings normalize to localized defaults on demand',
      () {
        const service = TravelBookEditorStateService();
        const state = TravelBookEditorState(
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(
            closingPageTitle: '',
            closingReflectionText: '',
          ),
          steps: <TravelBookEditorStepState>[],
        );

        final normalized = service.normalizeClosingDefaults(
          state,
          localeTag: 'tr',
        );
        final copy = TravelBookEditorialCopy.forLocale('tr');

        expect(
          normalized.settings.closingPageTitle,
          copy.defaultClosingPageTitle,
        );
        expect(
          normalized.settings.closingReflectionText,
          copy.defaultClosingReflectionText,
        );
      },
    );

    test(
      'legacy automatic photo toggles preserve implicit selection semantics',
      () {
        const service = TravelBookEditorStateService();
        const state = TravelBookEditorState(
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: [
            TravelBookEditorStepState(
              memoryId: 'memory-1',
              title: 'A Day',
              dateLabel: 'May 11, 2026',
              allPhotoIds: ['p1', 'p2', 'p3'],
              pageGroups: <TravelBookPhotoPageGroup>[],
              excludedPhotoIds: <String>[],
              photoGroupingIsManual: false,
            ),
          ],
        );

        final excluded = service.togglePhotoIncluded(
          state,
          memoryId: 'memory-1',
          photoId: 'p2',
          included: false,
        );
        final excludedStep = excluded.steps.single;
        expect(excludedStep.pageGroups, isEmpty);
        expect(excludedStep.excludedPhotoIds, ['p2']);
        expect(resolveTravelBookSelectedPhotoIds(excludedStep), const [
          'p1',
          'p3',
        ]);

        final restored = service.togglePhotoIncluded(
          excluded,
          memoryId: 'memory-1',
          photoId: 'p2',
          included: true,
        );
        final restoredStep = restored.steps.single;
        expect(restoredStep.pageGroups, isEmpty);
        expect(restoredStep.excludedPhotoIds, isEmpty);
        expect(resolveTravelBookSelectedPhotoIds(restoredStep), const [
          'p1',
          'p2',
          'p3',
        ]);
      },
    );

    test('grouping presets keep excluded photos out of page groups', () {
      const service = TravelBookEditorStateService();
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory-1',
            title: 'A Day',
            dateLabel: 'May 11, 2026',
            allPhotoIds: ['p1', 'p2', 'p3', 'p4', 'p5'],
            pageGroups: [
              TravelBookPhotoPageGroup(
                id: 'g1',
                photoIds: ['p1', 'p2', 'p3', 'p4'],
              ),
            ],
            excludedPhotoIds: ['p5'],
          ),
        ],
      );

      final grouped = service.applyGroupingPreset(
        state,
        memoryId: 'memory-1',
        preset: TravelBookPhotoGroupingPreset.splitEven,
        photoMetrics: const <String, PhotoMetrics>{},
      );
      final step = grouped.steps.single;

      expect(step.pageGroups.map((group) => group.photoIds.length), [2, 2]);
      expect(step.includedPhotoIds, ['p1', 'p2', 'p3', 'p4']);
      expect(step.excludedPhotoIds, ['p5']);
    });

    test('grouping presets never create an unrenderable page group', () {
      const service = TravelBookEditorStateService();
      final photoIds = [for (var index = 1; index <= 14; index++) 'p$index'];
      final state = TravelBookEditorState(
        cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
        settings: const TravelBookBookSettings(),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory-1',
            title: 'A Day',
            dateLabel: 'May 11, 2026',
            allPhotoIds: photoIds,
            pageGroups: [
              TravelBookPhotoPageGroup(id: 'g1', photoIds: photoIds),
            ],
          ),
        ],
      );

      final grouped = service.applyGroupingPreset(
        state,
        memoryId: 'memory-1',
        preset: TravelBookPhotoGroupingPreset.singlePage,
        photoMetrics: const <String, PhotoMetrics>{},
      );
      final groups = grouped.steps.single.pageGroups;

      expect(groups.map((group) => group.photoIds.length), [6, 6, 2]);
      expect(groups.expand((group) => group.photoIds), photoIds);
      expect(
        groups.every(
          (group) =>
              group.photoIds.length <=
              TravelBookPhotoPageGroup.maxPhotosPerPage,
        ),
        isTrue,
      );
    });

    test('moving a photo within a group changes durable display order', () {
      const service = TravelBookEditorStateService();
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory-1',
            title: 'A Day',
            dateLabel: 'May 11, 2026',
            allPhotoIds: ['p1', 'p2', 'p3'],
            pageGroups: [
              TravelBookPhotoPageGroup(id: 'g1', photoIds: ['p1', 'p2', 'p3']),
            ],
          ),
        ],
      );

      final moved = service.movePhotoBetweenGroups(
        state,
        memoryId: 'memory-1',
        photoId: 'p3',
        targetGroupId: 'g1',
        targetIndex: 0,
      );

      expect(moved.steps.single.pageGroups.single.photoIds, ['p3', 'p1', 'p2']);
      expect(moved.steps.single.photoGroupingIsManual, isTrue);
    });

    test('an invalid target cannot silently remove a photo from its group', () {
      const service = TravelBookEditorStateService();
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory-1',
            title: 'A Day',
            dateLabel: 'May 11, 2026',
            allPhotoIds: ['p1'],
            pageGroups: [
              TravelBookPhotoPageGroup(id: 'g1', photoIds: ['p1']),
            ],
          ),
        ],
      );

      final unchanged = service.movePhotoBetweenGroups(
        state,
        memoryId: 'memory-1',
        photoId: 'p1',
        targetGroupId: 'missing-group',
      );

      expect(unchanged.toJsonString(), state.toJsonString());
    });

    test('complete page plan preserves an exact chosen two plus one split', () {
      const service = TravelBookEditorStateService();
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory-1',
            title: 'A Day',
            dateLabel: 'May 11, 2026',
            allPhotoIds: ['p1', 'p2', 'p3'],
            pageGroups: [
              TravelBookPhotoPageGroup(id: 'g1', photoIds: ['p1', 'p2', 'p3']),
            ],
          ),
        ],
      );

      final changed = service.replaceStepPhotoPlan(
        state,
        memoryId: 'memory-1',
        pagePhotoIds: const [
          ['p1', 'p3'],
          ['p2'],
        ],
        excludedPhotoIds: const [],
      );

      expect(changed.steps.single.pageGroups[0].photoIds, ['p1', 'p3']);
      expect(changed.steps.single.pageGroups[1].photoIds, ['p2']);
      expect(changed.steps.single.includedPhotoIds.toSet(), {'p1', 'p2', 'p3'});
      expect(changed.steps.single.photoGroupingIsManual, isTrue);
    });

    test('complete page plan atomically updates narrative placement', () {
      const service = TravelBookEditorStateService();
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory-1',
            title: 'A Day',
            dateLabel: 'May 11, 2026',
            note: 'Story',
            allPhotoIds: ['p1', 'p2'],
            pageGroups: [
              TravelBookPhotoPageGroup(id: 'g1', photoIds: ['p1', 'p2']),
            ],
            narrativePlacement: TravelBookNarrativePlacement.separateTextPage,
          ),
        ],
      );

      final changed = service.replaceStepPhotoPlan(
        state,
        memoryId: 'memory-1',
        pagePhotoIds: const [
          ['p1'],
          ['p2'],
        ],
        excludedPhotoIds: const [],
        narrativePlacement:
            TravelBookNarrativePlacement.shareWithFirstPhotoPage,
      );

      expect(
        changed.steps.single.narrativePlacement,
        TravelBookNarrativePlacement.shareWithFirstPhotoPage,
      );
      expect(changed.steps.single.pageGroups.map((group) => group.photoIds), [
        ['p1'],
        ['p2'],
      ]);
    });

    test('direct horizontal plan can clear a stale hero override', () {
      const service = TravelBookEditorStateService();
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory-1',
            title: 'A Day',
            dateLabel: 'May 11, 2026',
            allPhotoIds: ['p1', 'p2'],
            pageGroups: [
              TravelBookPhotoPageGroup(
                id: 'g1',
                photoIds: ['p1', 'p2'],
                heroPhotoIdOverride: 'p2',
              ),
            ],
          ),
        ],
      );

      final changed = service.replaceStepPhotoPlan(
        state,
        memoryId: 'memory-1',
        pagePhotoIds: const [
          ['p2', 'p1'],
        ],
        excludedPhotoIds: const [],
        clearHeroOverrides: true,
      );

      expect(changed.steps.single.pageGroups.single.photoIds, ['p2', 'p1']);
      expect(
        changed.steps.single.pageGroups.single.heroPhotoIdOverride,
        isNull,
      );
    });

    test('complete page plan rejects duplicates instead of losing data', () {
      const service = TravelBookEditorStateService();
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory-1',
            title: 'A Day',
            dateLabel: 'May 11, 2026',
            allPhotoIds: ['p1', 'p2'],
            pageGroups: [
              TravelBookPhotoPageGroup(id: 'g1', photoIds: ['p1', 'p2']),
            ],
          ),
        ],
      );

      expect(
        () => service.replaceStepPhotoPlan(
          state,
          memoryId: 'memory-1',
          pagePhotoIds: const [
            ['p1'],
            ['p1'],
          ],
          excludedPhotoIds: const ['p2'],
        ),
        throwsArgumentError,
      );
      expect(state.steps.single.includedPhotoIds, ['p1', 'p2']);
    });

    test(
      'photo page layout override round-trips and is backward compatible',
      () {
        const state = TravelBookEditorState(
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: [
            TravelBookEditorStepState(
              memoryId: 'memory-1',
              title: 'A Day',
              dateLabel: 'May 11, 2026',
              allPhotoIds: ['p1', 'p2'],
              pageGroups: [
                TravelBookPhotoPageGroup(
                  id: 'g1',
                  photoIds: ['p1', 'p2'],
                  layoutVariantOverride: TravelBookLayoutVariant.duoAsymmetric,
                  layoutPlanIdOverride: 'duo_asymmetric',
                ),
              ],
            ),
          ],
        );

        final decoded = TravelBookEditorState.fromJson(state.toJson());
        expect(
          decoded.steps.single.pageGroups.single.layoutVariantOverride,
          TravelBookLayoutVariant.duoAsymmetric,
        );
        expect(
          decoded.steps.single.pageGroups.single.layoutPlanIdOverride,
          'duo_asymmetric',
        );

        final legacy = TravelBookPhotoPageGroup.fromJson({
          'id': 'legacy',
          'photoIds': const ['p1', 'p2'],
        });
        expect(legacy.layoutVariantOverride, isNull);
        expect(legacy.layoutPlanIdOverride, isNull);
      },
    );

    test(
      'editor exposes only compatible layouts and stores a validated lock',
      () {
        const service = TravelBookEditorStateService();
        const state = TravelBookEditorState(
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: [
            TravelBookEditorStepState(
              memoryId: 'memory-1',
              title: 'A Day',
              dateLabel: 'May 11, 2026',
              allPhotoIds: ['p1', 'p2'],
              pageGroups: [
                TravelBookPhotoPageGroup(id: 'g1', photoIds: ['p1', 'p2']),
              ],
            ),
          ],
        );
        const metrics = <String, PhotoMetrics>{
          'p1': PhotoMetrics(
            photoId: 'p1',
            width: 900,
            height: 1500,
            orientation: PhotoOrientation.portrait,
          ),
          'p2': PhotoMetrics(
            photoId: 'p2',
            width: 1600,
            height: 1000,
            orientation: PhotoOrientation.landscape,
          ),
        };

        final compatible = service.compatiblePhotoPageLayouts(
          state,
          memoryId: 'memory-1',
          groupId: 'g1',
          photoMetrics: metrics,
        );
        expect(compatible, contains(TravelBookLayoutVariant.duoSideBySide));
        expect(
          compatible,
          isNot(contains(TravelBookLayoutVariant.duoAsymmetric)),
          reason: 'editor must not expose geometry that fails print quality',
        );
        expect(
          compatible,
          isNot(contains(TravelBookLayoutVariant.trioHeroTop)),
        );

        final locked = service.setPhotoGroupLayoutVariant(
          state,
          memoryId: 'memory-1',
          groupId: 'g1',
          variant: TravelBookLayoutVariant.duoSideBySide,
          photoMetrics: metrics,
        );
        expect(
          locked.steps.single.pageGroups.single.layoutVariantOverride,
          TravelBookLayoutVariant.duoSideBySide,
        );
        final persistedPlanId =
            locked.steps.single.pageGroups.single.layoutPlanIdOverride;
        expect(persistedPlanId, isNotNull);
        expect(
          persistedPlanId,
          startsWith(
            'v${TravelBookMemoryLayoutSolver.currentSolverVersion}:duo_side_by_side:',
          ),
        );
        expect(locked.steps.single.photoGroupingIsManual, isTrue);

        expect(
          () => service.setPhotoGroupLayoutVariant(
            state,
            memoryId: 'memory-1',
            groupId: 'g1',
            variant: TravelBookLayoutVariant.trioHeroTop,
            photoMetrics: metrics,
          ),
          throwsArgumentError,
        );
      },
    );

    test('editor exposes exact plan ids and persists an exact author lock', () {
      const service = TravelBookEditorStateService();
      const state = TravelBookEditorState(
        version: 3,
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: [
          TravelBookEditorStepState(
            memoryId: 'memory-1',
            title: 'A Day',
            dateLabel: 'May 11, 2026',
            allPhotoIds: ['p1', 'p2'],
            pageGroups: [
              TravelBookPhotoPageGroup(id: 'g1', photoIds: ['p1', 'p2']),
            ],
          ),
        ],
      );
      const metrics = <String, PhotoMetrics>{
        'p1': PhotoMetrics(
          photoId: 'p1',
          width: 900,
          height: 1500,
          orientation: PhotoOrientation.portrait,
        ),
        'p2': PhotoMetrics(
          photoId: 'p2',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape,
        ),
      };

      final options = service.compatiblePhotoPageLayoutOptions(
        state,
        memoryId: 'memory-1',
        groupId: 'g1',
        photoMetrics: metrics,
      );
      expect(options, isNotEmpty);
      expect(
        options.map((option) => option.planId).toSet().length,
        options.length,
      );
      final selected = options.firstWhere(
        (option) => option.variant == TravelBookLayoutVariant.duoSideBySide,
      );

      final locked = service.setPhotoGroupLayoutPlan(
        state,
        memoryId: 'memory-1',
        groupId: 'g1',
        planId: selected.planId,
        photoMetrics: metrics,
      );
      final group = locked.steps.single.pageGroups.single;
      expect(group.layoutPlanIdOverride, selected.planId);
      expect(
        group.layoutPlanIdOverride,
        startsWith(
          'v${TravelBookMemoryLayoutSolver.currentSolverVersion}:duo_side_by_side:',
        ),
      );
      expect(
        group.layoutVariantOverride,
        TravelBookLayoutVariant.duoSideBySide,
      );
      expect(locked.steps.single.photoGroupingIsManual, isTrue);
    });

    test(
      'single-photo editor exposes story orientations and persists card choice',
      () {
        const service = TravelBookEditorStateService();
        const state = TravelBookEditorState(
          version: 3,
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: [
            TravelBookEditorStepState(
              memoryId: 'memory-1',
              title: 'A Day',
              dateLabel: 'May 11, 2026',
              note: 'A story already exists.',
              allPhotoIds: ['p1'],
              pageGroups: [
                TravelBookPhotoPageGroup(id: 'g1', photoIds: ['p1']),
              ],
            ),
          ],
        );
        const metrics = <String, PhotoMetrics>{
          'p1': PhotoMetrics(
            photoId: 'p1',
            width: 1600,
            height: 1000,
            orientation: PhotoOrientation.landscape,
          ),
        };

        final options = service.compatiblePhotoPageLayoutOptions(
          state,
          memoryId: 'memory-1',
          groupId: 'g1',
          photoMetrics: metrics,
        );
        expect(options, hasLength(3));
        expect(
          options.map((option) => option.variant),
          <TravelBookLayoutVariant>[
            TravelBookLayoutVariant.singlePhotoStory,
            TravelBookLayoutVariant.singlePhotoCard,
            TravelBookLayoutVariant.singlePhotoStoryReversed,
          ],
        );

        final locked = service.setPhotoGroupLayoutPlan(
          state,
          memoryId: 'memory-1',
          groupId: 'g1',
          planId: TravelBookCompatiblePhotoLayoutOption.singlePhotoCardPlanId,
          photoMetrics: metrics,
        );
        final group = locked.steps.single.pageGroups.single;
        expect(
          group.layoutVariantOverride,
          TravelBookLayoutVariant.singlePhotoCard,
        );
        expect(group.layoutPlanIdOverride, isNull);
        expect(locked.steps.single.photoGroupingIsManual, isTrue);
      },
    );

    test(
      'exact lock survives identical membership and clears on reordered membership',
      () {
        // Exact geometry is tied to ordered photo membership, not just the set.
        const group = TravelBookPhotoPageGroup(
          id: 'g1',
          photoIds: ['p1', 'p2'],
          layoutVariantOverride: TravelBookLayoutVariant.duoAsymmetric,
          layoutPlanIdOverride: 'duo_asymmetric',
        );
        expect(
          group.withPhotoIds(const ['p1', 'p2']).layoutPlanIdOverride,
          'duo_asymmetric',
        );
        expect(
          group.withPhotoIds(const ['p2', 'p1']).layoutPlanIdOverride,
          isNull,
        );
      },
    );

    test(
      'changing ordered page membership invalidates a stale layout lock',
      () {
        const service = TravelBookEditorStateService();
        const state = TravelBookEditorState(
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: [
            TravelBookEditorStepState(
              memoryId: 'memory-1',
              title: 'A Day',
              dateLabel: 'May 11, 2026',
              allPhotoIds: ['p1', 'p2'],
              pageGroups: [
                TravelBookPhotoPageGroup(
                  id: 'g1',
                  photoIds: ['p1', 'p2'],
                  layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
                  layoutPlanIdOverride: 'duo_side_by_side',
                ),
              ],
            ),
          ],
        );

        final moved = service.movePhotoBetweenGroups(
          state,
          memoryId: 'memory-1',
          photoId: 'p2',
          targetGroupId: 'g1',
          targetIndex: 0,
        );

        expect(moved.steps.single.pageGroups.single.photoIds, ['p2', 'p1']);
        expect(
          moved.steps.single.pageGroups.single.layoutVariantOverride,
          isNull,
        );
        expect(
          moved.steps.single.pageGroups.single.layoutPlanIdOverride,
          isNull,
        );
      },
    );

    test(
      'manual source sync does not silently append newly discovered photos',
      () {
        const service = TravelBookEditorStateService();
        final createdAt = DateTime.utc(2026, 8, 1);
        final state = TravelBookEditorState(
          cover: const TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: const TravelBookTitlePageConfig(title: 'Trip'),
          settings: const TravelBookBookSettings(),
          steps: const <TravelBookEditorStepState>[
            TravelBookEditorStepState(
              memoryId: 'm1',
              title: 'Authored memory',
              dateLabel: 'Aug 1, 2026',
              allPhotoIds: <String>['p1', 'p2'],
              pageGroups: <TravelBookPhotoPageGroup>[
                TravelBookPhotoPageGroup(
                  id: 'g1',
                  photoIds: <String>['p1', 'p2'],
                  layoutVariantOverride: TravelBookLayoutVariant.duoSideBySide,
                ),
              ],
              photoGroupingIsManual: true,
            ),
          ],
        );
        final synced = service.syncWithSource(
          state: state,
          trip: TripSummary(
            id: 'trip',
            title: 'Trip',
            coverPhotoPath: null,
            createdAt: createdAt,
            startDate: createdAt,
            endDate: createdAt,
            memoryCount: 1,
            photoCount: 3,
            placeCount: 1,
            lastMemoryAt: createdAt,
          ),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            localeTag: 'en',
          ),
          memories: <SourceMemory>[
            SourceMemory(id: 'm1', title: 'Source', date: createdAt),
          ],
          photosByMemory: <String, List<SourcePhoto>>{
            'm1': <SourcePhoto>[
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
                createdAt: createdAt,
              ),
              SourcePhoto(
                id: 'p3',
                memoryId: 'm1',
                localPath: '/p3.jpg',
                createdAt: createdAt,
              ),
            ],
          },
          photoMetrics: const <String, PhotoMetrics>{
            'p1': PhotoMetrics(
              photoId: 'p1',
              width: 900,
              height: 1200,
              orientation: PhotoOrientation.portrait,
            ),
            'p2': PhotoMetrics(
              photoId: 'p2',
              width: 900,
              height: 1200,
              orientation: PhotoOrientation.portrait,
            ),
            'p3': PhotoMetrics(
              photoId: 'p3',
              width: 1600,
              height: 900,
              orientation: PhotoOrientation.landscape,
            ),
          },
        );

        final step = synced.steps.single;
        expect(step.allPhotoIds, const <String>['p1', 'p2', 'p3']);
        expect(step.pageGroups, hasLength(1));
        expect(step.pageGroups.single.photoIds, const <String>['p1', 'p2']);
        expect(
          step.pageGroups.single.layoutVariantOverride,
          TravelBookLayoutVariant.duoSideBySide,
        );
        expect(resolveTravelBookSelectedPhotoIds(step), const <String>[
          'p1',
          'p2',
        ]);
      },
    );

    test('source sync returns legacy book location to memory ownership', () {
      const service = TravelBookEditorStateService();
      final createdAt = DateTime.utc(2026, 8, 1);
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(
          title: 'Trip',
          yearLabel: '2024',
          yearLabelIsManual: true,
        ),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: <TravelBookEditorStepState>[
          TravelBookEditorStepState(
            memoryId: 'm1',
            title: 'Authored memory',
            locationLabel: 'Benim özel konumum',
            locationLabelIsManual: true,
            dateLabel: 'Yolculuğun İlk Günü',
            dateLabelIsManual: true,
            allPhotoIds: <String>['p1'],
            pageGroups: <TravelBookPhotoPageGroup>[
              TravelBookPhotoPageGroup(id: 'g1', photoIds: <String>['p1']),
            ],
          ),
        ],
      );
      final synced = service.syncWithSource(
        state: state,
        trip: TripSummary(
          id: 'trip',
          title: 'Trip',
          coverPhotoPath: null,
          createdAt: createdAt,
          startDate: createdAt,
          endDate: createdAt,
          memoryCount: 1,
          photoCount: 1,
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
            title: 'Kaynak başlık',
            date: createdAt,
            placeName: 'Kaynak Şehir',
            countryId: 'TR',
            countryName: 'Türkiye',
          ),
        ],
        photosByMemory: <String, List<SourcePhoto>>{
          'm1': <SourcePhoto>[
            SourcePhoto(
              id: 'p1',
              memoryId: 'm1',
              localPath: '/p1.jpg',
              createdAt: createdAt,
            ),
          ],
        },
        photoMetrics: const <String, PhotoMetrics>{
          'p1': PhotoMetrics(
            photoId: 'p1',
            width: 1600,
            height: 900,
            orientation: PhotoOrientation.landscape,
          ),
        },
      );

      final step = synced.steps.single;
      expect(step.locationLabel, 'Kaynak Şehir · Türkiye');
      expect(step.locationLabelIsManual, isFalse);
      expect(step.dateLabel, 'Yolculuğun İlk Günü');
      expect(step.dateLabelIsManual, isTrue);
      // Source-owned semantic fields still refresh normally.
      expect(step.placeName, 'Kaynak Şehir');
      expect(step.countryName, 'Türkiye');
      expect(synced.cover.yearLabel, '2024');
      expect(synced.cover.yearLabelIsManual, isTrue);
    });

    test(
      'source sync refreshes generated location and date when they are not authored',
      () {
        const service = TravelBookEditorStateService();
        final createdAt = DateTime.utc(2026, 8, 1);
        const state = TravelBookEditorState(
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: <TravelBookEditorStepState>[
            TravelBookEditorStepState(
              memoryId: 'm1',
              title: 'Automatic memory',
              locationLabel: 'Eski kaynak',
              dateLabel: 'Old source date',
              allPhotoIds: <String>['p1'],
              pageGroups: <TravelBookPhotoPageGroup>[
                TravelBookPhotoPageGroup(id: 'g1', photoIds: <String>['p1']),
              ],
            ),
          ],
        );
        final synced = service.syncWithSource(
          state: state,
          trip: TripSummary(
            id: 'trip',
            title: 'Trip',
            coverPhotoPath: null,
            createdAt: createdAt,
            startDate: createdAt,
            endDate: createdAt,
            memoryCount: 1,
            photoCount: 1,
            placeCount: 1,
            lastMemoryAt: createdAt,
          ),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            localeTag: 'en',
          ),
          memories: <SourceMemory>[
            SourceMemory(
              id: 'm1',
              title: 'Source',
              date: createdAt,
              placeName: 'New Place',
              countryName: 'Türkiye',
            ),
          ],
          photosByMemory: <String, List<SourcePhoto>>{
            'm1': <SourcePhoto>[
              SourcePhoto(
                id: 'p1',
                memoryId: 'm1',
                localPath: '/p1.jpg',
                createdAt: createdAt,
              ),
            ],
          },
          photoMetrics: const <String, PhotoMetrics>{
            'p1': PhotoMetrics(
              photoId: 'p1',
              width: 1600,
              height: 900,
              orientation: PhotoOrientation.landscape,
            ),
          },
        );

        final step = synced.steps.single;
        expect(step.locationLabel, 'New Place · Türkiye');
        expect(step.locationLabelIsManual, isFalse);
        expect(step.dateLabel, isNot('Old source date'));
        expect(step.dateLabelIsManual, isFalse);
      },
    );

    test(
      'source sync clears stale nullable source semantics when source removes them',
      () {
        const service = TravelBookEditorStateService();
        final createdAt = DateTime.utc(2026, 8, 1);
        const state = TravelBookEditorState(
          version: 5,
          cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
          titlePage: TravelBookTitlePageConfig(title: 'Trip'),
          settings: TravelBookBookSettings(),
          steps: <TravelBookEditorStepState>[
            TravelBookEditorStepState(
              memoryId: 'm1',
              title: 'Memory',
              countryId: 'TR',
              countryName: 'Türkiye',
              placeName: 'Konya',
              poiName: 'Alaaddin Tepesi',
              locationLabel: 'Konya · Türkiye',
              dateLabel: 'Aug 1, 2026',
              allPhotoIds: <String>[],
              pageGroups: <TravelBookPhotoPageGroup>[],
            ),
          ],
        );

        final synced = service.syncWithSource(
          state: state,
          trip: TripSummary(
            id: 'trip',
            title: 'Trip',
            coverPhotoPath: null,
            createdAt: createdAt,
            startDate: createdAt,
            endDate: createdAt,
            memoryCount: 1,
            photoCount: 0,
            placeCount: 0,
            lastMemoryAt: createdAt,
          ),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            localeTag: 'en',
          ),
          memories: <SourceMemory>[
            SourceMemory(id: 'm1', title: 'Memory', date: createdAt),
          ],
          photosByMemory: const <String, List<SourcePhoto>>{
            'm1': <SourcePhoto>[],
          },
          photoMetrics: const <String, PhotoMetrics>{},
        );

        final step = synced.steps.single;
        expect(synced.version, travelBookEditorStateCurrentVersion);
        expect(step.countryId, isNull);
        expect(step.countryName, isNull);
        expect(step.placeName, isNull);
        expect(step.poiName, isNull);
        expect(step.locationLabel, isNull);
        expect(step.locationLabelIsManual, isFalse);
      },
    );

    test('automatic source sync may absorb newly discovered photos', () {
      const service = TravelBookEditorStateService();
      final createdAt = DateTime.utc(2026, 8, 1);
      const state = TravelBookEditorState(
        cover: TravelBookCoverConfig(title: 'Trip', yearLabel: '2026'),
        titlePage: TravelBookTitlePageConfig(title: 'Trip'),
        settings: TravelBookBookSettings(),
        steps: <TravelBookEditorStepState>[
          TravelBookEditorStepState(
            memoryId: 'm1',
            title: 'Automatic memory',
            dateLabel: 'Aug 1, 2026',
            allPhotoIds: <String>['p1'],
            pageGroups: <TravelBookPhotoPageGroup>[
              TravelBookPhotoPageGroup(id: 'g1', photoIds: <String>['p1']),
            ],
            photoGroupingIsManual: false,
          ),
        ],
      );
      final synced = service.syncWithSource(
        state: state,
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
          localeTag: 'en',
        ),
        memories: <SourceMemory>[
          SourceMemory(id: 'm1', title: 'Source', date: createdAt),
        ],
        photosByMemory: <String, List<SourcePhoto>>{
          'm1': <SourcePhoto>[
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
              createdAt: createdAt,
            ),
          ],
        },
        photoMetrics: const <String, PhotoMetrics>{
          'p1': PhotoMetrics(
            photoId: 'p1',
            width: 900,
            height: 1200,
            orientation: PhotoOrientation.portrait,
          ),
          'p2': PhotoMetrics(
            photoId: 'p2',
            width: 1600,
            height: 900,
            orientation: PhotoOrientation.landscape,
          ),
        },
      );

      expect(
        resolveTravelBookSelectedPhotoIds(synced.steps.single).toSet(),
        const <String>{'p1', 'p2'},
      );
    });
  });
}
