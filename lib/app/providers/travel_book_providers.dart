import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/travel_book_dao.dart';
import '../../core/media/media_work_scheduler.dart';
import '../../core/services/provider_log_sanitizer.dart';
import '../../features/travel_book_v2/application/travel_book_atlas_provider.dart';
import '../../features/travel_book_v2/application/travel_book_composition_service.dart';
import '../../features/travel_book_v2/application/travel_book_editor_state_service.dart';
import '../../features/travel_book_v2/application/travel_book_map_snapshot_service.dart';
import '../../features/travel_book_v2/application/travel_book_media_reference_service.dart';
import '../../features/travel_book_v2/application/travel_book_pagination_service.dart';
import '../../features/travel_book_v2/application/travel_book_pdf_export_service.dart';
import '../../features/travel_book_v2/application/travel_book_pdf_font_loader.dart';
import '../../features/travel_book_v2/application/travel_book_photo_metrics_service.dart';
import '../../features/travel_book_v2/application/travel_book_project_service.dart';
import '../../features/travel_book_v2/application/travel_book_render_service.dart';
import '../../features/travel_book_v2/application/travel_book_reversibility_service.dart';
import '../../features/travel_book_v2/application/travel_book_source_service.dart';
import 'database_providers.dart';
import 'geographic_providers.dart';
import 'operations_providers.dart';

final mediaWorkSchedulerProvider = Provider<MediaWorkScheduler>((ref) {
  final scheduler = MediaWorkScheduler();
  ref.onDispose(() => unawaited(scheduler.dispose()));
  return scheduler;
});

final travelBookDaoProvider = Provider<TravelBookDao>((ref) {
  return ref.watch(databaseProvider).travelBookDao;
});

final allTravelBookProjectsProvider = StreamProvider<List<TravelBookProject>>(
  (ref) => ref.watch(travelBookDaoProvider).watchAllProjects(),
);

final travelBookPagesProvider = StreamProvider.autoDispose
    .family<List<TravelBookPage>, String>((ref, projectId) {
      return ref.watch(travelBookDaoProvider).watchPagesByProject(projectId);
    });

final travelBookSourceServiceProvider = Provider<TravelBookSourceService>((
  ref,
) {
  return TravelBookSourceService(
    ref.watch(databaseProvider),
    ref.watch(tripDaoProvider),
    geoRepositoryLoader: () => ref.read(geoEntityRepositoryProvider.future),
  );
});

final travelBookPhotoMetricsServiceProvider =
    Provider<TravelBookPhotoMetricsService>((ref) {
      return TravelBookPhotoMetricsService(ref.watch(travelBookDaoProvider));
    });

final travelBookMapSnapshotServiceProvider =
    Provider<TravelBookMapSnapshotService>((ref) {
      return const TravelBookMapSnapshotService();
    });

final travelBookAtlasServiceProvider = Provider<TravelBookAtlasService>((ref) {
  return const TravelBookAtlasService();
});

final travelBookPdfFontLoaderProvider = Provider<TravelBookPdfFontLoader>((
  ref,
) {
  return const TravelBookPdfFontLoader();
});

final travelBookEditorStateServiceProvider =
    Provider<TravelBookEditorStateService>((ref) {
      return const TravelBookEditorStateService();
    });

final travelBookPaginationServiceProvider =
    Provider<TravelBookPaginationService>((ref) {
      return const TravelBookPaginationService();
    });

final travelBookCompositionServiceProvider =
    Provider<TravelBookCompositionService>((ref) {
      return TravelBookCompositionService(
        structuralPagination: ref.watch(travelBookPaginationServiceProvider),
      );
    });

final travelBookRenderServiceProvider = Provider<TravelBookRenderService>((
  ref,
) {
  return TravelBookRenderService(
    mapSnapshotService: ref.watch(travelBookMapSnapshotServiceProvider),
    atlasService: ref.watch(travelBookAtlasServiceProvider),
  );
});

final travelBookPdfExportServiceProvider = Provider<TravelBookPdfExportService>(
  (ref) {
    return TravelBookPdfExportService(
      dao: ref.watch(travelBookDaoProvider),
      projectService: ref.watch(travelBookProjectServiceProvider),
      fontLoader: ref.watch(travelBookPdfFontLoaderProvider),
    );
  },
);

final travelBookProjectServiceProvider = Provider<TravelBookProjectService>((
  ref,
) {
  final service = TravelBookProjectService(
    dao: ref.watch(travelBookDaoProvider),
    sourceService: ref.watch(travelBookSourceServiceProvider),
    photoMetricsService: ref.watch(travelBookPhotoMetricsServiceProvider),
    editorStateService: ref.watch(travelBookEditorStateServiceProvider),
    compositionService: ref.watch(travelBookCompositionServiceProvider),
    mediaReferences: ref.watch(travelBookMediaReferenceServiceProvider),
    mediaWorkExecutor: ref.watch(mediaWorkSchedulerProvider),
    operationCoordinator: ref.watch(operationCoordinatorProvider),
  );
  ref.onDispose(() {
    unawaited(
      service.dispose().catchError((Object error, StackTrace stackTrace) {
        PrivacyDiagnostics.error(
          'travel_book_autosave_dispose_failed',
          error,
          stackTrace,
          lifecyclePhase: 'provider-dispose',
        );
      }),
    );
  });
  return service;
});

final travelBookReversibilityServiceProvider =
    Provider<TravelBookReversibilityService>((ref) {
      return TravelBookReversibilityService(
        database: ref.watch(databaseProvider),
        operations: ref.watch(patch5OperationStoreProvider),
        mediaReferences: ref.watch(travelBookMediaReferenceServiceProvider),
        coordinator: ref.watch(operationCoordinatorProvider),
      );
    });

final travelBookMediaReferenceServiceProvider =
    Provider<TravelBookMediaReferenceService>((ref) {
      return TravelBookMediaReferenceService(
        database: ref.watch(databaseProvider),
        references: ref.watch(mediaReferenceStoreProvider),
      );
    });
