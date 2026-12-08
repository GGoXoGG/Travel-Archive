import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_composition_options_service.dart';
import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter/foundation.dart';
import 'package:travel_archive/core/media/media_work_scheduler.dart';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value, Variable;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/database/daos/travel_book_dao.dart';
import 'package:travel_archive/core/database/daos/trip_dao.dart';
import 'package:travel_archive/core/media/media_reference_store.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/features/poi/application/poi_reversibility_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_composition_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_media_preflight_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_media_reference_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_metrics_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_project_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_step_enrichment_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editorial_copy.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_source_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'support/vnext_geo_package_fixture.dart';
import 'support/vnext_user_geo_fixture.dart';

void main() {
  group('TravelBookProjectService', () {
    late AppDatabase db;
    late TravelBookDao dao;
    late TripDao tripDao;
    late TravelBookProjectService service;
    late VNextTestGeoHarness geo;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      dao = db.travelBookDao;
      tripDao = db.tripDao;
      geo = await openVNextTestGeoHarness(db);
      service = TravelBookProjectService(
        dao: dao,
        sourceService: TravelBookSourceService(
          db,
          tripDao,
          geoRepositoryLoader: () async => geo.repository,
        ),
        photoMetricsService: TravelBookPhotoMetricsService(
          dao,
          verifySourceFreshness: false,
        ),
        compositionService: const TravelBookCompositionService(
          mediaPreflight: TravelBookMediaPreflightService(
            verifyFileSystem: false,
          ),
        ),
        mediaReferences: TravelBookMediaReferenceService(
          database: db,
          references: MediaReferenceStore(db),
        ),
        stepEnrichmentService: const _FakeTravelBookStepEnrichmentService(),
        autosaveDelay: const Duration(milliseconds: 20),
        autosaveRetryDelay: const Duration(milliseconds: 5),
      );
      await _seedTripGraph(db);
    });

    tearDown(() async {
      await service.dispose();
      await geo.close();
      await db.close();
    });

    test(
      'weather coordinates come from the immutable destination database',
      () async {
        final source = TravelBookSourceService(
          db,
          tripDao,
          geoRepositoryLoader: () async => geo.repository,
        );
        final destination = await geo.repository.immutableDestination(
          'istanbul',
        );
        expect(destination, isNotNull);
        final directory = await Directory.systemTemp.createTemp(
          'weather_catalog',
        );
        addTearDown(() => directory.delete(recursive: true));
        final urls = <Uri>[];
        final enrichment = TravelBookStepEnrichmentService(
          resolveDestination: source.resolveWeatherDestination,
          cacheDirectory: () async => directory,
          now: () => DateTime(2026, 10, 1),
          client: MockClient((request) async {
            urls.add(request.url);
            return http.Response(
              '{"daily":{"time":["2018-05-12"],"weather_code":[61],"temperature_2m_mean":[18.4]}}',
              200,
            );
          }),
        );
        final result = await enrichment.enrichStep(
          step: const TravelBookEditorStepState(
            memoryId: 'privacy',
            title: 'Test',
            note: '',
            dateLabel: '',
            allPhotoIds: [],
            pageGroups: [],
          ),
          memory: SourceMemory(
            id: 'privacy',
            date: DateTime(2018, 5, 12),
            poiLat: 48.85837,
            poiLon: 2.29448,
            placeId: 'istanbul',
          ),
          localeTag: 'en',
        );
        expect(
          urls.single.queryParameters['latitude'],
          destination!.lat.toStringAsFixed(4),
        );
        expect(
          urls.single.queryParameters['longitude'],
          destination.lon.toStringAsFixed(4),
        );
        expect(urls.single.toString(), isNot(contains('48.85837')));
        expect(urls.single.toString(), isNot(contains('2.29448')));
        expect(urls.single.toString(), isNot(contains('2018-05-12')));
        expect(result.stepMeta!.temperatureC, 18.4);
      },
    );

    for (final failWeather in [false, true]) {
      test(
        'weather downloads only when Appearance is enabled (failure=$failWeather)',
        () async {
          final directory = await Directory.systemTemp.createTemp(
            'weather_opt_in',
          );
          addTearDown(() => directory.delete(recursive: true));
          final requests = <Uri>[];
          final source = TravelBookSourceService(
            db,
            tripDao,
            geoRepositoryLoader: () async => geo.repository,
          );
          await service.dispose();
          service = TravelBookProjectService(
            dao: dao,
            sourceService: source,
            photoMetricsService: TravelBookPhotoMetricsService(
              dao,
              verifySourceFreshness: false,
            ),
            compositionService: const TravelBookCompositionService(
              mediaPreflight: TravelBookMediaPreflightService(
                verifyFileSystem: false,
              ),
            ),
            stepEnrichmentService: TravelBookStepEnrichmentService(
              resolveDestination: source.resolveWeatherDestination,
              now: () => DateTime(2026, 10, 1),
              cacheDirectory: () async => directory,
              client: MockClient((request) async {
                requests.add(request.url);
                return failWeather
                    ? http.Response('offline', 503)
                    : http.Response(
                        '{"daily":{"time":["2024-10-12","2024-10-13"],"weather_code":[61,0],"temperature_2m_mean":[18.4,20.0]}}',
                        200,
                      );
              }),
            ),
          );
          final project = await service.createPolarstepsProject(
            sourceScope: BookSourceScope(tripId: 'trip-1'),
            // Even a legacy caller cannot trigger enrichment during creation.
            prefs: const TravelBookGenerationPrefs(
              themeId: TravelBookThemeId.minimal,
              showWeather: true,
              localeTag: 'en',
            ),
          );
          var state = await service.getEditorState(project.id);
          expect(state.settings.showWeather, isFalse);
          expect(requests, isEmpty);
          await service.regenerateProject(project.id);
          expect(requests, isEmpty);

          state = await service.updateBookSettings(
            project.id,
            state.settings.copyWith(showWeather: true),
          );
          expect(state.settings.showWeather, isTrue);
          expect(requests, hasLength(1));
          expect(
            state.steps.first.stepMeta?.temperatureC,
            failWeather ? isNull : 18.4,
          );
          expect(requests.single.queryParameters['start_date'], '2010-01-01');
          expect(requests.single.queryParameters['end_date'], '2026-10-01');
          final destination = await source.resolveWeatherDestination(
            'istanbul',
          );
          expect(
            requests.single.queryParameters['latitude'],
            destination!.lat.toStringAsFixed(4),
          );

          await service.regenerateProject(project.id);
          final enabledWeather = (await dao.getPagesByProject(project.id))
              .expand(
                (page) =>
                    TravelBookPageSpec.fromJsonString(page.specJson).blocks,
              )
              .whereType<StepMetaBlock>()
              .where((block) => block.weatherCode != null);
          expect(enabledWeather, failWeather ? isEmpty : isNotEmpty);
          state = await service.updateBookSettings(
            project.id,
            state.settings.copyWith(showStepText: false),
          );
          await service.regenerateProject(project.id);
          expect(requests, hasLength(1));

          state = await service.updateBookSettings(
            project.id,
            state.settings.copyWith(showWeather: false),
          );
          await service.regenerateProject(project.id);
          expect(requests, hasLength(1));
          expect(
            (await service.getEditorState(project.id)).settings.showWeather,
            isFalse,
          );
          state = await service.updateBookSettings(
            project.id,
            state.settings.copyWith(showWeather: true),
          );
          expect(requests, hasLength(failWeather ? 2 : 1));
          expect(state.settings.showWeather, isTrue);
          await service.regenerateProject(project.id);
          expect(
            (await dao.getProject(project.id))!.status,
            TravelBookStatus.ready.name,
          );
        },
      );
    }

    for (final before2010 in [false, true]) {
      test(
        'weather unavailable still creates a book (before2010=$before2010)',
        () async {
          if (before2010) {
            await db.customStatement(
              'UPDATE memory_entries SET entry_date_time = ?',
              [DateTime(2008, 6, 15).millisecondsSinceEpoch],
            );
          }
          var clientCreations = 0;
          await service.dispose();
          service = TravelBookProjectService(
            dao: dao,
            sourceService: TravelBookSourceService(
              db,
              tripDao,
              geoRepositoryLoader: () async => geo.repository,
            ),
            photoMetricsService: TravelBookPhotoMetricsService(
              dao,
              verifySourceFreshness: false,
            ),
            compositionService: const TravelBookCompositionService(
              mediaPreflight: TravelBookMediaPreflightService(
                verifyFileSystem: false,
              ),
            ),
            // Real enrichment, with an unresolved canonical destination.
            stepEnrichmentService: TravelBookStepEnrichmentService(
              resolveDestination: (id) async =>
                  before2010 ? geo.repository.immutableDestination(id) : null,
              clientFactory: () {
                clientCreations++;
                throw StateError('Weather must not request a client');
              },
            ),
          );
          final project = await service.createPolarstepsProject(
            sourceScope: BookSourceScope(tripId: 'trip-1'),
            prefs: const TravelBookGenerationPrefs(
              themeId: TravelBookThemeId.minimal,
              localeTag: 'en',
            ),
          );
          expect(project.status, TravelBookStatus.ready.name);
          expect(await service.getPages(project.id), isNotEmpty);
          final state = await service.getEditorState(project.id);
          final enabled = await service.updateBookSettings(
            project.id,
            state.settings.copyWith(showWeather: true),
          );
          expect(
            enabled.steps.every((step) => step.stepMeta?.hasWeather != true),
            isTrue,
          );
          await service.regenerateProject(project.id);
          expect(clientCreations, 0);
        },
      );
    }

    test(
      'dispose failure keeps pending autosave retryable instead of dropping it',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
          ),
        );
        await db.customStatement('''
          CREATE TRIGGER fail_travel_book_autosave
          BEFORE UPDATE ON travel_book_projects
          WHEN NEW.id = '${project.id}'
          BEGIN SELECT RAISE(ABORT, 'injected autosave failure'); END
        ''');
        addTearDown(
          () => db.customStatement(
            'DROP TRIGGER IF EXISTS fail_travel_book_autosave',
          ),
        );

        service.scheduleProjectSave(
          project.id,
          TravelBookProjectsCompanion(title: const Value('Recovered title')),
        );
        await expectLater(service.dispose(), throwsA(isA<Object>()));

        await db.customStatement('DROP TRIGGER fail_travel_book_autosave');
        TravelBookProject? recovered;
        for (var attempt = 0; attempt < 50; attempt += 1) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
          recovered = await dao.getProject(project.id);
          if (recovered?.title == 'Recovered title') break;
        }
        expect(recovered?.title, 'Recovered title');
        await service.dispose();
      },
    );

    test(
      'createProject persists selections, pages, and ready status',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            subtitle: 'A week away',
            localeTag: 'en',
          ),
        );

        expect(project.status, TravelBookStatus.ready.name);
        expect(
          project.editorStateVersion,
          TravelBookProjectService.currentEditorStateVersion,
        );
        expect(
          TravelBookProjectService.currentEditorStateVersion,
          travelBookEditorStateCurrentVersion,
        );

        final selections = await dao.getMemorySelections(project.id);
        final pages = await dao.getPagesByProject(project.id);

        expect(selections, hasLength(2));
        expect(pages.isNotEmpty, isTrue);
        expect(pages.first.pageKind, TravelBookPageKind.cover.name);
        expect(pages.last.pageKind, TravelBookPageKind.back.name);
        expect(
          pages.last.templateId,
          TravelBookTemplateId.closingReflection.name,
        );
      },
    );

    test('map-page preference marks the published book stale', () async {
      final project = await service.createPolarstepsProject(
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
        ),
      );
      expect(project.mapPagesEnabled, isTrue);

      await service.updateMapPagesEnabled(project.id, false);
      final updated = await dao.getProject(project.id);

      expect(updated?.mapPagesEnabled, isFalse);
      expect(updated?.previewState, TravelBookPreviewState.stale.name);
      expect(updated!.draftRevision, greaterThan(project.generatedRevision));
      expect(
        (await service.getEditorState(project.id)).excludedGeneratedTemplateIds,
        contains(TravelBookTemplateId.summaryWorldMap),
      );

      await service.updateMapPagesEnabled(project.id, true);
      expect(
        (await service.getEditorState(project.id)).excludedGeneratedTemplateIds,
        isNot(contains(TravelBookTemplateId.summaryWorldMap)),
      );
    });

    test('adds an outside-source memory as a canonical chapter', () async {
      await db
          .into(db.memoryEntries)
          .insert(
            MemoryEntriesCompanion.insert(
              id: 'memory-outside',
              title: const Value('Independent memory'),
              entryDateTime: DateTime(2025, 6, 1).millisecondsSinceEpoch,
            ),
          );
      await db
          .into(db.photos)
          .insert(
            PhotosCompanion.insert(
              id: 'photo-outside',
              memoryEntryId: 'memory-outside',
              localPath: '/photos/photo-outside.jpg',
              createdAt: DateTime(2025, 6, 1).millisecondsSinceEpoch,
            ),
          );
      final project = await service.createPolarstepsProject(
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
        ),
      );

      final state = await service.addMemoryToBook(
        project.id,
        memoryId: 'memory-outside',
      );

      expect(
        state.steps.any(
          (step) => step.memoryId == 'memory-outside' && step.included,
        ),
        isTrue,
      );
      final selections = await dao.getMemorySelections(project.id);
      expect(
        selections.any((selection) => selection.memoryId == 'memory-outside'),
        isTrue,
      );
    });

    test(
      'removing a memory excludes its generated pages after regeneration',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
          ),
        );

        await service.toggleStepIncluded(
          project.id,
          memoryId: 'memory-1',
          included: false,
        );
        await service.regenerateProject(project.id);

        final state = await service.getEditorState(project.id);
        final pages = await service.getPages(project.id);
        expect(
          state.steps
              .singleWhere((step) => step.memoryId == 'memory-1')
              .included,
          isFalse,
        );
        expect(pages.where((page) => page.memoryId == 'memory-1'), isEmpty);
        expect(pages.where((page) => page.memoryId == 'memory-2'), isNotEmpty);
      },
    );

    test(
      'removing a generated fixed page persists across regeneration',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
          ),
        );

        await service.excludeGeneratedTemplate(
          project.id,
          TravelBookTemplateId.coverHero,
        );
        await service.regenerateProject(project.id);
        await service.regenerateProject(project.id);

        final state = await service.getEditorState(project.id);
        final pages = await service.getPages(project.id);
        expect(
          state.excludedGeneratedTemplateIds,
          contains(TravelBookTemplateId.coverHero),
        );
        expect(
          pages.where(
            (page) => page.templateId == TravelBookTemplateId.coverHero.name,
          ),
          isEmpty,
        );
        expect(
          pages.where(
            (page) => page.pageKind == TravelBookPageKind.memory.name,
          ),
          isNotEmpty,
        );

        await service.includeGeneratedTemplate(
          project.id,
          TravelBookTemplateId.coverHero,
        );
        await service.regenerateProject(project.id);
        final restoredState = await service.getEditorState(project.id);
        final restoredPages = await service.getPages(project.id);
        expect(
          restoredState.excludedGeneratedTemplateIds,
          isNot(contains(TravelBookTemplateId.coverHero)),
        );
        expect(restoredPages.first.pageKind, TravelBookPageKind.cover.name);
      },
    );

    test(
      'page duplication creates an independent manual page in place',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
          ),
        );
        final before = await dao.getPagesByProject(project.id);
        final source = before.firstWhere(
          (page) =>
              !TravelBookPageKind.values.byName(page.pageKind).isStructural,
        );

        final duplicate = await service.duplicatePage(source.id);
        final after = await dao.getPagesByProject(project.id);
        final sourceIndex = after.indexWhere((page) => page.id == source.id);
        final savedProject = await dao.getProject(project.id);

        expect(duplicate.id, isNot(source.id));
        expect(duplicate.isManual, isTrue);
        expect(duplicate.specJson, source.specJson);
        expect(after[sourceIndex + 1].id, duplicate.id);
        expect(
          after.map((page) => page.pageNumber),
          orderedEquals(List<int>.generate(after.length, (index) => index)),
        );
        expect(savedProject?.previewState, TravelBookPreviewState.stale.name);
        expect(savedProject!.draftRevision, greaterThan(project.draftRevision));
      },
    );

    test('structural pages cannot be duplicated', () async {
      final project = await service.createPolarstepsProject(
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
        ),
      );
      final cover = (await dao.getPagesByProject(project.id)).first;

      await expectLater(
        service.duplicatePage(cover.id),
        throwsA(isA<StateError>()),
      );
    });

    test(
      'book duplication preserves content with independent identities',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
          ),
        );
        final sourcePages = await dao.getPagesByProject(project.id);
        final sourceSelections = await dao.getMemorySelections(project.id);

        final duplicate = await service.duplicateProject(
          projectId: project.id,
          title: 'Independent copy',
        );
        final copiedPages = await dao.getPagesByProject(duplicate.id);
        final copiedSelections = await dao.getMemorySelections(duplicate.id);

        expect(duplicate.id, isNot(project.id));
        expect(duplicate.title, 'Independent copy');
        expect(copiedPages, hasLength(sourcePages.length));
        expect(
          copiedPages
              .map((page) => page.id)
              .toSet()
              .intersection(sourcePages.map((page) => page.id).toSet()),
          isEmpty,
        );
        expect(
          copiedPages.map((page) => page.specJson),
          orderedEquals(sourcePages.map((page) => page.specJson)),
        );
        expect(
          copiedSelections.map((selection) => selection.memoryId),
          orderedEquals(
            sourceSelections.map((selection) => selection.memoryId),
          ),
        );
      },
    );

    test('rapid cover-title edits persist the newest title', () async {
      final project = await service.createPolarstepsProject(
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.modernMagazine,
          formatId: TravelBookFormatId.polarstepsLandscape297x210,
          themeColorId: TravelBookThemeColorId.oceanBlue,
          coverBackgroundColorHex: '#E9EEF5',
          showStepText: true,
          localeTag: 'en',
        ),
      );

      await Future.wait(<Future<TravelBookEditorState>>[
        service.updateCoverTitle(project.id, 'I'),
        service.updateCoverTitle(project.id, 'Is'),
        service.updateCoverTitle(project.id, 'Istanbul'),
      ]);

      final savedState = await service.getEditorState(project.id);
      final savedProject = await dao.getProject(project.id);
      expect(savedState.cover.title, 'Istanbul');
      expect(savedProject?.title, 'Istanbul');
    });

    test(
      'complete photo plan persists an exact two plus one split and regenerates it',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );
        final before = await dao.getProject(project.id);

        await service.replaceStepPhotoPlan(
          project.id,
          memoryId: 'memory-1',
          pagePhotoIds: const [
            ['photo-1', 'photo-4'],
            ['photo-3'],
          ],
          excludedPhotoIds: const [],
        );

        final persisted = await service.getEditorState(project.id);
        final step = persisted.steps.firstWhere(
          (candidate) => candidate.memoryId == 'memory-1',
        );
        final afterPlan = await dao.getProject(project.id);
        expect(step.photoGroupingIsManual, isTrue);
        expect(step.pageGroups.map((group) => group.photoIds), [
          ['photo-1', 'photo-4'],
          ['photo-3'],
        ]);
        expect(afterPlan?.previewState, TravelBookPreviewState.stale.name);
        expect(afterPlan!.draftRevision, before!.draftRevision + 1);

        await service.saveAndGenerate(project.id);

        final memoryPages = (await dao.getPagesByProject(project.id))
            .where((page) => page.memoryId == 'memory-1')
            .map((page) => TravelBookPageSpec.fromJsonString(page.specJson))
            .toList(growable: false);
        final photoIdsByPage = [
          for (final spec in memoryPages)
            [
              for (final block in spec.blocks)
                if (block is PhotoBlock)
                  block.photoId
                else if (block is PhotoGridBlock)
                  for (final photo in block.photos) photo.photoId,
            ],
        ].where((ids) => ids.isNotEmpty).toList(growable: false);
        expect(photoIdsByPage, [
          ['photo-1', 'photo-4'],
          ['photo-3'],
        ]);
      },
    );

    test(
      'distribution previews match generated page order and prose after reflow',
      () async {
        await db.customStatement(
          'UPDATE memory_entries SET note = ? WHERE id = ?',
          [
            List.filled(
              4,
              'We walked through the quiet streets in the early morning and watched the sunlight reach the old stone walls.',
            ).join(' '),
            'memory-1',
          ],
        );
        for (var choiceIndex = 0; choiceIndex < 3; choiceIndex++) {
          final project = await service.createPolarstepsProject(
            sourceScope: BookSourceScope(tripId: 'trip-1'),
            prefs: const TravelBookGenerationPrefs(
              themeId: TravelBookThemeId.modernMagazine,
              formatId: TravelBookFormatId.polarstepsLandscape297x210,
              themeColorId: TravelBookThemeColorId.oceanBlue,
              showStepText: true,
              localeTag: 'en',
            ),
          );
          final before = await service.getEditorState(project.id);
          final options = await service.compatibleMemoryCompositions(
            project.id,
            memoryId: 'memory-1',
          );
          expect(options.length, greaterThan(choiceIndex));
          expect(
            (await service.getEditorState(project.id)).toJsonString(),
            before.toJsonString(),
          );
          final choice = options[choiceIndex];
          await service.applyMemoryComposition(
            project.id,
            memoryId: 'memory-1',
            option: choice,
          );
          await service.saveAndGenerate(project.id);
          final pages = (await dao.getPagesByProject(project.id))
              .where((p) => p.memoryId == 'memory-1')
              .map((p) => p.specJson)
              .toList();
          expect(
            pages,
            choice.previewSpecs!.map((s) => s.toJsonString()).toList(),
          );
          final refreshed = await service.compatibleMemoryCompositions(
            project.id,
            memoryId: 'memory-1',
          );
          for (final active in refreshed.where((o) => o.matchesRenderedPages)) {
            expect(
              active.previewSpecs!.map((s) => s.toJsonString()).toList(),
              pages,
            );
          }
        }
      },
    );

    test(
      'project API advertises and persists complete engine-valid memory compositions',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            coverBackgroundColorHex: '#E9EEF5',
            showStepText: true,
            localeTag: 'en',
          ),
        );

        final options = await service.compatibleMemoryCompositions(
          project.id,
          memoryId: 'memory-1',
        );
        expect(options, isNotEmpty);
        final option = options.firstWhere(
          (candidate) => candidate.photoPages.isNotEmpty,
        );

        final saved = await service.applyMemoryComposition(
          project.id,
          memoryId: 'memory-1',
          option: option,
        );
        final step = saved.steps.firstWhere(
          (candidate) => candidate.memoryId == 'memory-1',
        );
        expect(step.photoGroupingIsManual, isTrue);
        expect(step.narrativePlacement, option.narrativePlacement);
        expect(
          step.pageGroups.map((group) => group.photoIds).toList(),
          option.photoPages.map((page) => page.photoIds).toList(),
        );
        expect(
          step.pageGroups.map((group) => group.layoutPlanIdOverride).toList(),
          option.photoPages.map((page) => page.layoutPlanId).toList(),
        );

        await service.saveAndGenerate(project.id);
        final renderedSpecs = (await dao.getPagesByProject(project.id))
            .where((p) => p.memoryId == 'memory-1')
            .map((p) => p.specJson)
            .toList();
        expect(option.previewSpecs, isNotNull);
        expect(
          renderedSpecs,
          option.previewSpecs!.map((s) => s.toJsonString()).toList(),
        );
        expect(option.pageCount, renderedSpecs.length);
        final regenerated = await service.getEditorState(project.id);
        final regeneratedStep = regenerated.steps.firstWhere(
          (candidate) => candidate.memoryId == 'memory-1',
        );
        expect(regeneratedStep.photoGroupingIsManual, isTrue);
        expect(regeneratedStep.narrativePlacement, option.narrativePlacement);
        expect(
          regeneratedStep.pageGroups.map((group) => group.photoIds).toList(),
          option.photoPages.map((page) => page.photoIds).toList(),
        );
      },
    );

    test(
      'two selected photos persist as two one-photo pages after regeneration',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );
        await service.replaceStepPhotoPlan(
          project.id,
          memoryId: 'memory-1',
          pagePhotoIds: const [
            ['photo-1', 'photo-4'],
          ],
          excludedPhotoIds: const ['photo-3'],
        );

        final options = await service.compatibleMemoryCompositions(
          project.id,
          memoryId: 'memory-1',
        );
        final split = options.firstWhere(
          (option) =>
              option.pageCount == 2 &&
              option.photoPages.map((page) => page.photoIds.length).join('+') ==
                  '1+1',
        );
        await service.applyMemoryComposition(
          project.id,
          memoryId: 'memory-1',
          option: split,
        );
        await service.saveAndGenerate(project.id);

        final regenerated = await service.getEditorState(project.id);
        final step = regenerated.steps.firstWhere(
          (candidate) => candidate.memoryId == 'memory-1',
        );
        expect(
          step.pageGroups.map((group) => group.photoIds.length),
          orderedEquals(const [1, 1]),
        );
        final generatedMemoryPages = (await dao.getPagesByProject(
          project.id,
        )).where((page) => page.memoryId == 'memory-1').toList(growable: false);
        expect(generatedMemoryPages, hasLength(2));
      },
    );

    test(
      'project API rejects a compatible composition after source semantics change',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            coverBackgroundColorHex: '#E9EEF5',
            showStepText: true,
            localeTag: 'en',
          ),
        );
        final options = await service.compatibleMemoryCompositions(
          project.id,
          memoryId: 'memory-1',
        );
        expect(options, isNotEmpty);
        final stale = options.first;

        await db.customStatement(
          "UPDATE memory_entries SET title = 'Source title changed' "
          "WHERE id = 'memory-1'",
        );

        await expectLater(
          service.applyMemoryComposition(
            project.id,
            memoryId: 'memory-1',
            option: stale,
          ),
          throwsA(
            isA<StateError>().having(
              (error) => error.message.toString(),
              'message',
              contains('memory content changed'),
            ),
          ),
        );
      },
    );

    test(
      'picker work is scoped to one memory and unchanged photos are not decoded again',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );
        final executor = _CountingPhotoExecutor();
        final composer = _CountingPickerComposer();
        final probe = TravelBookProjectService(
          dao: dao,
          sourceService: TravelBookSourceService(
            db,
            tripDao,
            geoRepositoryLoader: () async => geo.repository,
          ),
          photoMetricsService: TravelBookPhotoMetricsService(
            dao,
            verifySourceFreshness: false,
          ),
          compositionService: composer,
          mediaWorkExecutor: executor,
          stepEnrichmentService: const _FakeTravelBookStepEnrichmentService(),
        );
        addTearDown(probe.dispose);
        final timer = Stopwatch()..start();
        await probe.compatibleMemoryCompositions(
          project.id,
          memoryId: 'memory-1',
        );
        final coldMs = timer.elapsedMilliseconds;
        expect(executor.photoIds.toSet(), {'photo-1', 'photo-3', 'photo-4'});
        expect(composer.stepCounts, isNotEmpty);
        expect(composer.stepCounts.every((count) => count == 1), isTrue);
        executor.photoIds.clear();
        composer.stepCounts.clear();
        timer.reset();
        await probe.compatibleMemoryCompositions(
          project.id,
          memoryId: 'memory-1',
        );
        final warmMs = timer.elapsedMilliseconds;
        expect(executor.photoIds, isEmpty);
        expect(composer.stepCounts.every((count) => count == 1), isTrue);
        final page = (await dao.getPagesByProject(project.id)).firstWhere(
          (p) =>
              p.memoryId == 'memory-1' &&
              TravelBookPageSpec.fromJsonString(
                    p.specJson,
                  ).blocks.whereType<PhotoBlock>().length >=
                  2,
        );
        composer.stepCounts.clear();
        await probe.renderedPageLayoutOptions(
          project.id,
          pageId: page.id,
          expectedSpecJson: page.specJson,
        );
        expect(executor.photoIds, isEmpty);
        expect(composer.stepCounts, isNotEmpty);
        expect(composer.stepCounts.every((count) => count == 1), isTrue);
        final dir = await Directory.systemTemp.createTemp(
          'book-signal-freshness',
        );
        addTearDown(() => dir.delete(recursive: true));
        final file = File('${dir.path}/changed.jpg');
        await file.writeAsBytes([1, 2, 3]);
        await db.customStatement(
          'UPDATE photos SET local_path = ? WHERE id = ?',
          [file.path, 'photo-1'],
        );
        await probe.compatibleMemoryCompositions(
          project.id,
          memoryId: 'memory-1',
        );
        expect(executor.photoIds, ['photo-1']);
        executor.photoIds.clear();
        await file.writeAsBytes([1, 2, 3, 4, 5]);
        await probe.compatibleMemoryCompositions(
          project.id,
          memoryId: 'memory-1',
        );
        expect(executor.photoIds, ['photo-1']);
        debugPrint(
          'Picker host timing coldMs=$coldMs warmMs=$warmMs; composedSteps=1; unchangedDecodeCount=0',
        );
      },
    );

    test(
      'short story offers legacy card and preserves its page on apply',
      () async {
        await db.customStatement(
          'UPDATE memory_entries SET note = ? WHERE id = ?',
          ['A quiet morning.', 'memory-1'],
        );
        await db.customStatement(
          "UPDATE photos SET memory_entry_id = 'memory-2' WHERE id IN ('photo-3', 'photo-4')",
        );
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );
        final pages = await dao.getPagesByProject(project.id);
        final page = pages.firstWhere(
          (p) =>
              p.memoryId == 'memory-1' &&
              TravelBookPageSpec.fromJsonString(
                p.specJson,
              ).blocks.whereType<PhotoBlock>().isNotEmpty,
        );
        final choices = await service.renderedPageLayoutOptions(
          project.id,
          pageId: page.id,
          expectedSpecJson: page.specJson,
        );
        expect(
          choices.options.map((o) => o.planId),
          containsAll([
            'single-photo-story-v1',
            'single-photo-story-reversed-v1',
            'single-photo-card-v1',
          ]),
        );
        final card = choices.options.firstWhere(
          (o) => o.planId == 'single-photo-card-v1',
        );
        await service.setRenderedPageLayoutPlan(
          project.id,
          pageId: page.id,
          expectedSpecJson: page.specJson,
          expectedRevision: choices.revision,
          planId: card.planId,
        );
        await service.saveAndGenerate(project.id);
        final after = await dao.getPagesByProject(project.id);
        expect(after.length, pages.length);
        expect(
          after.firstWhere((p) => p.memoryId == 'memory-1').specJson,
          card.previewSpec!.toJsonString(),
        );
        final cardPage = after.firstWhere((p) => p.memoryId == 'memory-1');
        final reopened = await service.renderedPageLayoutOptions(
          project.id,
          pageId: cardPage.id,
          expectedSpecJson: cardPage.specJson,
        );
        expect(
          reopened.options.map((o) => o.planId).toSet(),
          choices.options.map((o) => o.planId).toSet(),
        );
        final distributions = await service.compatibleMemoryCompositions(
          project.id,
          memoryId: 'memory-1',
          maxOptions: 1,
        );
        final activeId = travelBookActiveMemoryCompositionOptionId(
          step: (await service.getEditorState(
            project.id,
          )).steps.firstWhere((s) => s.memoryId == 'memory-1'),
          options: distributions,
        );
        expect(activeId, isNotNull);
        final active = distributions.firstWhere((o) => o.id == activeId);
        expect(
          active.previewSpecs!.map((s) => s.toJsonString()),
          after.where((p) => p.memoryId == 'memory-1').map((p) => p.specJson),
        );
        final beforeNoOp = (await service.getEditorState(
          project.id,
        )).toJsonString();
        await service.applyMemoryComposition(
          project.id,
          memoryId: 'memory-1',
          option: active,
        );
        expect(
          (await service.getEditorState(project.id)).toJsonString(),
          beforeNoOp,
        );
        expect(
          (await dao.getPagesByProject(project.id)).map((p) => p.specJson),
          after.map((p) => p.specJson),
        );
      },
    );

    test('page layout rejects moving a story onto another page', () async {
      await db.customStatement(
        'UPDATE memory_entries SET note = ? WHERE id = ?',
        [
          List.filled(
            4,
            'We walked through the quiet streets in the early morning and watched the sunlight reach the old stone walls.',
          ).join(' '),
          'memory-1',
        ],
      );
      final project = await service.createPolarstepsProject(
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.modernMagazine,
          formatId: TravelBookFormatId.polarstepsLandscape297x210,
          themeColorId: TravelBookThemeColorId.oceanBlue,
          showStepText: true,
          localeTag: 'en',
        ),
      );
      final pages = await dao.getPagesByProject(project.id);
      final page = pages.firstWhere((p) {
        final spec = TravelBookPageSpec.fromJsonString(p.specJson);
        return p.memoryId == 'memory-1' &&
            spec.templateId == TravelBookTemplateId.memoryStoryOpener &&
            spec.blocks.whereType<PhotoBlock>().isNotEmpty &&
            spec.blocks.whereType<TextBlock>().any(
              (b) => b.field == 'note' && b.displayValue.isNotEmpty,
            );
      });
      final before = await service.getEditorState(project.id);
      final choices = await service.renderedPageLayoutOptions(
        project.id,
        pageId: page.id,
        expectedSpecJson: page.specJson,
      );
      expect(
        choices.options.map((o) => o.planId),
        isNot(contains('single-photo-card-v1')),
      );
      await expectLater(
        service.setRenderedPageLayoutPlan(
          project.id,
          pageId: page.id,
          expectedSpecJson: page.specJson,
          expectedRevision: choices.revision,
          planId: 'single-photo-card-v1',
        ),
        throwsA(anyOf(isA<StateError>(), isA<ArgumentError>())),
      );
      expect(
        (await service.getEditorState(project.id)).toJsonString(),
        before.toJsonString(),
      );
      expect(
        (await dao.getPagesByProject(project.id)).map((p) => p.specJson),
        pages.map((p) => p.specJson),
      );
      expect(choices.options.length, 2);
      for (final option in choices.options) {
        expect(option.previewSpec, isNotNull);
        expect(option.previewTheme, isNotNull);
      }
      final reversed = choices.options.firstWhere(
        (o) => o.planId == 'single-photo-story-reversed-v1',
      );
      await service.setRenderedPageLayoutPlan(
        project.id,
        pageId: page.id,
        expectedSpecJson: page.specJson,
        expectedRevision: choices.revision,
        planId: reversed.planId,
      );
      await service.saveAndGenerate(project.id);
      final changed = await dao.getPagesByProject(project.id);
      expect(changed.length, pages.length);
      List<String> content(List<TravelBookPage> book) => [
        for (final p in book)
          [
            for (final block in TravelBookPageSpec.fromJsonString(
              p.specJson,
            ).blocks)
              if (block is TextBlock)
                '${block.field}:${block.displayValue}'
              else if (block is PhotoBlock)
                block.photoId
              else if (block is PhotoGridBlock)
                ...block.photos.map((p) => p.photoId),
          ].join('|'),
      ];
      expect(content(changed), content(pages));
      final mirrored = changed.firstWhere(
        (p) =>
            TravelBookPageSpec.fromJsonString(p.specJson).layoutVariant ==
            TravelBookLayoutVariant.singlePhotoStoryReversed,
      );
      expect(reversed.previewSpec!.toJsonString(), mirrored.specJson);
      final again = await service.renderedPageLayoutOptions(
        project.id,
        pageId: mirrored.id,
        expectedSpecJson: mirrored.specJson,
      );
      expect(again.options.length, 2);
      await service.setRenderedPageLayoutPlan(
        project.id,
        pageId: mirrored.id,
        expectedSpecJson: mirrored.specJson,
        expectedRevision: again.revision,
        planId: 'single-photo-story-v1',
      );
      await service.saveAndGenerate(project.id);
      expect(content(await dao.getPagesByProject(project.id)), content(pages));
    });

    test(
      'visible page layout query is read-only and selection survives generation',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );
        List<String> ids(TravelBookPage page) => [
          for (final block in TravelBookPageSpec.fromJsonString(
            page.specJson,
          ).blocks)
            if (block is PhotoBlock)
              block.photoId
            else if (block is PhotoGridBlock)
              for (final photo in block.photos) photo.photoId,
        ];
        final pages = await dao.getPagesByProject(project.id);
        final target = pages.firstWhere(
          (p) => p.memoryId == 'memory-1' && ids(p).length >= 2,
        );
        final before = await service.getEditorState(project.id);
        final initialStep = before.steps.firstWhere(
          (s) => s.memoryId == 'memory-1',
        );
        expect(
          initialStep.pageGroups.any(
            (g) =>
                g.photoIds.length == ids(target).length &&
                g.photoIds.toSet().containsAll(ids(target)),
          ),
          isFalse,
          reason:
              'Fixture must reproduce automatic pagination diverging from seed groups',
        );
        final choices = await service.renderedPageLayoutOptions(
          project.id,
          pageId: target.id,
          expectedSpecJson: target.specJson,
        );
        expect(choices.options.length, greaterThan(1));
        for (final choice in choices.options) {
          expect(choice.previewSpec, isNotNull);
          expect(choice.previewTheme, isNotNull);
        }
        expect(
          (await service.getEditorState(project.id)).toJsonString(),
          before.toJsonString(),
        );
        final option = choices.options.firstWhere(
          (o) => o.planId != choices.selectedPlanId,
        );
        await service.setRenderedPageLayoutPlan(
          project.id,
          pageId: target.id,
          expectedSpecJson: target.specJson,
          expectedRevision: choices.revision,
          planId: option.planId,
        );
        await expectLater(
          service.setRenderedPageLayoutPlan(
            project.id,
            pageId: target.id,
            expectedSpecJson: target.specJson,
            expectedRevision: choices.revision,
            planId: option.planId,
          ),
          throwsStateError,
        );
        await service.saveAndGenerate(project.id);
        final after = await dao.getPagesByProject(project.id);
        expect(after.length, pages.length);
        List<String> textByPage(List<TravelBookPage> book) => [
          for (final p in book)
            if (p.memoryId != null)
              TravelBookPageSpec.fromJsonString(p.specJson).blocks
                  .whereType<TextBlock>()
                  .map((b) => '${b.field}:${b.displayValue}')
                  .join('|'),
        ];
        expect(textByPage(after), textByPage(pages));
        final beforeGroups = pages
            .where((p) => p.memoryId == 'memory-1' && ids(p).isNotEmpty)
            .map(ids)
            .toList();
        final afterGroups = after
            .where((p) => p.memoryId == 'memory-1' && ids(p).isNotEmpty)
            .map(ids)
            .toList();
        expect(afterGroups, beforeGroups);
        final updated = after.firstWhere(
          (p) =>
              ids(p).toSet().containsAll(ids(target)) &&
              ids(p).length == ids(target).length,
        );
        expect(
          TravelBookPageSpec.fromJsonString(
            updated.specJson,
          ).blocks.whereType<PhotoLayoutBlock>().single.planId,
          option.planId,
        );
        final undone = await service.undoEditor(project.id);
        expect(
          undone!.steps
              .firstWhere((s) => s.memoryId == 'memory-1')
              .pageGroups
              .map((g) => g.toJson())
              .toList(),
          initialStep.pageGroups.map((g) => g.toJson()).toList(),
        );
      },
    );

    test(
      'exact no-crop plan lock survives page photo override and regeneration',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );

        var state = await service.replaceStepPhotoPlan(
          project.id,
          memoryId: 'memory-1',
          pagePhotoIds: const [
            ['photo-1', 'photo-4'],
            ['photo-3'],
          ],
          excludedPhotoIds: const [],
        );
        final step = state.steps.firstWhere(
          (candidate) => candidate.memoryId == 'memory-1',
        );
        final duoGroup = step.pageGroups.firstWhere(
          (group) => group.photoIds.length == 2,
        );
        final options = await service.compatiblePhotoPageLayoutOptions(
          project.id,
          memoryId: 'memory-1',
          groupId: duoGroup.id,
        );
        expect(options.length, greaterThan(1));
        expect(options.every((option) => option.rects.isNotEmpty), isTrue);
        expect(
          options.every(
            (option) => option.rects.length == option.slotPhotoIds.length,
          ),
          isTrue,
        );
        // Choose a non-default compatible topology so a later variant-only
        // re-solve would be observable as a regression.
        final locked = options.last;
        state = await service.setPhotoGroupLayoutPlan(
          project.id,
          memoryId: 'memory-1',
          groupId: duoGroup.id,
          planId: locked.planId,
        );
        await service.saveAndGenerate(project.id);

        TravelBookPage duoPage(List<TravelBookPage> pages) =>
            pages.firstWhere((page) {
              if (page.memoryId != 'memory-1') return false;
              final spec = TravelBookPageSpec.fromJsonString(page.specJson);
              final ids = <String>{
                for (final block in spec.blocks)
                  if (block is PhotoBlock)
                    block.photoId
                  else if (block is PhotoGridBlock)
                    for (final photo in block.photos) photo.photoId,
              };
              return ids.length == 2 &&
                  ids.contains('photo-1') &&
                  ids.contains('photo-4');
            });

        final beforePage = duoPage(await dao.getPagesByProject(project.id));
        final beforeSpec = TravelBookPageSpec.fromJsonString(
          beforePage.specJson,
        );
        final beforeLayout = beforeSpec.blocks
            .whereType<PhotoLayoutBlock>()
            .single;
        expect(beforeLayout.planId, locked.planId);
        expect(beforeLayout.userLocked, isTrue);

        final overriddenBlocks = <TravelBookBlockSpec>[
          for (final block in beforeSpec.blocks)
            if (block is PhotoBlock && block.photoId == 'photo-1')
              PhotoBlock(
                slot: block.slot,
                photoId: block.photoId,
                // Simulate a stale legacy page override. Regeneration must
                // keep only the author choice/slot and hydrate current media
                // facts from composition preflight.
                localPath: '/stale/deleted-original.jpg',
                thumbnailPath: '/stale/deleted-thumb.jpg',
                width: 1,
                height: 1,
                aspectRatio: 1,
                source: 'user',
                dominantColorHex: '#000000',
              )
            else
              block,
        ];
        await service.savePageSpec(
          pageId: beforePage.id,
          memoryId: 'memory-1',
          spec: TravelBookPageSpec(
            pageKind: beforeSpec.pageKind,
            templateId: beforeSpec.templateId,
            layoutVariant: beforeSpec.layoutVariant,
            blocks: overriddenBlocks,
          ),
        );
        await service.saveAndGenerate(project.id);

        final afterPage = duoPage(await dao.getPagesByProject(project.id));
        final afterSpec = TravelBookPageSpec.fromJsonString(afterPage.specJson);
        final afterLayout = afterSpec.blocks
            .whereType<PhotoLayoutBlock>()
            .single;
        expect(afterLayout.planId, locked.planId);
        expect(afterLayout.userLocked, isTrue);
        expect(
          afterLayout.stageAspectRatio,
          closeTo(beforeLayout.stageAspectRatio, 1e-10),
        );
        expect(afterLayout.rects, beforeLayout.rects);
        final hydratedPhoto = afterSpec.blocks
            .whereType<PhotoBlock>()
            .firstWhere((photo) => photo.photoId == 'photo-1');
        expect(hydratedPhoto.localPath, '/photos/photo-1.jpg');
        expect(hydratedPhoto.width, 1600);
        expect(hydratedPhoto.height, 1000);
        expect(hydratedPhoto.aspectRatio, closeTo(1.6, 1e-10));
        expect(hydratedPhoto.source, 'user');
      },
    );

    test(
      'new adaptive continuation pages stay with their memory instead of moving to the end',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );
        final state = await service.getEditorState(project.id);
        final longNote = List.generate(
          180,
          (index) =>
              'Measured continuation sentence $index must stay beside its memory chapter.',
        ).join(' ');
        await service.saveEditorStateDraft(
          project.id,
          state.copyWith(
            steps: <TravelBookEditorStepState>[
              for (final step in state.steps)
                step.memoryId == 'memory-1'
                    ? step.copyWith(note: longNote)
                    : step,
            ],
          ),
        );

        await service.saveAndGenerate(project.id);
        final pages = await dao.getPagesByProject(project.id);
        final firstMemoryIndices = <int>[
          for (var index = 0; index < pages.length; index++)
            if (pages[index].memoryId == 'memory-1') index,
        ];
        final secondMemoryIndices = <int>[
          for (var index = 0; index < pages.length; index++)
            if (pages[index].memoryId == 'memory-2') index,
        ];
        expect(firstMemoryIndices.length, greaterThan(1));
        expect(secondMemoryIndices, isNotEmpty);
        expect(
          firstMemoryIndices.reduce((a, b) => a > b ? a : b),
          lessThan(secondMemoryIndices.reduce((a, b) => a < b ? a : b)),
        );
        for (var index = 1; index < firstMemoryIndices.length; index++) {
          expect(
            firstMemoryIndices[index],
            firstMemoryIndices[index - 1] + 1,
            reason: 'auto pages for one memory must remain contiguous',
          );
        }
      },
    );

    test(
      'manual page keeps its anchor while adaptive auto pages reflow',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );
        var pages = await dao.getPagesByProject(project.id);
        final memory2Index = pages.indexWhere(
          (page) => page.memoryId == 'memory-2',
        );
        expect(memory2Index, greaterThan(0));
        const manualSpec = TravelBookPageSpec(
          pageKind: TravelBookPageKind.quote,
          templateId: TravelBookTemplateId.quoteSimple,
          blocks: <TravelBookBlockSpec>[
            TextBlock(field: 'title', generatedValue: 'Manual interlude'),
            TextBlock(
              field: 'quote',
              generatedValue: 'Keep my exact boundary.',
            ),
          ],
        );
        final manual = await service.addManualPage(
          projectId: project.id,
          spec: manualSpec,
          insertIndex: memory2Index,
        );

        final state = await service.getEditorState(project.id);
        final longNote = List.generate(
          160,
          (index) => 'Reflow sentence $index expands the first memory.',
        ).join(' ');
        await service.saveEditorStateDraft(
          project.id,
          state.copyWith(
            steps: <TravelBookEditorStepState>[
              for (final step in state.steps)
                step.memoryId == 'memory-1'
                    ? step.copyWith(note: longNote)
                    : step,
            ],
          ),
        );
        await service.saveAndGenerate(project.id);

        pages = await dao.getPagesByProject(project.id);
        final manualIndex = pages.indexWhere((page) => page.id == manual.id);
        final firstMemory2Index = pages.indexWhere(
          (page) => page.memoryId == 'memory-2',
        );
        final lastMemory1Index = pages.lastIndexWhere(
          (page) => page.memoryId == 'memory-1',
        );
        expect(manualIndex, greaterThan(lastMemory1Index));
        expect(manualIndex, lessThan(firstMemory2Index));
        expect(pages[manualIndex].isManual, isTrue);
      },
    );

    test(
      'saveAndGenerate result and freshness hash describe the exact published merged book',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );
        final before = await dao.getPagesByProject(project.id);
        final memory2Index = before.indexWhere(
          (page) => page.memoryId == 'memory-2',
        );
        expect(memory2Index, greaterThan(0));
        await service.addManualPage(
          projectId: project.id,
          insertIndex: memory2Index,
          spec: const TravelBookPageSpec(
            pageKind: TravelBookPageKind.quote,
            templateId: TravelBookTemplateId.quoteSimple,
            blocks: <TravelBookBlockSpec>[
              TextBlock(field: 'title', generatedValue: 'Published interlude'),
              TextBlock(
                field: 'quote',
                generatedValue: 'Hash this exact page.',
              ),
            ],
          ),
        );

        final result = await service.saveAndGenerate(project.id);
        final persisted = await dao.getPagesByProject(project.id);
        final refreshed = await dao.getProject(project.id);
        final persistedSpecs = <TravelBookPageSpec>[
          for (final page in persisted)
            TravelBookPageSpec.fromJsonString(page.specJson),
        ];
        final persistedHash = sha1
            .convert(
              persistedSpecs
                  .map((spec) => spec.toJsonString())
                  .join('\n')
                  .codeUnits,
            )
            .toString();

        expect(result.pages.length, persisted.length);
        expect(
          result.pages.map((page) => page.spec.toJsonString()).toList(),
          persistedSpecs.map((spec) => spec.toJsonString()).toList(),
        );
        expect(
          result.pages.map((page) => page.memoryId).toList(),
          persisted.map((page) => page.memoryId).toList(),
        );
        expect(
          result.pages.map((page) => page.isManual).toList(),
          persisted.map((page) => page.isManual).toList(),
        );
        expect(result.pages.any((page) => page.isManual), isTrue);
        expect(refreshed?.lastGeneratedSpecJsonHash, persistedHash);
      },
    );

    test(
      'adaptive regeneration fails closed when a persisted text override no longer fits',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );
        final pages = await dao.getPagesByProject(project.id);
        final memoryPage = pages.firstWhere((page) {
          if (page.memoryId != 'memory-1') return false;
          final spec = TravelBookPageSpec.fromJsonString(page.specJson);
          return spec.blocks.whereType<TextBlock>().any(
            (block) => block.field == 'title',
          );
        });
        final before = TravelBookPageSpec.fromJsonString(memoryPage.specJson);
        final hugeTitle = List.filled(
          100,
          'A persisted title that cannot physically fit the printed surface',
        ).join(' ');
        final overridden = TravelBookPageSpec(
          pageKind: before.pageKind,
          templateId: before.templateId,
          layoutVariant: before.layoutVariant,
          blocks: <TravelBookBlockSpec>[
            for (final block in before.blocks)
              if (block is TextBlock && block.field == 'title')
                TextBlock(
                  field: block.field,
                  generatedValue: block.generatedValue,
                  userOverride: hugeTitle,
                  source: 'user',
                )
              else
                block,
          ],
        );
        await service.savePageSpec(
          pageId: memoryPage.id,
          memoryId: memoryPage.memoryId,
          spec: overridden,
        );

        await expectLater(
          service.saveAndGenerate(project.id),
          throwsA(isA<StateError>()),
        );

        // Generation fails before publishing a corrupted replacement. The
        // author's draft remains available for correction instead of being
        // silently ellipsized or discarded.
        final persisted = await dao.getPage(memoryPage.id);
        expect(persisted, isNotNull);
        final persistedSpec = TravelBookPageSpec.fromJsonString(
          persisted!.specJson,
        );
        expect(
          persistedSpec.blocks
              .whereType<TextBlock>()
              .firstWhere((block) => block.field == 'title')
              .userOverride,
          hugeTitle,
        );
      },
    );

    test(
      'adaptive regeneration never carries a foreign-memory photo override forward',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );
        final pages = await dao.getPagesByProject(project.id);
        final target = pages.firstWhere((page) {
          if (page.memoryId != 'memory-1') return false;
          final spec = TravelBookPageSpec.fromJsonString(page.specJson);
          return spec.blocks.any(
            (block) =>
                block is PhotoBlock ||
                (block is PhotoGridBlock && block.photos.isNotEmpty),
          );
        });
        final before = TravelBookPageSpec.fromJsonString(target.specJson);
        final photos = <PhotoBlock>[];
        for (final block in before.blocks) {
          if (block is PhotoBlock) {
            photos.add(block);
          } else if (block is PhotoGridBlock) {
            photos.addAll(block.photos);
          }
        }
        expect(photos, isNotEmpty);
        final replacedSlot = photos.first.slot;
        final foreign = PhotoBlock(
          slot: replacedSlot,
          photoId: 'photo-2',
          localPath: '/photos/photo-2.jpg',
          width: 1000,
          height: 1600,
          aspectRatio: 1000 / 1600,
          source: 'user',
        );
        final blocks = <TravelBookBlockSpec>[];
        for (final block in before.blocks) {
          if (block is PhotoBlock) {
            blocks.add(block.slot == replacedSlot ? foreign : block);
          } else if (block is PhotoGridBlock) {
            blocks.add(
              PhotoGridBlock(
                photos: <PhotoBlock>[
                  for (final photo in block.photos)
                    photo.slot == replacedSlot ? foreign : photo,
                ],
              ),
            );
          } else {
            blocks.add(block);
          }
        }
        await service.savePageSpec(
          pageId: target.id,
          memoryId: target.memoryId,
          spec: TravelBookPageSpec(
            pageKind: before.pageKind,
            templateId: before.templateId,
            layoutVariant: before.layoutVariant,
            blocks: blocks,
          ),
        );

        await service.saveAndGenerate(project.id);
        final regenerated = await dao.getPagesByProject(project.id);
        final memoryOnePhotoIds = <String>{};
        for (final page in regenerated.where(
          (candidate) => candidate.memoryId == 'memory-1',
        )) {
          final spec = TravelBookPageSpec.fromJsonString(page.specJson);
          for (final block in spec.blocks) {
            if (block is PhotoBlock) {
              memoryOnePhotoIds.add(block.photoId);
            } else if (block is PhotoGridBlock) {
              memoryOnePhotoIds.addAll(
                block.photos.map((photo) => photo.photoId),
              );
            }
          }
        }
        expect(memoryOnePhotoIds, isNot(contains('photo-2')));
      },
    );

    test(
      'non-Trip source persists standalone provenance without a hidden Trip',
      () async {
        final tripCountBefore = (await db.select(db.trips).get()).length;

        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope.fromSpec(
            sourceSpec: const TravelBookSourceSpec.selectedMemories(
              memoryIds: {'memory-2', 'memory-1'},
              title: 'Istanbul highlights',
            ),
          ),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
          ),
        );

        final tripCountAfter = (await db.select(db.trips).get()).length;
        final persisted = TravelBookSourceSpec.fromJsonString(
          project.sourceSnapshotJson!,
        );
        final selections = await dao.getMemorySelections(project.id);

        expect(tripCountAfter, tripCountBefore);
        expect(project.sourceTripId, isNull);
        expect(project.sourceState, 'snapshot');
        expect(persisted.kind, TravelBookSourceKind.selectedMemories);
        expect(persisted.memoryIds, {'memory-1', 'memory-2'});
        expect(selections.map((selection) => selection.memoryId).toSet(), {
          'memory-1',
          'memory-2',
        });
      },
    );

    test(
      'selection replacement rolls back fully when the new revision fails',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
          ),
        );
        final before = await dao.getMemorySelections(project.id);

        await expectLater(
          dao.replaceMemorySelections(project.id, [
            TravelBookMemorySelectionsCompanion.insert(
              projectId: project.id,
              memoryId: 'missing-memory',
              sortOrder: 0,
            ),
          ]),
          throwsA(isA<Object>()),
        );

        expect(await dao.getMemorySelections(project.id), before);
      },
    );

    test(
      'page replacement keeps the prior document when insertion fails after delete',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
          ),
        );
        final before = await dao.getPagesByProject(project.id);
        final beforeDocument = [
          for (final page in before) (page.id, page.pageNumber, page.specJson),
        ];
        await db.customStatement('''
          CREATE TRIGGER fail_generated_page_insert
          BEFORE INSERT ON travel_book_pages
          BEGIN
            SELECT RAISE(ABORT, 'injected page replacement failure');
          END
        ''');
        addTearDown(
          () => db.customStatement(
            'DROP TRIGGER IF EXISTS fail_generated_page_insert',
          ),
        );

        await expectLater(
          service.regenerateProject(project.id),
          throwsA(isA<Object>()),
        );

        final after = await dao.getPagesByProject(project.id);
        expect([
          for (final page in after) (page.id, page.pageNumber, page.specJson),
        ], beforeDocument);
      },
    );

    test(
      'generation publication rolls pages, revision and ownership back together',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            localeTag: 'en',
          ),
        );
        final beforePages = await dao.getPagesByProject(project.id);
        final before = await dao.getProject(project.id);
        await db.customStatement('DELETE FROM patch5_media_references');
        await db.customStatement('DELETE FROM patch5_media_assets');
        await db.customStatement('''
          CREATE TRIGGER fail_media_catalogue_publish
          BEFORE INSERT ON patch5_media_assets
          BEGIN SELECT RAISE(ABORT, 'injected media publication failure'); END
        ''');
        addTearDown(
          () => db.customStatement(
            'DROP TRIGGER IF EXISTS fail_media_catalogue_publish',
          ),
        );

        await expectLater(
          service.saveAndGenerate(project.id),
          throwsA(isA<Object>()),
        );

        final afterPages = await dao.getPagesByProject(project.id);
        final after = await dao.getProject(project.id);
        expect(
          afterPages.map((page) => (page.id, page.pageNumber, page.specJson)),
          beforePages.map((page) => (page.id, page.pageNumber, page.specJson)),
        );
        expect(after?.generatedRevision, before?.generatedRevision);
        expect(after?.previewState, TravelBookPreviewState.stale.name);
        expect(after?.status, TravelBookStatus.failed.name);
      },
    );

    test(
      'stale editor publication is rejected after a newer revision commits',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            localeTag: 'en',
          ),
        );
        final state = await service.getEditorState(project.id);
        final entered = Completer<void>();
        final release = Completer<void>();
        final staleService = TravelBookProjectService(
          dao: dao,
          sourceService: TravelBookSourceService(
            db,
            tripDao,
            geoRepositoryLoader: () async => geo.repository,
          ),
          photoMetricsService: TravelBookPhotoMetricsService(
            dao,
            verifySourceFreshness: false,
          ),
          compositionService: const TravelBookCompositionService(
            mediaPreflight: TravelBookMediaPreflightService(
              verifyFileSystem: false,
            ),
          ),
          stepEnrichmentService: const _FakeTravelBookStepEnrichmentService(),
          mediaReferences: TravelBookMediaReferenceService(
            database: db,
            references: MediaReferenceStore(db),
          ),
          publishObserver: (_) async {
            if (!entered.isCompleted) entered.complete();
            await release.future;
          },
        );
        addTearDown(staleService.dispose);

        final stale = staleService.saveEditorStateDraft(project.id, state);
        await entered.future;
        await service.saveEditorStateDraft(project.id, state);
        final winnerBeforeStaleCompletion = await dao.getProject(project.id);
        final pagesBeforeStaleCompletion = await dao.getPagesByProject(
          project.id,
        );
        final selectionsBeforeStaleCompletion = await dao.getMemorySelections(
          project.id,
        );

        release.complete();
        await expectLater(stale, throwsA(isA<StateError>()));

        final published = await dao.getProject(project.id);
        expect(published?.draftRevision, project.draftRevision + 1);
        expect(published?.generatedRevision, project.generatedRevision);
        expect(published?.status, winnerBeforeStaleCompletion?.status);
        expect(
          published?.previewState,
          winnerBeforeStaleCompletion?.previewState,
        );
        expect(
          await dao.getPagesByProject(project.id),
          pagesBeforeStaleCompletion,
        );
        expect(
          await dao.getMemorySelections(project.id),
          selectionsBeforeStaleCompletion,
        );
      },
    );

    test('savePageSpec marks project draft and export stale', () async {
      final project = await service.createPolarstepsProject(
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.modernMagazine,
          formatId: TravelBookFormatId.polarstepsLandscape297x210,
          themeColorId: TravelBookThemeColorId.oceanBlue,
          localeTag: 'en',
        ),
      );
      final page = (await dao.getPagesByProject(project.id)).first;
      final spec = TravelBookPageSpec.fromJsonString(page.specJson);

      await service.savePageSpec(
        pageId: page.id,
        memoryId: page.memoryId,
        spec: TravelBookPageSpec(
          pageKind: spec.pageKind,
          templateId: spec.templateId,
          layoutVariant: spec.layoutVariant,
          blocks: [
            ...spec.blocks,
            const TextBlock(field: 'auditNote', generatedValue: 'Edited'),
          ],
        ),
      );

      final updated = await dao.getProject(project.id);
      expect(updated, isNotNull);
      expect(updated!.previewState, TravelBookPreviewState.stale.name);
      expect(updated.draftRevision, project.draftRevision + 1);
      expect(updated.generatedRevision, project.generatedRevision);
      expect(updated.exportedRevision, project.exportedRevision);
    });

    test('regenerateProject preserves text overrides and manual pages', () async {
      final project = await service.createPolarstepsProject(
        sourceScope: BookSourceScope(tripId: 'trip-1'),
        prefs: const TravelBookGenerationPrefs(
          themeId: TravelBookThemeId.minimal,
          localeTag: 'en',
        ),
      );

      final initialPages = await dao.getPagesByProject(project.id);
      final memoryPage = initialPages.firstWhere(
        (page) => page.pageKind == TravelBookPageKind.memory.name,
      );
      final memorySpec = TravelBookPageSpec.fromJsonString(memoryPage.specJson);
      final overriddenBlocks = [
        for (final block in memorySpec.blocks)
          if (block is TextBlock && block.field == 'title')
            block.withUserOverride('Custom Memory Title')
          else
            block,
      ];

      await dao.updatePage(
        memoryPage.id,
        TravelBookPagesCompanion(
          specJson: Value(
            TravelBookPageSpec(
              pageKind: memorySpec.pageKind,
              templateId: memorySpec.templateId,
              blocks: overriddenBlocks,
            ).toJsonString(),
          ),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );

      final manualSpec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.quote,
        templateId: TravelBookTemplateId.quoteSimple,
        blocks: const [
          TextBlock(field: 'title', generatedValue: 'Manual Quote'),
          TextBlock(field: 'quote', generatedValue: 'Keep this page.'),
        ],
      );
      final now = DateTime.now().millisecondsSinceEpoch;
      await dao.insertPages([
        TravelBookPagesCompanion.insert(
          id: 'manual-page-1',
          projectId: project.id,
          pageNumber: 2,
          pageKind: manualSpec.pageKind.name,
          templateId: manualSpec.templateId.name,
          isManual: const Value(true),
          specJson: manualSpec.toJsonString(),
          createdAt: now,
          updatedAt: now,
        ),
      ]);

      await db.customStatement(
        "UPDATE memory_entries SET title = 'Updated Generated Title' WHERE id = 'memory-1'",
      );

      await service.regenerateProject(project.id);

      final regeneratedPages = await dao.getPagesByProject(project.id);
      expect(
        regeneratedPages.any(
          (page) => page.id == 'manual-page-1' && page.isManual,
        ),
        isTrue,
      );

      final regeneratedMemoryPage = regeneratedPages.firstWhere(
        (page) => page.memoryId == 'memory-1' && !page.isManual,
      );
      final regeneratedSpec = TravelBookPageSpec.fromJsonString(
        regeneratedMemoryPage.specJson,
      );
      final titleBlock = regeneratedSpec.blocks
          .whereType<TextBlock>()
          .firstWhere((block) => block.field == 'title');

      expect(titleBlock.generatedValue, 'Updated Generated Title');
      expect(titleBlock.userOverride, 'Custom Memory Title');
      expect(titleBlock.source, 'user');
    });

    test(
      'schedulePageSpecSave persists the latest version after debounce',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
          ),
        );
        final pages = await dao.getPagesByProject(project.id);
        final targetPage = pages.firstWhere(
          (page) => page.pageKind == TravelBookPageKind.summary.name,
        );

        final firstSpec = TravelBookPageSpec.fromJsonString(
          targetPage.specJson,
        );
        service.schedulePageSpecSave(
          pageId: targetPage.id,
          spec: TravelBookPageSpec(
            pageKind: firstSpec.pageKind,
            templateId: firstSpec.templateId,
            blocks: const [
              TextBlock(field: 'title', generatedValue: 'First Save'),
            ],
          ),
        );
        service.schedulePageSpecSave(
          pageId: targetPage.id,
          spec: TravelBookPageSpec(
            pageKind: firstSpec.pageKind,
            templateId: firstSpec.templateId,
            blocks: const [
              TextBlock(field: 'title', generatedValue: 'Second Save'),
            ],
          ),
        );

        await Future<void>.delayed(const Duration(milliseconds: 80));

        final updatedPage = (await dao.getPagesByProject(
          project.id,
        )).firstWhere((page) => page.id == targetPage.id);
        final updatedSpec = TravelBookPageSpec.fromJsonString(
          updatedPage.specJson,
        );
        final title = updatedSpec.blocks
            .whereType<TextBlock>()
            .single
            .generatedValue;
        expect(title, 'Second Save');
      },
    );

    test(
      'restore quiesce flushes and then invalidates stale autosaves',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
          ),
        );
        service.scheduleProjectSave(
          project.id,
          const TravelBookProjectsCompanion(title: Value('Committed draft')),
        );

        await service.quiesceForDataPlaneRestore();
        expect((await dao.getProject(project.id))?.title, 'Committed draft');

        service.scheduleProjectSave(
          project.id,
          const TravelBookProjectsCompanion(title: Value('Stale draft')),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect((await dao.getProject(project.id))?.title, 'Committed draft');
      },
    );

    test('cleanupAbandonedDrafts deletes only stale draft projects', () async {
      final old = DateTime.now()
          .subtract(const Duration(days: 2))
          .millisecondsSinceEpoch;
      final fresh = DateTime.now().millisecondsSinceEpoch;
      await dao.insertProject(
        TravelBookProjectsCompanion.insert(
          id: 'stale-draft',
          sourceTripId: const Value('trip-1'),
          title: 'Stale',
          themeId: TravelBookThemeId.minimal.name,
          localeTag: 'en',
          status: Value(TravelBookStatus.draft.name),
          createdAt: old,
          updatedAt: old,
        ),
      );
      await dao.insertProject(
        TravelBookProjectsCompanion.insert(
          id: 'ready-project',
          sourceTripId: const Value('trip-1'),
          title: 'Ready',
          themeId: TravelBookThemeId.minimal.name,
          localeTag: 'en',
          status: Value(TravelBookStatus.ready.name),
          createdAt: old,
          updatedAt: old,
        ),
      );
      await dao.insertProject(
        TravelBookProjectsCompanion.insert(
          id: 'fresh-draft',
          sourceTripId: const Value('trip-1'),
          title: 'Fresh',
          themeId: TravelBookThemeId.minimal.name,
          localeTag: 'en',
          status: Value(TravelBookStatus.draft.name),
          createdAt: fresh,
          updatedAt: fresh,
        ),
      );

      final deleted = await service.cleanupAbandonedDrafts();
      expect(deleted, 1);
      expect(await dao.getProject('stale-draft'), isNull);
      expect(await dao.getProject('ready-project'), isNotNull);
      expect(await dao.getProject('fresh-draft'), isNotNull);
    });

    test(
      'addManualPage inserts before the closing structural page and deletePage reorders',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
          ),
        );

        final manualSpec = TravelBookPageSpec(
          pageKind: TravelBookPageKind.quote,
          templateId: TravelBookTemplateId.quoteSimple,
          blocks: const [
            TextBlock(field: 'title', generatedValue: 'Remembered'),
            TextBlock(
              field: 'quote',
              generatedValue: 'Keep the night train ticket.',
            ),
          ],
        );
        final beforeInsert = await dao.getProject(project.id);

        final inserted = await service.addManualPage(
          projectId: project.id,
          spec: manualSpec,
        );

        final withManual = await dao.getPagesByProject(project.id);
        final afterInsert = await dao.getProject(project.id);
        expect(inserted.isManual, isTrue);
        expect(afterInsert?.previewState, TravelBookPreviewState.stale.name);
        expect(
          afterInsert?.draftRevision,
          greaterThan(beforeInsert!.draftRevision),
        );
        expect(withManual[withManual.length - 2].id, inserted.id);
        expect(withManual.last.pageKind, TravelBookPageKind.back.name);

        await service.deletePage(inserted.id);

        final afterDelete = await dao.getPagesByProject(project.id);
        final afterDeleteProject = await dao.getProject(project.id);
        expect(afterDelete.any((page) => page.id == inserted.id), isFalse);
        final pageTrashCount = await db
            .customSelect(
              "SELECT COUNT(*) AS count FROM patch5_trash_entries "
              "WHERE entity_kind = 'travel_book_page'",
            )
            .getSingle();
        expect(pageTrashCount.read<int>('count'), 0);
        expect(
          afterDeleteProject?.draftRevision,
          greaterThan(afterInsert!.draftRevision),
        );
        expect(
          afterDeleteProject?.previewState,
          TravelBookPreviewState.stale.name,
        );
        expect(
          afterDelete.map((page) => page.pageNumber).toList(),
          List<int>.generate(afterDelete.length, (index) => index),
        );
      },
    );

    test(
      'generated pages cannot be reordered outside canonical memory intent',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.minimal,
            localeTag: 'en',
          ),
        );

        final initial = await dao.getPagesByProject(project.id);
        final beforeReorder = await dao.getProject(project.id);
        final reorderedIds = [
          initial.first.id,
          ...initial
              .skip(1)
              .take(initial.length - 2)
              .toList()
              .reversed
              .map((page) => page.id),
          initial.last.id,
        ];

        await expectLater(
          service.reorderProjectPages(project.id, reorderedIds),
          throwsA(isA<StateError>()),
        );

        final reordered = await dao.getPagesByProject(project.id);
        final afterReorder = await dao.getProject(project.id);
        expect(
          reordered.map((page) => page.id).toList(),
          initial.map((page) => page.id).toList(),
        );
        expect(afterReorder?.previewState, beforeReorder?.previewState);
        expect(afterReorder?.draftRevision, beforeReorder?.draftRevision);
        expect(
          reordered.map((page) => page.pageNumber).toList(),
          List<int>.generate(reordered.length, (index) => index),
        );
      },
    );

    test(
      'createPolarstepsProject persists editor state and saveAndGenerate keeps preview canonical',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            coverBackgroundColorHex: '#E9EEF5',
            showStepText: true,
            localeTag: 'en',
          ),
        );

        expect(
          project.formatId,
          TravelBookFormatId.polarstepsLandscape297x210.name,
        );
        expect(project.previewState, TravelBookPreviewState.ready.name);
        expect(project.draftRevision, 1);
        expect(project.generatedRevision, 1);
        expect(project.editorStateJson, isNotNull);

        final initialState = await service.getEditorState(project.id);
        expect(initialState.steps, hasLength(2));
        expect(initialState.cover.backgroundColorHex, '#E9EEF5');
        expect(
          initialState.steps.fold<int>(
            0,
            (total, step) => total + step.includedPhotoIds.length,
          ),
          5,
        );

        await service.updateCoverConfig(
          project.id,
          initialState.cover.copyWith(title: 'Custom Polarsteps Title'),
        );

        final staleProject = await dao.getProject(project.id);
        expect(staleProject, isNotNull);
        expect(staleProject!.previewState, TravelBookPreviewState.stale.name);
        expect(staleProject.draftRevision, 2);
        expect(staleProject.generatedRevision, 1);

        final result = await service.saveAndGenerate(project.id);
        expect(result.pages, isNotEmpty);

        final regeneratedProject = await dao.getProject(project.id);
        expect(regeneratedProject, isNotNull);
        expect(
          regeneratedProject!.previewState,
          TravelBookPreviewState.ready.name,
        );
        expect(
          regeneratedProject.draftRevision,
          regeneratedProject.generatedRevision,
        );
        expect(regeneratedProject.lastGeneratedSpecJsonHash, isNotEmpty);

        final pages = await dao.getPagesByProject(project.id);
        expect(pages.first.pageKind, TravelBookPageKind.cover.name);
        expect(pages.last.pageKind, TravelBookPageKind.back.name);
        expect(
          pages.last.templateId,
          TravelBookTemplateId.closingReflection.name,
        );
        expect(
          pages.any(
            (page) =>
                TravelBookPageSpec.fromJsonString(page.specJson).templateId ==
                TravelBookTemplateId.introWelcome,
          ),
          isFalse,
        );
        final coverSpec = TravelBookPageSpec.fromJsonString(
          pages.first.specJson,
        );
        final title = coverSpec.blocks
            .whereType<TextBlock>()
            .firstWhere((block) => block.field == 'title')
            .generatedValue;
        final background = coverSpec.blocks
            .whereType<BackgroundBlock>()
            .single
            .colorHex;
        expect(title, 'Custom Polarsteps Title');
        expect(background, '#E9EEF5');
        expect(
          coverSpec.blocks.whereType<TextBlock>().where(
            (block) => block.field == 'coverTitlePosition',
          ),
          isEmpty,
        );

        final summarySpec = TravelBookPageSpec.fromJsonString(
          pages[1].specJson,
        );
        expect(summarySpec.templateId, TravelBookTemplateId.summaryEditorial);
        final summary = summarySpec.blocks
            .whereType<SummaryEditorialBlock>()
            .single;
        expect(summary.hero.headlineLine1, '2 Days');
        expect(summary.hero.headlineLine2Accent, '1 Country');
        expect(summary.countries.items.single.name, 'Turkey');
        expect(summary.countries.items.single.countryId, 'TR');
        final metricByKey = {
          for (final metric in summary.metrics) metric.key: metric,
        };
        expect(metricByKey['days']?.value, '2');
        expect(metricByKey['countries']?.value, '1');
        expect(metricByKey['memories']?.value, '2');
        expect(metricByKey['photos']?.value, '5');
        expect(metricByKey['places']?.value, '1');
        expect(metricByKey['distance']?.secondaryValue, 'KM');
        expect(summary.routePreview, isNull);
        expect(
          pages.any(
            (page) =>
                TravelBookPageSpec.fromJsonString(page.specJson).templateId ==
                TravelBookTemplateId.summaryWorldMap,
          ),
          isFalse,
        );
      },
    );

    test(
      'closing page settings update generated pages only after saveAndGenerate',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );
        final state = await service.getEditorState(project.id);

        await service.updateBookSettings(
          project.id,
          state.settings.copyWith(
            closingPageTitle: 'A Softer Ending',
            closingReflectionText: 'This is the closing note.',
          ),
        );

        final stalePages = await dao.getPagesByProject(project.id);
        final staleClosingSpec = TravelBookPageSpec.fromJsonString(
          stalePages.last.specJson,
        );
        final staleTextByField = {
          for (final block in staleClosingSpec.blocks.whereType<TextBlock>())
            block.field: block.displayValue,
        };
        expect(staleTextByField['closingTitle'], isNot('A Softer Ending'));
        expect(
          staleTextByField['closingReflection'],
          isNot('This is the closing note.'),
        );
        expect(
          (await dao.getProject(project.id))?.previewState,
          TravelBookPreviewState.stale.name,
        );

        await service.saveAndGenerate(project.id);

        final pages = await dao.getPagesByProject(project.id);
        final closingSpec = TravelBookPageSpec.fromJsonString(
          pages.last.specJson,
        );
        final textByField = {
          for (final block in closingSpec.blocks.whereType<TextBlock>())
            block.field: block.displayValue,
        };

        expect(textByField['closingTitle'], 'A Softer Ending');
        expect(textByField['closingReflection'], 'This is the closing note.');
      },
    );

    test(
      'blank closing settings normalize into editor state when preview updates',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'tr',
          ),
        );
        final state = await service.getEditorState(project.id);

        await service.updateBookSettings(
          project.id,
          state.settings.copyWith(
            closingPageTitle: '   ',
            closingReflectionText: ' \n  ',
          ),
        );

        await service.saveAndGenerate(project.id);

        final copy = TravelBookEditorialCopy.forLocale('tr');
        final normalizedState = await service.getEditorState(project.id);
        expect(
          normalizedState.settings.closingPageTitle,
          copy.defaultClosingPageTitle,
        );
        expect(
          normalizedState.settings.closingReflectionText,
          copy.defaultClosingReflectionText,
        );

        final pages = await dao.getPagesByProject(project.id);
        final closingSpec = TravelBookPageSpec.fromJsonString(
          pages.last.specJson,
        );
        final textByField = {
          for (final block in closingSpec.blocks.whereType<TextBlock>())
            block.field: block.displayValue,
        };
        expect(textByField['closingTitle'], copy.defaultClosingPageTitle);
        expect(
          textByField['closingReflection'],
          copy.defaultClosingReflectionText,
        );
      },
    );

    test(
      'excluded photos stay removed during preview sync while new source photos are included',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );

        await service.togglePhotoIncluded(
          project.id,
          memoryId: 'memory-1',
          photoId: 'photo-1',
          included: false,
        );
        await service.saveAndGenerate(project.id);

        var state = await service.getEditorState(project.id);
        var step = state.steps.firstWhere((s) => s.memoryId == 'memory-1');
        expect(step.excludedPhotoIds, contains('photo-1'));
        expect(step.includedPhotoIds, isNot(contains('photo-1')));

        await db
            .into(db.photos)
            .insert(
              PhotosCompanion.insert(
                id: 'photo-6',
                memoryEntryId: 'memory-1',
                localPath: '/photos/photo-6.jpg',
                createdAt: DateTime(2024, 10, 12, 11).millisecondsSinceEpoch,
              ),
            );
        await db
            .into(db.travelBookPhotoMetrics)
            .insert(
              TravelBookPhotoMetricsCompanion.insert(
                photoId: 'photo-6',
                width: 1600,
                height: 1000,
                orientation: PhotoOrientation.landscape.name,
                updatedAt: DateTime(2024, 10, 12, 11).millisecondsSinceEpoch,
              ),
            );

        await service.saveAndGenerate(project.id);

        state = await service.getEditorState(project.id);
        step = state.steps.firstWhere((s) => s.memoryId == 'memory-1');
        expect(step.allPhotoIds, contains('photo-6'));
        expect(step.excludedPhotoIds, contains('photo-1'));
        expect(step.includedPhotoIds, isNot(contains('photo-1')));
        expect(step.includedPhotoIds, contains('photo-6'));
      },
    );

    test(
      'deleting a memory referenced by a travel book cleans book references',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );

        expect(
          (await dao.getMemorySelections(project.id)).map((s) => s.memoryId),
          contains('memory-1'),
        );

        await db.memoryDao.deleteMemory('memory-1');

        expect(await _memoryExists(db, 'memory-1'), isFalse);
        expect(
          (await dao.getMemorySelections(project.id)).map((s) => s.memoryId),
          isNot(contains('memory-1')),
        );
        expect(
          (await dao.getPagesByProject(project.id)).map((p) => p.memoryId),
          isNot(contains('memory-1')),
        );

        final updatedProject = await dao.getProject(project.id);
        expect(updatedProject?.previewState, TravelBookPreviewState.stale.name);
      },
    );

    test(
      'deleting a user POI detaches memories without deleting user content',
      () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        const performanceChannel = MethodChannel('memory_map/performance');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(
          performanceChannel,
          (call) async => call.method == 'operationRecoveryMarkerSet',
        );
        addTearDown(
          () => messenger.setMockMethodCallHandler(performanceChannel, null),
        );

        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );

        final deleteService = PoiReversibilityService(
          database: db,
          operations: Patch5OperationStore(db),
          statusPropagation: StatusPropagationService(database: db),
        );
        final deleted = await deleteService.moveUserPoiToTrash('poi-1');

        expect(deleted, isA<OperationSuccess<TrashedUserPoi>>());
        expect(await _memoryExists(db, 'memory-1'), isTrue);
        final memory = await (db.select(
          db.memoryEntries,
        )..where((row) => row.id.equals('memory-1'))).getSingle();
        expect(memory.poiId, isNull);
        expect(
          await (db.select(
            db.photos,
          )..where((photo) => photo.memoryEntryId.equals('memory-1'))).get(),
          isNotEmpty,
        );
        expect(
          (await dao.getMemorySelections(project.id)).map((s) => s.memoryId),
          contains('memory-1'),
        );
        expect(
          (await dao.getPagesByProject(project.id)).map((p) => p.memoryId),
          contains('memory-1'),
        );
        final retainedGeo = await db
            .customSelect(
              '''SELECT user_poi_id,snapshot_name,snapshot_lat,snapshot_lon
                 FROM memory_geo_links WHERE memory_id=?''',
              variables: [Variable.withString('memory-1')],
            )
            .getSingle();
        expect(retainedGeo.readNullable<String>('user_poi_id'), isNull);
        expect(retainedGeo.read<String>('snapshot_name'), 'Hagia Sophia');
        expect(
          retainedGeo.read<double>('snapshot_lat'),
          closeTo(41.0086, 1e-6),
        );
        expect(
          retainedGeo.read<double>('snapshot_lon'),
          closeTo(28.9802, 1e-6),
        );

        final updatedProject = await dao.getProject(project.id);
        expect(updatedProject?.previewState, TravelBookPreviewState.ready.name);
      },
    );

    test(
      'deleting a trip preserves its Travel Book as standalone content',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            showStepText: true,
            localeTag: 'en',
          ),
        );

        await tripDao.deleteTrip('trip-1');

        final standalone = await dao.getProject(project.id);
        expect(standalone, isNotNull);
        expect(standalone?.sourceTripId, isNull);
        expect(standalone?.sourceState, 'source_deleted');
        final source = TravelBookSourceSpec.fromJsonString(
          standalone!.sourceSnapshotJson!,
        );
        expect(source.kind, TravelBookSourceKind.selectedMemories);
        expect(source.title, 'Istanbul Weekend');
        expect(await dao.getMemorySelections(project.id), isNotEmpty);
        expect(await dao.getPagesByProject(project.id), isNotEmpty);
        expect(await _memoryExists(db, 'memory-1'), isTrue);
        final memory = await (db.select(
          db.memoryEntries,
        )..where((m) => m.id.equals('memory-1'))).getSingle();
        expect(memory.tripId, isNull);
      },
    );

    test(
      'deleted source photos are removed from editor state and generated specs',
      () async {
        final project = await service.createPolarstepsProject(
          sourceScope: BookSourceScope(tripId: 'trip-1'),
          prefs: const TravelBookGenerationPrefs(
            themeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
            coverPhotoId: 'photo-1',
            titlePagePhotoId: 'photo-1',
            showStepText: true,
            localeTag: 'en',
          ),
        );

        await (db.delete(
          db.photos,
        )..where((photo) => photo.id.equals('photo-1'))).go();

        await service.saveAndGenerate(project.id);

        final state = await service.getEditorState(project.id);
        final step = state.steps.firstWhere((s) => s.memoryId == 'memory-1');
        expect(step.allPhotoIds, isNot(contains('photo-1')));
        expect(step.includedPhotoIds, isNot(contains('photo-1')));
        expect(state.cover.coverPhotoId, isNot('photo-1'));
        expect(state.titlePage.profilePhotoId, isNot('photo-1'));

        final specs = [
          for (final page in await dao.getPagesByProject(project.id))
            TravelBookPageSpec.fromJsonString(page.specJson),
        ];
        expect(_photoIdsInSpecs(specs), isNot(contains('photo-1')));
      },
    );
  });
}

class _FakeTravelBookStepEnrichmentService
    extends TravelBookStepEnrichmentService {
  const _FakeTravelBookStepEnrichmentService();

  @override
  Future<TravelBookEditorState> enrichState({
    required TravelBookEditorState state,
    required List<SourceMemory> memories,
    required String localeTag,
  }) async {
    return state.copyWith(
      version: 3,
      steps: [
        for (final step in state.steps)
          if (!step.included)
            step
          else
            step.copyWith(
              stepMeta:
                  step.stepMeta ??
                  const TravelBookStepMetaSnapshot(
                    weatherCode: 61,
                    weatherLabel: 'Rain',
                    temperatureC: 22,
                    altitudeM: 31,
                    enrichmentStatus: TravelBookStepEnrichmentStatus.complete,
                  ),
            ),
      ],
    );
  }
}

Future<bool> _memoryExists(AppDatabase db, String memoryId) async {
  final memory = await (db.select(
    db.memoryEntries,
  )..where((m) => m.id.equals(memoryId))).getSingleOrNull();
  return memory != null;
}

Set<String> _photoIdsInSpecs(Iterable<TravelBookPageSpec> specs) {
  return {
    for (final spec in specs)
      for (final block in spec.blocks)
        if (block is PhotoBlock)
          block.photoId
        else if (block is PhotoGridBlock)
          for (final photo in block.photos) photo.photoId,
  };
}

Future<void> _seedTripGraph(AppDatabase db) async {
  await seedUserPoi(
    db,
    id: 'poi-1',
    destinationStableId: 'istanbul',
    countryIso2: 'TR',
    name: 'Hagia Sophia',
    lat: 41.0086,
    lon: 28.9802,
    categoryKey: 'historic',
  );
  await db
      .into(db.trips)
      .insert(
        TripsCompanion.insert(
          id: 'trip-1',
          title: 'Istanbul Weekend',
          createdAt: DateTime(2024, 10, 10).millisecondsSinceEpoch,
        ),
      );
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: 'memory-1',
          poiId: const Value('poi-1'),
          tripId: const Value('trip-1'),
          title: const Value('First Morning'),
          note: const Value(
            'Started the trip with early light and quiet streets.',
          ),
          entryDateTime: DateTime(2024, 10, 12, 8).millisecondsSinceEpoch,
        ),
      );
  await db
      .into(db.memoryEntries)
      .insert(
        MemoryEntriesCompanion.insert(
          id: 'memory-2',
          poiId: const Value('poi-galata'),
          tripId: const Value('trip-1'),
          title: const Value('Evening View'),
          note: const Value('Watched the city lights appear over the water.'),
          entryDateTime: DateTime(2024, 10, 13, 19).millisecondsSinceEpoch,
        ),
      );
  await seedUserPoiMemoryGeoLink(
    db,
    memoryId: 'memory-1',
    userPoiId: 'poi-1',
    destinationStableId: 'istanbul',
    countryIso2: 'TR',
    snapshotName: 'Hagia Sophia',
    lat: 41.0086,
    lon: 28.9802,
    categoryKey: 'historic',
  );
  await seedReferenceMemoryGeoLink(
    db,
    memoryId: 'memory-2',
    referencePoiStableId: 'poi-galata',
    destinationStableId: 'istanbul',
    countryIso2: 'TR',
    snapshotName: 'Galata Tower',
    lat: 41.0256,
    lon: 28.9744,
    categoryKey: 'tower',
  );
  await db
      .into(db.photos)
      .insert(
        PhotosCompanion.insert(
          id: 'photo-1',
          memoryEntryId: 'memory-1',
          localPath: '/photos/photo-1.jpg',
          createdAt: DateTime(2024, 10, 12, 8).millisecondsSinceEpoch,
        ),
      );
  await db
      .into(db.photos)
      .insert(
        PhotosCompanion.insert(
          id: 'photo-2',
          memoryEntryId: 'memory-2',
          localPath: '/photos/photo-2.jpg',
          createdAt: DateTime(2024, 10, 13, 19).millisecondsSinceEpoch,
        ),
      );
  await db
      .into(db.photos)
      .insert(
        PhotosCompanion.insert(
          id: 'photo-3',
          memoryEntryId: 'memory-1',
          localPath: '/photos/photo-3.jpg',
          createdAt: DateTime(2024, 10, 12, 9).millisecondsSinceEpoch,
        ),
      );
  await db
      .into(db.photos)
      .insert(
        PhotosCompanion.insert(
          id: 'photo-4',
          memoryEntryId: 'memory-1',
          localPath: '/photos/photo-4.jpg',
          createdAt: DateTime(2024, 10, 12, 10).millisecondsSinceEpoch,
        ),
      );
  await db
      .into(db.photos)
      .insert(
        PhotosCompanion.insert(
          id: 'photo-5',
          memoryEntryId: 'memory-2',
          localPath: '/photos/photo-5.jpg',
          createdAt: DateTime(2024, 10, 13, 20).millisecondsSinceEpoch,
        ),
      );
  await db
      .into(db.travelBookPhotoMetrics)
      .insert(
        TravelBookPhotoMetricsCompanion.insert(
          photoId: 'photo-1',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape.name,
          updatedAt: DateTime(2024, 10, 12, 8).millisecondsSinceEpoch,
        ),
      );
  await db
      .into(db.travelBookPhotoMetrics)
      .insert(
        TravelBookPhotoMetricsCompanion.insert(
          photoId: 'photo-2',
          width: 1000,
          height: 1600,
          orientation: PhotoOrientation.portrait.name,
          updatedAt: DateTime(2024, 10, 13, 19).millisecondsSinceEpoch,
        ),
      );
  await db
      .into(db.travelBookPhotoMetrics)
      .insert(
        TravelBookPhotoMetricsCompanion.insert(
          photoId: 'photo-3',
          width: 1400,
          height: 900,
          orientation: PhotoOrientation.landscape.name,
          updatedAt: DateTime(2024, 10, 12, 9).millisecondsSinceEpoch,
        ),
      );
  await db
      .into(db.travelBookPhotoMetrics)
      .insert(
        TravelBookPhotoMetricsCompanion.insert(
          photoId: 'photo-4',
          width: 900,
          height: 1400,
          orientation: PhotoOrientation.portrait.name,
          updatedAt: DateTime(2024, 10, 12, 10).millisecondsSinceEpoch,
        ),
      );
  await db
      .into(db.travelBookPhotoMetrics)
      .insert(
        TravelBookPhotoMetricsCompanion.insert(
          photoId: 'photo-5',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape.name,
          updatedAt: DateTime(2024, 10, 13, 20).millisecondsSinceEpoch,
        ),
      );
}

class _CountingPhotoExecutor implements MediaWorkExecutor {
  final photoIds = <String>[];
  @override
  Future<T> run<T>(String key, MediaWorkRequest<T> request) async {
    photoIds.addAll((request.message as Map<String, String>).keys);
    return request.decode(await request.worker(request.message));
  }
}

class _CountingPickerComposer extends TravelBookCompositionService {
  final stepCounts = <int>[];
  _CountingPickerComposer()
    : super(
        mediaPreflight: const TravelBookMediaPreflightService(
          verifyFileSystem: false,
        ),
      );
  @override
  TravelBookCompositionResult composeProduction(
    TravelBookCompositionRequest request,
  ) {
    stepCounts.add(request.editorState.steps.length);
    return super.composeProduction(request);
  }
}
