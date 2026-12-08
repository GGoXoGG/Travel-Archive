import 'package:flutter/material.dart';

import '../../../app/design/app_design.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/motion_widgets.dart';

class CreateFlowHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final String? eyebrow;

  const CreateFlowHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.eyebrow,
  });

  @override
  Widget build(BuildContext context) {
    return AppScreenHeader(
      family: AppScreenHeaderFamily.create,
      eyebrow: eyebrow,
      title: title,
      subtitle: subtitle,
      leading: leading,
      trailing: trailing,
    );
  }
}

class CreateFlowSectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? iconColor;
  final Color? backgroundColor;

  const CreateFlowSectionCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.child,
    this.padding = AppSpacing.cardPadding,
    this.iconColor,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final accent = iconColor ?? colors.accentWarm;

    return EditorialCard(
      padding: padding,
      backgroundColor: backgroundColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CreateFlowIconBadge(icon: icon, color: accent, size: 34),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardTitle(colors.textPrimary),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle!,
                        style: AppTypography.bodySmall(colors.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class CreateFlowStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  final Color? accentColor;
  final bool fillHeight;

  const CreateFlowStateCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
    this.accentColor,
    this.fillHeight = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final accent = accentColor ?? colors.accentWarm;
    final content = AnimatedSectionReveal(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: EditorialCard(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CreateFlowIconBadge(icon: icon, color: accent, size: 58),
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
                  style: AppTypography.body(colors.textSecondary),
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
    );

    if (!fillHeight) return content;
    return Center(
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: content,
      ),
    );
  }
}

class CreateFlowIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final Color? backgroundColor;

  const CreateFlowIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(
          size >= 52 ? AppRadius.xl : AppRadius.lg,
        ),
      ),
      child: Icon(icon, color: color, size: size * 0.44),
    );
  }
}

class CreateFlowStickyActionBar extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const CreateFlowStickyActionBar({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.sm,
      AppSpacing.lg,
      AppSpacing.md,
    ),
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.appBackground.withValues(alpha: 0.94),
        border: Border(top: BorderSide(color: colors.dividerSoft)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: padding,
          child: Align(
            alignment: Alignment.center,
            heightFactor: 1,
            child: child,
          ),
        ),
      ),
    );
  }
}

class CreateFlowSearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hintText;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final bool autofocus;

  const CreateFlowSearchField({
    super.key,
    required this.controller,
    this.focusNode,
    required this.hintText,
    required this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppSearchField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      hintText: hintText,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onClear: onClear,
    );
  }
}

class CreateFlowContextCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? accentColor;

  const CreateFlowContextCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final accent = accentColor ?? colors.planned;

    return EditorialCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      backgroundColor: colors.surfaceRaised,
      child: Row(
        children: [
          CreateFlowIconBadge(icon: icon, color: accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle(colors.textPrimary),
                ),
                if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall(colors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class CreateFlowPhotoPlaceholder extends StatelessWidget {
  final IconData icon;
  final double? width;
  final double? height;
  final String? label;
  final Color? backgroundColor;

  const CreateFlowPhotoPlaceholder({
    super.key,
    this.icon = Icons.photo_outlined,
    this.width,
    this.height,
    this.label,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backgroundColor ?? colors.surfaceSoft.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: colors.iconMuted, size: 28),
          if (label != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              label!,
              textAlign: TextAlign.center,
              style: AppTypography.caption(colors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class CreateFlowPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? accentColor;

  const CreateFlowPill({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final accent = accentColor ?? colors.accentWarm;
    final foreground = selected
        ? colors.primaryActionForeground
        : colors.textSecondary;
    final background = selected
        ? colors.primaryActionDark
        : colors.surfaceSoft.withValues(alpha: 0.54);

    return PressableScale(
      enabled: onTap != null,
      pressedScale: 0.97,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: AnimatedContainer(
            duration: AppMotion.medium,
            curve: AppMotion.componentCurve,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected
                    ? accent.withValues(alpha: 0.35)
                    : colors.outlineSoft,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: foreground),
                  const SizedBox(width: AppSpacing.xxs),
                ],
                Text(label, style: AppTypography.buttonLabel(foreground)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
