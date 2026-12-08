import 'dart:math' as math;
import '../../../core/widgets/app_aspect_media.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_design.dart';
import '../../../app/shell_bottom_chrome_metrics.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../l10n/app_localizations.dart';
import '../application/archive_overview_provider.dart';

/// The personal archive root.
///
/// This screen intentionally contains only durable archive surfaces. Ephemeral
/// resurfacing such as On This Day belongs to Home and notifications.
class MemoriesScreen extends ConsumerWidget {
  const MemoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final shellChrome = ShellChromeScope.of(context);
    final overviewState = ref.watch(archiveOverviewProvider);
    final overview = overviewState.value;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DecoratedBox(
        key: const ValueKey('archive-screen-background'),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colors.appBackground, colors.appBackgroundAlt],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: AppContentFrame(
            role: AppContentRole.wide,
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: AppScreenHeader(
                    family: AppScreenHeaderFamily.root,
                    contentRole: AppContentRole.wide,
                    title: l10n.memoriesTitle,
                    trailing: EditorialIconButton(
                      icon: Icons.search_rounded,
                      tooltip: l10n.memoriesSearchTooltip,
                      onPressed: () => context.push('/search'),
                    ),
                  ),
                ),
                if (overview != null && overview.previews.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageHorizontal,
                      AppSpacing.sm,
                      AppSpacing.pageHorizontal,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final ratios = overview.previews
                              .map((p) => p.aspectRatio ?? 16 / 9)
                              .toList();
                          final target =
                              (104 +
                                      (constraints.maxWidth - 430).clamp(
                                            0,
                                            900,
                                          ) *
                                          .04)
                                  .clamp(104.0, 140.0);
                          final height = math.min(
                            target,
                            math.max(
                                  0.0,
                                  constraints.maxWidth -
                                      4 * (ratios.length - 1),
                                ) /
                                ratios.fold<double>(0, (a, b) => a + b),
                          );
                          return Row(
                            children: [
                              for (
                                var index = 0;
                                index < overview.previews.length;
                                index++
                              ) ...[
                                if (index > 0)
                                  const SizedBox(width: AppSpacing.xxs),
                                SizedBox(
                                  width: height * ratios[index],
                                  child: Semantics(
                                    button: true,
                                    label:
                                        overview.previews[index].title
                                                ?.trim()
                                                .isNotEmpty ==
                                            true
                                        ? overview.previews[index].title!
                                        : l10n.quickAddDefaultTitle,
                                    child: Material(
                                      color: colors.surfaceSoft,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.md,
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        key: ValueKey(
                                          'archive-memory-${overview.previews[index].memoryId}',
                                        ),
                                        onTap: () => context.push(
                                          '/memory/${Uri.encodeComponent(overview.previews[index].memoryId)}',
                                        ),
                                        child: ExcludeSemantics(
                                          child: SizedBox(
                                            height: height,
                                            child:
                                                overview
                                                        .previews[index]
                                                        .imagePath ==
                                                    null
                                                ? Center(
                                                    child: Icon(
                                                      Icons
                                                          .auto_stories_outlined,
                                                      color: colors.iconMuted,
                                                    ),
                                                  )
                                                : AppLocalAspectMedia(
                                                    imagePath: overview
                                                        .previews[index]
                                                        .imagePath!,
                                                    knownAspectRatio: overview
                                                        .previews[index]
                                                        .aspectRatio,
                                                    maxHeight: height,
                                                    errorBuilder: (_, _, _) =>
                                                        Center(
                                                          child: Icon(
                                                            Icons
                                                                .photo_outlined,
                                                            color: colors
                                                                .iconMuted,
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
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.pageHorizontal,
                    AppSpacing.headerToContent,
                    AppSpacing.pageHorizontal,
                    shellChrome.protectedBottomInset,
                  ),
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) {
                      final rows = <Widget>[
                        _ArchiveRouteRow(
                          icon: Icons.timeline_rounded,
                          title: l10n.memoriesFeedActionTitle,
                          subtitle: overview == null
                              ? l10n.memoriesFeedActionSubtitle
                              : l10n.archiveMemoryCount(overview.memories),
                          onTap: () => context.push('/feed'),
                        ),
                        _ArchiveRouteRow(
                          icon: Icons.photo_library_rounded,
                          title: l10n.memoriesGalleryActionTitle,
                          subtitle: overview == null
                              ? l10n.memoriesGalleryActionSubtitle
                              : l10n.archivePhotoCount(overview.photos),
                          onTap: () => context.push('/gallery'),
                        ),
                        _ArchiveRouteRow(
                          icon: Icons.luggage_rounded,
                          title: l10n.tripsLabel,
                          subtitle: overview == null
                              ? l10n.tripsLabel
                              : l10n.archiveTripCount(overview.trips),
                          onTap: () => context.push('/trips'),
                        ),
                        _ArchiveRouteRow(
                          icon: Icons.auto_stories_outlined,
                          title: l10n.homeTravelBooksTitle,
                          subtitle: overview == null
                              ? l10n.travelBooksLibrarySubtitle
                              : l10n.archiveBookCount(overview.books),
                          onTap: () => context.push('/travel-books'),
                        ),
                        _ArchiveRouteRow(
                          icon: Icons.insights_rounded,
                          title: l10n.statsTitle,
                          subtitle: l10n.statsOverviewTitle,
                          onTap: () => context.push('/stats'),
                        ),
                      ];
                      if (context.adaptiveCapabilities.usesSideRail &&
                          constraints.crossAxisExtent >= 612) {
                        final columns =
                            ((constraints.crossAxisExtent + 12) / 312).floor();
                        final width =
                            ((constraints.crossAxisExtent -
                                        12 * (columns - 1)) /
                                    columns)
                                .clamp(300.0, 440.0);
                        return SliverToBoxAdapter(
                          child: Wrap(
                            key: const ValueKey('archive-adaptive-cards'),
                            spacing: 12,
                            runSpacing: 12,
                            alignment: WrapAlignment.center,
                            children: [
                              for (final row in rows)
                                SizedBox(
                                  width: width,
                                  child: EditorialCard(
                                    padding: EdgeInsets.zero,
                                    child: row,
                                  ),
                                ),
                            ],
                          ),
                        );
                      }
                      return SliverToBoxAdapter(
                        child: EditorialCard(
                          surfaceRole: AppSurfaceRole.groupedList,
                          elevated: false,
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (
                                var index = 0;
                                index < rows.length;
                                index++
                              ) ...[
                                rows[index],
                                if (index != rows.length - 1)
                                  Divider(
                                    height: 1,
                                    indent: 72,
                                    color: colors.outlineSoft,
                                  ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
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

class _ArchiveRouteRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ArchiveRouteRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 76),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: colors.surfaceSoft,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(icon, color: colors.iconPrimary, size: 22),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: AppTypography.cardTitle(colors.textPrimary),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle,
                        style: AppTypography.bodySmall(colors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(Icons.chevron_right_rounded, color: colors.iconMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
