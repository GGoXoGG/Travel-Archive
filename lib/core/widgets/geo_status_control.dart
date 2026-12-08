import 'package:flutter/material.dart';

import '../../app/design/app_design.dart';
import '../../l10n/app_localizations.dart';
import 'motion_widgets.dart';

/// Shared geographic relationship control for Country, City and POI surfaces.
class GeoStatusControl extends StatelessWidget {
  final String selectedStatus;
  final bool busy;
  final bool compact;
  final ValueChanged<String>? onChanged;

  const GeoStatusControl({
    super.key,
    required this.selectedStatus,
    this.busy = false,
    this.compact = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final actions = <_GeoStatusAction>[
      _GeoStatusAction(
        'visited',
        l10n.statsVisited,
        Icons.check_circle_outline_rounded,
        colors.visited,
      ),
      _GeoStatusAction(
        'wishlist',
        l10n.statsWishlist,
        Icons.bookmark_border_rounded,
        colors.wishlist,
      ),
      _GeoStatusAction(
        'planned',
        l10n.statsPlanned,
        Icons.event_available_outlined,
        colors.planned,
      ),
    ];
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Builder(
          builder: (context) {
            final largeText = MediaQuery.textScalerOf(context).scale(1) >= 1.6;
            if (largeText) {
              return Column(
                children: [
                  for (var index = 0; index < actions.length; index++) ...[
                    _GeoStatusButton(
                      action: actions[index],
                      selected: selectedStatus == actions[index].status,
                      busy: busy,
                      compact: compact,
                      onTap: onChanged == null
                          ? null
                          : () => onChanged!(actions[index].status),
                    ),
                    if (index != actions.length - 1)
                      const SizedBox(height: AppSpacing.xs),
                  ],
                ],
              );
            }
            return Row(
              children: [
                for (var index = 0; index < actions.length; index++) ...[
                  if (index > 0) const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _GeoStatusButton(
                      action: actions[index],
                      selected: selectedStatus == actions[index].status,
                      busy: busy,
                      compact: compact,
                      onTap: onChanged == null
                          ? null
                          : () => onChanged!(actions[index].status),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _GeoStatusAction {
  final String status;
  final String label;
  final IconData icon;
  final Color color;

  const _GeoStatusAction(this.status, this.label, this.icon, this.color);
}

class _GeoStatusButton extends StatelessWidget {
  final _GeoStatusAction action;
  final bool selected;
  final bool busy;
  final bool compact;
  final VoidCallback? onTap;

  const _GeoStatusButton({
    required this.action,
    required this.selected,
    required this.busy,
    required this.compact,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final foreground = selected ? colors.primaryInk : colors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: action.label,
      child: PressableScale(
        enabled: onTap != null && !busy,
        pressedScale: 0.97,
        child: Material(
          color: selected ? action.color : colors.surfaceSoft,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: busy ? null : onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: compact ? 48 : 54),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xs,
                ),
                child: busy && selected
                    ? Center(
                        child: SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: foreground,
                          ),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            action.icon,
                            size: 17,
                            color: selected ? foreground : action.color,
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          Flexible(
                            child: Text(
                              action.label,

                              textAlign: TextAlign.center,
                              style: AppTypography.caption(
                                foreground,
                              ).copyWith(fontWeight: FontWeight.w600),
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
