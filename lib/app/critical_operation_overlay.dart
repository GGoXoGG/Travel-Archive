import 'package:flutter/material.dart';

import '../core/utils/locale_formatters.dart';
import 'design/app_design.dart';
import 'providers/critical_operation_provider.dart';

/// Blocks the application surface while a backup, restore, or document export
/// owns the data plane. System pickers and share sheets remain external to
/// Flutter, while the app is non-interactive until the owner closes its lease.
class AppCriticalOperationOverlay extends StatelessWidget {
  final Widget child;
  final AppCriticalOperation? operation;

  const AppCriticalOperationOverlay({
    super.key,
    required this.child,
    required this.operation,
  });

  @override
  Widget build(BuildContext context) {
    final active = operation;
    if (active == null) return child;
    final colors = AppColorTokens.of(context);
    final percent = LocaleFormatters.percentage(context, active.progress);

    return PopScope(
      canPop: false,
      child: Stack(
        children: [
          AbsorbPointer(absorbing: true, child: child),
          Positioned.fill(
            child: ColoredBox(
              color: colors.scrim,
              child: SafeArea(
                child: Align(
                  alignment: Alignment.center,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Semantics(
                      container: true,
                      liveRegion: true,
                      label: '${active.title}, ${active.detail}, $percent',
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Material(
                          color: Colors.transparent,
                          child: Container(
                            margin: const EdgeInsets.all(AppSpacing.lg),
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            decoration: BoxDecoration(
                              color: colors.surfaceRaised,
                              borderRadius: AppRadius.borderLg,
                              boxShadow: AppShadows.raisedPanel,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    SizedBox.square(
                                      dimension: 28,
                                      child: CircularProgressIndicator(
                                        value: active.progress > 0
                                            ? active.progress
                                            : null,
                                        strokeWidth: 3,
                                        color: colors.primaryActionDark,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Text(
                                        active.title,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.sectionHeading(
                                          colors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      percent,
                                      style: AppTypography.buttonLabel(
                                        colors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                Text(
                                  active.detail,
                                  style: AppTypography.bodySmall(
                                    colors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                LinearProgressIndicator(
                                  value: active.progress > 0
                                      ? active.progress
                                      : null,
                                  minHeight: 7,
                                  borderRadius: AppRadius.borderPill,
                                  color: colors.primaryActionDark,
                                  backgroundColor: colors.surfaceSoft,
                                ),
                                if (active.isCancellable) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: active.onCancel,
                                      icon: const Icon(Icons.close_rounded),
                                      label: Text(
                                        MaterialLocalizations.of(
                                          context,
                                        ).cancelButtonLabel,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
