import 'package:flutter/material.dart';

import '../../../app/design/app_design.dart';
import '../../../core/widgets/map_place_creation_controls.dart';

/// Nearby deliberately leaves the map title-free. The selected bottom-nav item
/// already names the surface, so this strip owns only navigation and the local
/// "add place" command.
class NearbyTopChrome extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onBack;
  final VoidCallback? onAddPoi;
  final String addPoiLabel;
  final String addPoiTooltip;

  const NearbyTopChrome({
    super.key,
    required this.title,
    required this.subtitle,
    this.onBack,
    required this.onAddPoi,
    required this.addPoiLabel,
    required this.addPoiTooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 6, AppSpacing.md, 0),
      child: Row(
        children: [
          if (onBack != null) ...[
            _NearbyChromeButton(
              icon: Icons.arrow_back_rounded,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: onBack,
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          const Spacer(),
          if (onAddPoi != null) ...[
            const SizedBox(width: AppSpacing.xs),
            MapAddPlaceActionButton(
              label: addPoiLabel,
              tooltip: addPoiTooltip,
              onPressed: onAddPoi,
            ),
          ],
        ],
      ),
    );
  }
}

/// Map controls are a distinct floating stack, keeping the top command strip
/// focused on navigation, global search and creation.
class NearbyMapControlStack extends StatelessWidget {
  final bool twoDimensional;
  final bool followingUser;
  final bool isBusy;
  final VoidCallback? onToggleDimension;
  final VoidCallback? onRecenter;
  final String dimensionTooltip;
  final String recenterTooltip;
  final Widget? radiusControl;

  const NearbyMapControlStack({
    super.key,
    required this.twoDimensional,
    required this.followingUser,
    required this.isBusy,
    required this.onToggleDimension,
    required this.onRecenter,
    required this.dimensionTooltip,
    required this.recenterTooltip,
    this.radiusControl,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        NearbyMapTextButton(
          label: twoDimensional ? '2D' : '3D',
          tooltip: dimensionTooltip,
          onPressed: onToggleDimension,
        ),
        const SizedBox(height: 4),
        _NearbyChromeButton(
          icon: isBusy
              ? Icons.more_horiz_rounded
              : followingUser
              ? Icons.gps_fixed_rounded
              : Icons.my_location_rounded,
          tooltip: recenterTooltip,
          onPressed: isBusy ? null : onRecenter,
          emphasized: followingUser,
        ),
        if (radiusControl != null) ...[
          const SizedBox(height: 4),
          radiusControl!,
        ],
      ],
    );
  }
}

class NearbyMapTextButton extends StatelessWidget {
  const NearbyMapTextButton({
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Ink(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: colors.surfaceRaised,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: colors.outlineSoft),
              boxShadow: AppShadows.softCard,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: AppTypography.buttonLabel(colors.textPrimary)
                        .copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NearbyLocationState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  final Color? accentColor;
  final bool busy;

  const NearbyLocationState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
    this.accentColor,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final accent = accentColor ?? colors.accentWarm;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: colors.outlineSoft),
                boxShadow: AppShadows.softCard,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: busy
                          ? Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: accent,
                              ),
                            )
                          : Icon(icon, color: accent, size: 28),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppTypography.sectionTitle(colors.textPrimary),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        subtitle!,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySmall(colors.textSecondary),
                      ),
                    ],
                    if (action != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      action!,
                    ],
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

class _NearbyChromeButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool emphasized;

  const _NearbyChromeButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Ink(
            decoration: BoxDecoration(
              color: emphasized ? colors.accentWarm : colors.surfaceRaised,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: emphasized ? colors.accentWarm : colors.outlineSoft,
              ),
              boxShadow: AppShadows.softCard,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Icon(
                icon,
                color: emphasized
                    ? colors.primaryActionForeground
                    : colors.iconPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
