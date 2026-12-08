import 'package:flutter/material.dart';

import '../../app/design/app_design.dart';
import 'app_dialog.dart';
import 'app_modal_sheet.dart';

enum AppAdaptiveModalTask {
  compactChoice,
  appearanceChoice,
  languageChoice,
  createChooser,
}

enum AppAdaptiveModalPresentation { bottomSheet, boundedDialog }

@immutable
class AppAdaptiveModalSpec {
  const AppAdaptiveModalSpec({
    required this.presentation,
    required this.maxWidth,
    required this.maxHeightFraction,
  });

  final AppAdaptiveModalPresentation presentation;
  final double maxWidth;
  final double maxHeightFraction;
}

AppAdaptiveModalSpec resolveAppAdaptiveModalSpec({
  required AppWindowMetrics window,
  required AppAdaptiveModalTask task,
}) {
  final presentation = window.widthClass == AppWidthClass.compact
      ? AppAdaptiveModalPresentation.bottomSheet
      : AppAdaptiveModalPresentation.boundedDialog;
  return AppAdaptiveModalSpec(
    presentation: presentation,
    maxWidth: switch (task) {
      AppAdaptiveModalTask.compactChoice => 520,
      AppAdaptiveModalTask.appearanceChoice => 480,
      AppAdaptiveModalTask.languageChoice => 520,
      AppAdaptiveModalTask.createChooser => 560,
    },
    maxHeightFraction: window.heightClass == AppHeightClass.compact
        ? 0.94
        : switch (task) {
            AppAdaptiveModalTask.appearanceChoice => 0.48,
            AppAdaptiveModalTask.languageChoice =>
              window.heightClass == AppHeightClass.compact ? 0.82 : 0.64,
            _ => window.heightClass == AppHeightClass.compact ? 0.94 : 0.82,
          },
  );
}

/// Presents a short, context-bound task without stretching phone sheets across
/// wide windows. Hierarchical destinations and multistep work remain routes.
Future<T?> showAppAdaptiveModal<T>({
  required BuildContext context,
  required AppAdaptiveModalTask task,
  required WidgetBuilder builder,
  FocusNode? focusSource,
  FocusNode? initialFocus,
  bool isDismissible = true,
}) {
  final spec = resolveAppAdaptiveModalSpec(
    window: context.appWindowMetrics,
    task: task,
  );
  Widget framed(BuildContext modalContext) => _AppAdaptiveModalFrame(
    spec: spec,
    task: task,
    child: builder(modalContext),
  );

  if (spec.presentation == AppAdaptiveModalPresentation.bottomSheet) {
    return showAppModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: isDismissible,
      showDragHandle: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      focusSource: focusSource,
      initialFocus: initialFocus,
      builder: framed,
    );
  }

  return showAppDialog<T>(
    context: context,
    barrierDismissible: isDismissible,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    focusSource: focusSource,
    initialFocus: initialFocus,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(AppSpacing.xl),
      child: framed(dialogContext),
    ),
  );
}

class _AppAdaptiveModalFrame extends StatelessWidget {
  const _AppAdaptiveModalFrame({
    required this.spec,
    required this.task,
    required this.child,
  });

  final AppAdaptiveModalTask task;

  final AppAdaptiveModalSpec spec;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final media = MediaQuery.of(context);
    final safeHeight =
        (media.size.height - media.viewInsets.bottom - media.padding.vertical)
            .clamp(0.0, double.infinity);
    final isSheet =
        spec.presentation == AppAdaptiveModalPresentation.bottomSheet;
    return SafeArea(
      top: !isSheet,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          isSheet ? AppSpacing.md : 0,
          0,
          isSheet ? AppSpacing.md : 0,
          isSheet ? AppSpacing.md : 0,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: spec.maxWidth,
            maxHeight:
                safeHeight *
                resolveAppAdaptiveModalSpec(
                  window: context.appWindowMetrics,
                  task: task,
                ).maxHeightFraction,
          ),
          child: Material(
            color: colors.surfaceRaised,
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSheet) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ExcludeSemantics(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.dividerSoft,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                ],
                Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
