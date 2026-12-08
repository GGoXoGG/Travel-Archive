import 'app_action_cluster.dart';
import 'package:flutter/material.dart';

import '../../app/design/app_design.dart';
import 'motion_widgets.dart';

class EditorialCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double? radius;
  final VoidCallback? onTap;
  final bool showBorder;
  final bool elevated;
  final Color? backgroundColor;
  final Clip clipBehavior;
  final AppSurfaceRole surfaceRole;

  const EditorialCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.cardPadding,
    this.margin,
    this.radius,
    this.onTap,
    this.showBorder = true,
    this.elevated = true,
    this.backgroundColor,
    this.clipBehavior = Clip.none,
    this.surfaceRole = AppSurfaceRole.richEditorialCard,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final metrics = AppLayoutMetrics.of(context);
    final roleRadius = switch (surfaceRole) {
      AppSurfaceRole.plainSection => 0.0,
      AppSurfaceRole.groupedList => 16.0,
      AppSurfaceRole.utilityCard => 16.0,
      AppSurfaceRole.richEditorialCard => AppRadius.card,
      AppSurfaceRole.hero => AppRadius.xl,
      AppSurfaceRole.mapChrome => 16.0,
      AppSurfaceRole.modal => AppRadius.xl,
    };
    final rolePadding = switch (surfaceRole) {
      AppSurfaceRole.plainSection => EdgeInsets.zero,
      AppSurfaceRole.groupedList => const EdgeInsets.symmetric(vertical: 4),
      AppSurfaceRole.utilityCard => EdgeInsets.all(metrics.utilityCardPadding),
      AppSurfaceRole.richEditorialCard ||
      AppSurfaceRole.hero => EdgeInsets.all(metrics.richCardPadding),
      AppSurfaceRole.mapChrome => EdgeInsets.all(metrics.mapChromePadding),
      AppSurfaceRole.modal => EdgeInsets.all(metrics.richCardPadding),
    };
    final usesLegacyDefault = padding == AppSpacing.cardPadding;
    final resolvedPadding = usesLegacyDefault ? rolePadding : padding;
    final resolvedRadius = BorderRadius.circular(radius ?? roleRadius);
    final roleBorder =
        surfaceRole == AppSurfaceRole.richEditorialCard ||
        surfaceRole == AppSurfaceRole.mapChrome ||
        surfaceRole == AppSurfaceRole.modal;
    final roleElevation =
        surfaceRole == AppSurfaceRole.richEditorialCard ||
        surfaceRole == AppSurfaceRole.hero ||
        surfaceRole == AppSurfaceRole.mapChrome;
    final decoratedCard = DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor ?? colors.surfaceRaised,
        borderRadius: resolvedRadius,
        border: showBorder && roleBorder
            ? Border.all(color: colors.outlineSoft)
            : null,
        boxShadow: elevated && roleElevation
            ? AppShadows.softCard
            : AppShadows.none,
      ),
      child: Padding(padding: resolvedPadding, child: child),
    );
    final card = clipBehavior == Clip.none
        ? decoratedCard
        : ClipRRect(
            borderRadius: resolvedRadius,
            clipBehavior: clipBehavior,
            child: decoratedCard,
          );

    Widget content = card;
    if (onTap != null) {
      content = PressableScale(
        pressedScale: 0.985,
        child: ClipRRect(
          borderRadius: resolvedRadius,
          child: Material(
            color: Colors.transparent,
            child: InkWell(onTap: onTap, child: card),
          ),
        ),
      );
    }

    if (margin == null) return content;
    return Padding(padding: margin!, child: content);
  }
}

class EditorialPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool expand;
  final AppButtonSizeRole sizeRole;

  const EditorialPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.isLoading = false,
    this.expand = false,
    this.sizeRole = AppButtonSizeRole.prominent,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final enabled = onPressed != null && !isLoading;
    final foreground = enabled
        ? colors.primaryActionForeground
        : colors.primaryActionForeground.withValues(alpha: 0.62);
    final background = enabled
        ? colors.primaryActionDark
        : colors.primaryActionDark.withValues(alpha: 0.42);
    final metrics = AppLayoutMetrics.of(context);
    final visualHeight = switch (sizeRole) {
      AppButtonSizeRole.prominent => 56.0,
      AppButtonSizeRole.standard => metrics.standardActionHeight,
      AppButtonSizeRole.compactVisual ||
      AppButtonSizeRole.iconOnly => metrics.compactActionVisualHeight,
    };

    Widget child = _EditorialButtonContent(
      label: label,
      icon: icon,
      foreground: foreground,
      isLoading: isLoading,
    );

    if (expand) {
      child = Center(child: child);
    }

    return AppButtonWidthPolicy(
      child: PressableScale(
        enabled: enabled,
        pressedScale: 0.975,
        child: SizedBox(
          width: expand ? double.infinity : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: UnconstrainedBox(
              constrainedAxis: Axis.horizontal,
              child: FilledButton(
                onPressed: enabled ? onPressed : null,
                style: FilledButton.styleFrom(
                  backgroundColor: background,
                  disabledBackgroundColor: background,
                  foregroundColor: foreground,
                  disabledForegroundColor: foreground,
                  minimumSize: Size(0, visualHeight),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.borderCompactSurface,
                  ),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EditorialSecondaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool expand;
  final AppButtonSizeRole sizeRole;

  const EditorialSecondaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.expand = false,
    this.sizeRole = AppButtonSizeRole.standard,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final enabled = onPressed != null;
    final foreground = enabled ? colors.textPrimary : colors.textMuted;
    final metrics = AppLayoutMetrics.of(context);
    final visualHeight = switch (sizeRole) {
      AppButtonSizeRole.prominent => 56.0,
      AppButtonSizeRole.standard => metrics.standardActionHeight,
      AppButtonSizeRole.compactVisual ||
      AppButtonSizeRole.iconOnly => metrics.compactActionVisualHeight,
    };

    return AppButtonWidthPolicy(
      child: PressableScale(
        enabled: enabled,
        pressedScale: 0.975,
        child: SizedBox(
          width: expand ? double.infinity : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: UnconstrainedBox(
              constrainedAxis: Axis.horizontal,
              child: OutlinedButton(
                onPressed: onPressed,
                style: OutlinedButton.styleFrom(
                  backgroundColor: colors.surfaceSoft.withValues(alpha: 0.42),
                  foregroundColor: foreground,
                  disabledForegroundColor: foreground,
                  minimumSize: Size(0, visualHeight),
                  side: BorderSide(color: colors.outlineStrong),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.borderMd,
                  ),
                ),
                child: _EditorialButtonContent(
                  label: label,
                  icon: icon,
                  foreground: foreground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum EditorialIconButtonVariant { subtle, strong }

class EditorialIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final String? semanticLabel;
  final EditorialIconButtonVariant variant;
  final double size;

  const EditorialIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.semanticLabel,
    this.variant = EditorialIconButtonVariant.subtle,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final strong = variant == EditorialIconButtonVariant.strong;
    final background = strong ? colors.primaryActionDark : colors.surfaceRaised;
    final foreground = strong
        ? colors.primaryActionForeground
        : colors.iconPrimary;
    final borderColor = strong ? Colors.transparent : colors.outlineSoft;

    // Some dense map surfaces request a 40dp visual circle. The tap target
    // remains 48dp, so a compact visual treatment never weakens accessibility.
    final visualSize = size < 40 ? 40.0 : size;
    final touchTargetSize = visualSize < 48 ? 48.0 : visualSize;
    final resolvedBackground = onPressed == null
        ? background.withValues(alpha: 0.62)
        : background;
    final resolvedForeground = onPressed == null
        ? colors.iconMuted
        : foreground;
    Widget button = PressableScale(
      enabled: onPressed != null,
      pressedScale: 0.94,
      child: SizedBox.square(
        dimension: touchTargetSize,
        child: IconButton(
          onPressed: onPressed,
          padding: EdgeInsets.zero,
          constraints: BoxConstraints.tightFor(
            width: touchTargetSize,
            height: touchTargetSize,
          ),
          style: IconButton.styleFrom(
            // The IconButton owns the full accessible hit region. The visual
            // circle is painted by its child so dense map controls can remain
            // 40dp without shrinking the 48dp interactive target.
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shape: const CircleBorder(),
          ),
          icon: DecoratedBox(
            key: const ValueKey<String>('editorial-icon-visual'),
            decoration: BoxDecoration(
              color: resolvedBackground,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor),
            ),
            child: SizedBox.square(
              dimension: visualSize,
              child: Icon(icon, size: 20, color: resolvedForeground),
            ),
          ),
        ),
      ),
    );

    final label = semanticLabel ?? tooltip;
    if (label != null) {
      button = Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: button,
      );
    }
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

class EditorialSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;
  final String? actionLabel;
  final VoidCallback? onActionPressed;

  const EditorialSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.actionLabel,
    this.onActionPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final trailing =
        action ??
        (actionLabel == null
            ? null
            : TextButton(
                onPressed: onActionPressed,
                style: TextButton.styleFrom(
                  foregroundColor: colors.textSecondary,
                  textStyle: AppTypography.buttonLabel(colors.textSecondary),
                ),
                child: Text(actionLabel!),
              ));

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.sectionTitle(colors.textPrimary)),
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(subtitle!, style: AppTypography.bodySmall(colors.textSecondary)),
        ],
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        if (trailing != null &&
            (constraints.maxWidth < 340 || textScale > 1.6)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              const SizedBox(height: AppSpacing.xs),
              trailing,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: heading),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing,
            ],
          ],
        );
      },
    );
  }
}

class _EditorialButtonContent extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color foreground;
  final bool isLoading;

  const _EditorialButtonContent({
    required this.label,
    required this.foreground,
    this.icon,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.buttonLabel(foreground);
    final labelWidget = Text(
      label,
      style: style,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
    );

    if (isLoading) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(foreground),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(child: labelWidget),
        ],
      );
    }

    if (icon == null) return labelWidget;

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: foreground, size: 18),
        const SizedBox(width: AppSpacing.xs),
        Flexible(child: labelWidget),
      ],
    );
  }
}
