import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/shell_bottom_chrome_metrics.dart';
import '../../app/design/app_design.dart';
import 'editorial_widgets.dart';

enum AppStateKind {
  loading,
  empty,
  filteredEmpty,
  error,
  offline,
  permissionRequired,
  permissionDenied,
  unavailable,
  success,
}

enum AppStateViewVariant { page, inline, sheet, mapOverlay }

/// Shared, explanatory state surface used instead of blank frames and isolated
/// progress indicators. Copy remains owned by each feature so it can describe
/// the relevant recovery action in the user's language.
class AppStateView extends StatelessWidget {
  final AppStateKind kind;
  final String title;
  final String message;
  final String? primaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final IconData? icon;
  final bool compact;
  final AppStateViewVariant variant;

  const AppStateView({
    super.key,
    required this.kind,
    required this.title,
    required this.message,
    this.primaryActionLabel,
    this.onPrimaryAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.icon,
    this.compact = false,
    this.variant = AppStateViewVariant.page,
  });

  bool get _isLoading => kind == AppStateKind.loading;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final isCompact =
        compact ||
        variant == AppStateViewVariant.inline ||
        variant == AppStateViewVariant.sheet ||
        variant == AppStateViewVariant.mapOverlay;
    final resolvedIcon = icon ?? _iconFor(kind);
    final iconColor = _colorFor(kind, colors);

    final content = Semantics(
      container: true,
      liveRegion: _isLoading || kind == AppStateKind.error,
      label: '$title. $message',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: isCompact ? 56 : 72,
            height: isCompact ? 56 : 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.11),
              borderRadius: AppRadius.borderLg,
              border: Border.all(color: iconColor.withValues(alpha: 0.34)),
            ),
            child: _isLoading
                ? SizedBox.square(
                    dimension: isCompact ? 24 : 30,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: iconColor,
                    ),
                  )
                : Icon(
                    resolvedIcon,
                    color: iconColor,
                    size: isCompact ? 27 : 34,
                  ),
          ),
          SizedBox(height: isCompact ? AppSpacing.sm : AppSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: isCompact
                ? AppTypography.cardTitle(colors.textPrimary)
                : AppTypography.sectionTitle(colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.body(colors.textSecondary),
            ),
          ),
          if (primaryActionLabel != null && onPrimaryAction != null) ...[
            SizedBox(height: isCompact ? AppSpacing.md : AppSpacing.xl),
            Wrap(
              alignment: WrapAlignment.center,
              runAlignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                EditorialPrimaryButton(
                  label: primaryActionLabel!,
                  onPressed: onPrimaryAction,
                  icon: _actionIconFor(kind),
                ),
                if (secondaryActionLabel != null && onSecondaryAction != null)
                  EditorialSecondaryButton(
                    label: secondaryActionLabel!,
                    onPressed: onSecondaryAction,
                  ),
              ],
            ),
          ],
        ],
      ),
    );

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? AppSpacing.lg : AppSpacing.xxl,
          vertical: isCompact ? AppSpacing.lg : AppSpacing.xxl,
        ),
        child: content,
      ),
    );
  }

  static IconData _iconFor(AppStateKind kind) {
    return switch (kind) {
      AppStateKind.loading => Icons.hourglass_top_rounded,
      AppStateKind.empty => Icons.auto_stories_outlined,
      AppStateKind.filteredEmpty => Icons.filter_alt_off_outlined,
      AppStateKind.error => Icons.error_outline_rounded,
      AppStateKind.offline => Icons.cloud_off_outlined,
      AppStateKind.permissionRequired => Icons.location_searching_rounded,
      AppStateKind.permissionDenied => Icons.location_disabled_outlined,
      AppStateKind.unavailable => Icons.layers_clear_outlined,
      AppStateKind.success => Icons.check_circle_outline_rounded,
    };
  }

  static IconData? _actionIconFor(AppStateKind kind) {
    return switch (kind) {
      AppStateKind.error || AppStateKind.offline => Icons.refresh_rounded,
      AppStateKind.filteredEmpty => Icons.filter_alt_off_rounded,
      AppStateKind.permissionRequired ||
      AppStateKind.permissionDenied => Icons.settings_outlined,
      _ => null,
    };
  }

  static Color _colorFor(AppStateKind kind, AppColorTokens colors) {
    return switch (kind) {
      AppStateKind.error || AppStateKind.permissionDenied => colors.error,
      AppStateKind.offline || AppStateKind.unavailable => colors.warning,
      AppStateKind.success => colors.success,
      _ => colors.primaryActionDark,
    };
  }
}

class AppStateBanner extends StatelessWidget {
  final AppStateKind kind;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppStateBanner({
    super.key,
    required this.kind,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final tone = AppStateView._colorFor(kind, colors);
    return Semantics(
      container: true,
      liveRegion: true,
      label: message,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: tone.withValues(alpha: 0.10),
          borderRadius: AppRadius.borderMd,
          border: Border.all(color: tone.withValues(alpha: 0.38)),
        ),
        child: Row(
          children: [
            Icon(AppStateView._iconFor(kind), color: tone, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: AppTypography.bodySmall(colors.textPrimary),
              ),
            ),
            if (actionLabel != null && onAction != null)
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ),
      ),
    );
  }
}

class AppSkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const AppSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = AppRadius.sm,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: colors.surfaceSoft,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: colors.outlineSoft),
        ),
      ),
    );
  }
}

/// Semantic feedback kinds prevent a successful state propagation from being
/// rendered as a generic green snackbar (or, worse, a celebration emoji).
enum AppFeedbackKind {
  neutral,
  visited,
  wishlist,
  saved,
  planned,
  memoryAdded,
  blocked,
  error,
}

abstract final class AppFeedback {
  static double? Function()? _bottomInsetResolver;

  /// Lets a persistent surface reserve visual space for feedback triggered by
  /// a child route. For example, a POI detail can return to Nearby after a
  /// trash action without its Undo notice landing underneath Nearby's dock.
  static VoidCallback registerBottomInsetResolver(double? Function() resolver) {
    _bottomInsetResolver = resolver;
    return () {
      if (identical(_bottomInsetResolver, resolver)) {
        _bottomInsetResolver = null;
      }
    };
  }

  static Widget progress({
    required String label,
    required double value,
    Color? color,
    Color? backgroundColor,
  }) {
    return Semantics(
      liveRegion: true,
      label: label,
      value: label,
      excludeSemantics: true,
      child: LinearProgressIndicator(
        value: value,
        color: color,
        backgroundColor: backgroundColor,
      ),
    );
  }

  static OverlayEntry? _activeEntry;
  static VoidCallback? _dismissActive;
  static OverlayState? _overlay;
  static bool _activeHasAction = false;

  static void _show(
    BuildContext context, {
    required String message,
    required AppFeedbackKind kind,
    String? detail,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
    double? bottomInset,
  }) {
    final hasAction = actionLabel != null && onAction != null;
    // Undo/Retry must remain available over passive success or informational
    // updates. Passive messages otherwise replace one another with the latest
    // state, so there is always exactly one visible notice.
    if (_activeEntry != null && _activeHasAction && !hasAction) return;
    // `BuildContext.mounted` remains true while an element is deactivated.
    // Async route work can therefore reach this method with a context whose
    // ancestor chain is already unsafe. Prefer the app-owned root Overlay and
    // catch the initial lookup rather than surfacing Flutter's red error veil.
    final cachedOverlay = _overlay;
    OverlayState? overlay = cachedOverlay != null && cachedOverlay.mounted
        ? cachedOverlay
        : null;
    if (overlay == null && context.mounted) {
      try {
        overlay = Overlay.maybeOf(context, rootOverlay: true);
      } on FlutterError {
        return;
      }
    }
    if (overlay == null || !overlay.mounted) return;
    _overlay = overlay;
    final feedbackContext = overlay.context;
    final colors = AppColorTokens.of(feedbackContext);
    _dismissActive?.call();
    late final OverlayEntry entry;
    Timer? dismissalTimer;
    void dismiss() {
      if (_activeEntry != entry) return;
      dismissalTimer?.cancel();
      _activeEntry = null;
      _dismissActive = null;
      _activeHasAction = false;
      entry.remove();
    }

    entry = OverlayEntry(
      builder: (overlayContext) {
        final media = MediaQuery.of(overlayContext);
        final shell = ShellChromeScope.maybeOf(overlayContext);
        final bottom =
            bottomInset ??
            _bottomInsetResolver?.call() ??
            shell?.protectedBottomInset ??
            (media.padding.bottom + AppSpacing.lg);
        return Positioned(
          left: AppSpacing.md,
          right: AppSpacing.md,
          bottom: bottom + AppSpacing.sm,
          child: SafeArea(
            top: false,
            // The resolved anchor already includes the bottom system inset.
            bottom: false,
            child: _AppFeedbackNotice(
              kind: kind,
              title: message,
              detail: detail,
              actionLabel: actionLabel,
              onAction: onAction == null
                  ? null
                  : () {
                      onAction();
                      dismiss();
                    },
              onDismiss: dismiss,
              colors: colors,
            ),
          ),
        );
      },
    );
    _activeEntry = entry;
    _dismissActive = dismiss;
    _activeHasAction = hasAction;
    overlay.insert(entry);
    dismissalTimer = Timer(
      duration ??
          Duration(seconds: actionLabel == null || onAction == null ? 4 : 5),
      dismiss,
    );
  }

  static void showStatus(
    BuildContext context, {
    required AppFeedbackKind kind,
    required String title,
    String? detail,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
    double? bottomInset,
  }) => _show(
    context,
    message: title,
    detail: detail,
    kind: kind,
    actionLabel: actionLabel,
    onAction: onAction,
    duration: duration,
    bottomInset: bottomInset,
  );
}

class _AppFeedbackNotice extends StatelessWidget {
  final AppFeedbackKind kind;
  final String title;
  final String? detail;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDismiss;
  final AppColorTokens colors;

  const _AppFeedbackNotice({
    required this.kind,
    required this.title,
    required this.detail,
    required this.actionLabel,
    required this.onAction,
    required this.onDismiss,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final (icon, accent) = switch (kind) {
      AppFeedbackKind.visited => (Icons.check_circle_rounded, colors.success),
      AppFeedbackKind.wishlist => (Icons.favorite_rounded, colors.wishlist),
      AppFeedbackKind.saved => (
        Icons.bookmark_added_rounded,
        colors.primaryActionDark,
      ),
      AppFeedbackKind.planned => (
        Icons.event_available_rounded,
        colors.planned,
      ),
      AppFeedbackKind.memoryAdded => (
        Icons.auto_stories_rounded,
        colors.accentWarm,
      ),
      AppFeedbackKind.blocked => (Icons.info_outline_rounded, colors.warning),
      AppFeedbackKind.error => (Icons.error_outline_rounded, colors.error),
      AppFeedbackKind.neutral => (
        Icons.info_outline_rounded,
        colors.primaryActionDark,
      ),
    };
    return Semantics(
      container: true,
      liveRegion: true,
      label: detail == null || detail!.isEmpty ? title : '$title. $detail',
      child: Material(
        color: Colors.transparent,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceRaised,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: accent.withValues(alpha: 0.30)),
            boxShadow: AppShadows.raisedPanel,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(icon, color: accent, size: 20),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.bodySmall(
                          colors.textPrimary,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (detail != null && detail!.trim().isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          detail!,
                          style: AppTypography.caption(colors.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
                if (actionLabel != null && onAction != null)
                  TextButton(onPressed: onAction, child: Text(actionLabel!)),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: onDismiss,
                  icon: Icon(
                    Icons.close_rounded,
                    color: colors.textSecondary,
                    size: 19,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
