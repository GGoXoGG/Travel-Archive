import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/core/widgets/app_adaptive_modal.dart';

void main() {
  AppWindowMetrics window(AppWidthClass width, {bool compactHeight = false}) {
    return AppWindowMetrics(
      widthClass: width,
      heightClass: compactHeight
          ? AppHeightClass.compact
          : AppHeightClass.medium,
      isLandscape: compactHeight,
      keyboardVisible: false,
    );
  }

  test('short tasks use a bottom sheet only on compact width', () {
    for (final task in AppAdaptiveModalTask.values) {
      expect(
        resolveAppAdaptiveModalSpec(
          window: window(AppWidthClass.compact),
          task: task,
        ).presentation,
        AppAdaptiveModalPresentation.bottomSheet,
      );
      for (final width in AppWidthClass.values.skip(1)) {
        expect(
          resolveAppAdaptiveModalSpec(
            window: window(width),
            task: task,
          ).presentation,
          AppAdaptiveModalPresentation.boundedDialog,
        );
      }
    }
  });

  test(
    'compact height increases usable modal height without changing width rule',
    () {
      final spec = resolveAppAdaptiveModalSpec(
        window: window(AppWidthClass.medium, compactHeight: true),
        task: AppAdaptiveModalTask.compactChoice,
      );
      expect(spec.presentation, AppAdaptiveModalPresentation.boundedDialog);
      expect(spec.maxHeightFraction, 0.94);
      expect(spec.maxWidth, 520);
    },
  );
}
