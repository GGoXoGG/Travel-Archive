import 'package:flutter/foundation.dart';

import '../../../../core/services/provider_log_sanitizer.dart';
import '../../application/travel_book_memory_composition_options_service.dart';

String travelBookCompositionDiagnostic(
  TravelBookMemoryCompositionOption option,
) {
  final pages = option.pages
      .map((page) => '${page.role.name}:${page.photoIds.length}')
      .join('|');
  final groups = option.photoPages
      .map((page) => page.photoIds.length)
      .join('+');
  return 'option=${option.id} pages=${option.pageCount} '
      'photoGroups=${groups.isEmpty ? 'none' : groups} roles=$pages '
      'narrative=${option.narrativePlacement.name}';
}

void logTravelBookCompositionOptions({
  required String projectId,
  required String memoryId,
  required int selectedPhotoCount,
  required List<TravelBookMemoryCompositionOption> options,
}) {
  debugPrint(
    '[TravelBook][composition.options] project=$projectId memory=$memoryId '
    'selectedPhotos=$selectedPhotoCount options=${options.length}',
  );
  for (var index = 0; index < options.length; index++) {
    debugPrint(
      '[TravelBook][composition.option] project=$projectId memory=$memoryId '
      'index=${index + 1}/${options.length} '
      '${travelBookCompositionDiagnostic(options[index])}',
    );
  }
}

void logTravelBookEditorMutation(
  String phase, {
  required String projectId,
  required String operation,
  String? context,
}) {
  debugPrint(
    '[TravelBook][editor.mutation.$phase] project=$projectId '
    'operation=$operation${context == null ? '' : ' $context'}',
  );
}

void logTravelBookEditorFailure({
  required String code,
  required String marker,
  required String projectId,
  required String operation,
  required Object error,
  required StackTrace stackTrace,
  String? context,
}) {
  debugPrint(
    '[TravelBook][$marker] project=$projectId operation=$operation '
    '${context == null ? '' : '$context '}type=${error.runtimeType} '
    'detail=${ProviderLogSanitizer.boundedErrorDetail(error)}',
  );
  PrivacyDiagnostics.error(
    code,
    error,
    stackTrace,
    operationId: projectId,
    lifecyclePhase: operation,
  );
}
