import 'package:flutter/material.dart';

import '../../app/design/app_design.dart';

enum AppScreenHeaderFamily { root, child, create }

/// Compact, route-level chrome. It intentionally owns no explanatory copy;
/// subtitles and help belong to [AppContentIntro] in the scrolling content.
class AppTopBar extends StatelessWidget {
  final String title;
  final Widget? leading;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;
  final AppContentRole contentRole;

  const AppTopBar({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
    this.padding,
    this.contentRole = AppContentRole.readable,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final metrics = AppLayoutMetrics.of(context);
    return Padding(
      padding:
          padding ??
          EdgeInsets.symmetric(horizontal: metrics.pageHorizontalUtility),
      child: Align(
        alignment: AlignmentDirectional.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: contentRole.maxWidth),
          child: ConstrainedBox(
            key: const ValueKey('app-top-bar'),
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                if (leading != null) ...[
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Center(child: leading),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.topBarTitle(colors.textPrimary),
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Center(child: trailing),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Content-level context that follows route chrome and scrolls with the page.
class AppContentIntro extends StatelessWidget {
  final String? eyebrow;
  final String? title;
  final String? subtitle;
  final EdgeInsetsGeometry? padding;
  final AppContentRole contentRole;

  const AppContentIntro({
    super.key,
    this.eyebrow,
    this.title,
    this.subtitle,
    this.padding,
    this.contentRole = AppContentRole.readable,
  }) : assert(eyebrow != null || title != null || subtitle != null);

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final metrics = AppLayoutMetrics.of(context);
    return Padding(
      padding:
          padding ??
          EdgeInsets.fromLTRB(
            metrics.pageHorizontalUtility,
            AppSpacing.xxs,
            metrics.pageHorizontalUtility,
            metrics.headerToContentUtility,
          ),
      child: Align(
        alignment: AlignmentDirectional.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: contentRole.maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null)
                Text(eyebrow!, style: AppTypography.meta(colors.textMuted)),
              if (title != null) ...[
                if (eyebrow != null) const SizedBox(height: AppSpacing.xxs),
                Text(
                  title!,
                  style: AppTypography.contentHeroTitle(colors.textPrimary),
                ),
              ],
              if (subtitle != null) ...[
                if (eyebrow != null || title != null)
                  const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle!,
                  style: AppTypography.bodyPrimary(colors.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared page chrome for non-map, non-viewer screens.
///
/// Map and immersive viewer surfaces intentionally keep their own chrome.
/// Callers own navigation actions so this widget cannot silently change route
/// behavior while standardizing geometry and type hierarchy.
class AppScreenHeader extends StatelessWidget {
  final AppScreenHeaderFamily family;
  final AppScreenHeaderRole? role;
  final String title;
  final String? subtitle;
  final String? eyebrow;
  final Widget? leading;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;
  final AppContentRole contentRole;

  const AppScreenHeader({
    super.key,
    required this.family,
    this.role,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.leading,
    this.trailing,
    this.padding,
    this.contentRole = AppContentRole.readable,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final metrics = AppLayoutMetrics.of(context);
    final resolvedRole =
        role ??
        switch (family) {
          AppScreenHeaderFamily.root => AppScreenHeaderRole.rootEditorial,
          AppScreenHeaderFamily.child => AppScreenHeaderRole.childCompact,
          AppScreenHeaderFamily.create => AppScreenHeaderRole.formCompact,
        };
    if (resolvedRole != AppScreenHeaderRole.rootEditorial) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTopBar(
            title: title,
            leading: leading,
            trailing: trailing,
            padding: padding,
            contentRole: contentRole,
          ),
          if (eyebrow != null || subtitle != null)
            AppContentIntro(
              eyebrow: eyebrow,
              subtitle: subtitle,
              contentRole: contentRole,
            ),
        ],
      );
    }
    final top = switch (resolvedRole) {
      AppScreenHeaderRole.rootEditorial => metrics.rootHeaderTop,
      AppScreenHeaderRole.childCompact => metrics.childHeaderTop,
      AppScreenHeaderRole.formCompact => metrics.formHeaderTop,
    };
    final effectivePadding =
        padding ??
        EdgeInsets.fromLTRB(
          resolvedRole == AppScreenHeaderRole.rootEditorial
              ? metrics.pageHorizontalComfortable
              : metrics.pageHorizontalUtility,
          context.isCompactLandscape ? AppSpacing.xs : top,
          resolvedRole == AppScreenHeaderRole.rootEditorial
              ? metrics.pageHorizontalComfortable
              : metrics.pageHorizontalUtility,
          AppSpacing.sm,
        );
    final titleStyle = AppTypography.rootTitle(colors.textPrimary);
    final hasLeading = leading != null;
    final textInset = hasLeading ? 48.0 + AppSpacing.md : 0.0;

    return Padding(
      padding: effectivePadding,
      child: Align(
        alignment: AlignmentDirectional.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: contentRole.maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Padding(
                  padding: EdgeInsetsDirectional.only(start: textInset),
                  child: Text(
                    eyebrow!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.meta(
                      colors.textMuted,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (hasLeading) ...[
                    leading!,
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyle,
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: AppSpacing.md),
                    trailing!,
                  ],
                ],
              ),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Padding(
                  padding: EdgeInsetsDirectional.only(start: textInset),
                  child: Text(
                    subtitle!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyPrimary(colors.textSecondary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Centers page content on wide layouts without changing phone padding.
class AppConstrainedContent extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? maxWidth;
  final AppContentRole contentRole;

  const AppConstrainedContent({
    super.key,
    required this.child,
    this.padding = AppSpacing.screenPadding,
    this.maxWidth,
    this.contentRole = AppContentRole.readable,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Align(
        alignment: AlignmentDirectional.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth ?? contentRole.maxWidth,
          ),
          child: child,
        ),
      ),
    );
  }
}
