import 'package:flutter/material.dart';

import '../../app/design/app_design.dart';

/// Shared map command for starting user-created place placement.
///
/// Nearby and City use this exact component so the same task never drifts into
/// unrelated icon-only and labeled variants again.
class MapAddPlaceActionButton extends StatelessWidget {
  const MapAddPlaceActionButton({
    super.key,
    required this.label,
    required this.tooltip,
    required this.onPressed,
  });

  final String label;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Tooltip(
      message: tooltip,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadius.borderPill,
          boxShadow: AppShadows.floatingAction,
        ),
        child: Material(
          key: const ValueKey('map-add-place-action'),
          color: colors.surfaceRaised,
          shape: StadiumBorder(side: BorderSide(color: colors.outlineSoft)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, maxWidth: 220),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_location_alt_rounded,
                      size: 21,
                      color: colors.accentWarm,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.buttonLabel(colors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact confirmation toolbar shown while a stationary pin selects a map
/// coordinate. Confirm advances to place details; it does not create yet.
class MapPinPlacementToolbar extends StatelessWidget {
  const MapPinPlacementToolbar({
    super.key,
    required this.semanticsLabel,
    required this.cancelLabel,
    required this.continueLabel,
    required this.onCancel,
    required this.onContinue,
  });

  final String semanticsLabel;
  final String cancelLabel;
  final String continueLabel;
  final VoidCallback onCancel;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final accentForeground = AppContentContrastColors.mapPlacementForeground(
      Theme.of(context).brightness,
    );
    return Semantics(
      container: true,
      label: semanticsLabel,
      child: Container(
        key: const ValueKey('map-pin-placement-toolbar'),
        constraints: const BoxConstraints(maxWidth: 312),
        padding: const EdgeInsets.all(AppSpacing.xs),
        decoration: BoxDecoration(
          color: colors.surfaceGlassLike,
          borderRadius: AppRadius.borderHero,
          border: Border.all(color: colors.accentWarm.withValues(alpha: 0.42)),
          boxShadow: AppShadows.floatingAction,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              button: true,
              label: cancelLabel,
              excludeSemantics: true,
              child: SizedBox.square(
                dimension: 48,
                child: IconButton(
                  key: const ValueKey('map-pin-placement-cancel'),
                  tooltip: cancelLabel,
                  onPressed: onCancel,
                  style: IconButton.styleFrom(
                    backgroundColor: colors.surfaceSoft,
                    foregroundColor: colors.accentWarm,
                    side: BorderSide(color: colors.outlineSoft),
                  ),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: FilledButton.icon(
                key: const ValueKey('map-pin-placement-confirm'),
                onPressed: onContinue,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  backgroundColor: colors.accentWarm,
                  foregroundColor: accentForeground,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                label: Text(
                  continueLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.buttonLabel(accentForeground),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
