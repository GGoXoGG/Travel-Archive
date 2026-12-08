import 'home_atmosphere.dart';
import '../../../app/design/app_display_regions.dart';
import '../../../core/widgets/travel_book_spread_shell.dart';
import '../../../core/widgets/app_action_cluster.dart';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/design/app_design.dart';
import '../../../app/shell_bottom_chrome_metrics.dart';
import '../../../core/database/app_database.dart';
import '../../../core/services/memory_feed_service.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/memory_hero.dart';
import '../../../core/widgets/travel_atlas_mini_preview.dart';
import '../../travel_book_v2/application/travel_book_color_utils.dart';
import '../../travel_book_v2/domain/travel_book_editor_state.dart';
import '../../travel_book_v2/domain/travel_book_page_spec.dart';
import '../../travel_book_v2/domain/travel_book_theme.dart';
import '../../travel_book_v2/domain/travel_book_types.dart';
import '../../travel_book_v2/presentation/travel_book_page_preview_card.dart';
import '../domain/home_cards.dart';

class HomeEditorialHeader extends StatelessWidget {
  final String greeting;
  final String subtitle;
  final String searchTooltip;
  final String settingsTooltip;
  final VoidCallback onSearch;
  final VoidCallback onSettings;

  const HomeEditorialHeader({
    super.key,
    required this.greeting,
    required this.subtitle,
    required this.searchTooltip,
    required this.settingsTooltip,
    required this.onSearch,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: AppScreenHeader(
        family: AppScreenHeaderFamily.root,
        contentRole: AppContentRole.wide,
        title: greeting,
        subtitle: subtitle,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            EditorialIconButton(
              icon: Icons.search_rounded,
              tooltip: searchTooltip,
              onPressed: onSearch,
              size: 40,
            ),
            const SizedBox(width: AppSpacing.xs),
            EditorialIconButton(
              icon: Icons.settings_outlined,
              tooltip: settingsTooltip,
              onPressed: onSettings,
              size: 40,
            ),
          ],
        ),
      ),
    );
  }
}

class HomeHeroMemoryCard extends StatelessWidget {
  final FeedMemory? memory;
  final String badgeLabel;
  final String viewLabel;
  final String emptyTitle;
  final String emptySubtitle;
  final String emptyCtaLabel;
  final String localeName;
  final VoidCallback? onMemoryTap;
  final VoidCallback onEmptyCta;

  const HomeHeroMemoryCard({
    super.key,
    required this.memory,
    required this.badgeLabel,
    required this.viewLabel,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.emptyCtaLabel,
    required this.localeName,
    required this.onMemoryTap,
    required this.onEmptyCta,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final current = memory;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (current == null) {
            final copy = _HeroEmptyState(
              title: emptyTitle,
              subtitle: emptySubtitle,
              ctaLabel: emptyCtaLabel,
              onPressed: onEmptyCta,
            );
            const art = _HomeEmptyMemoryArtwork();
            return Material(
              key: const Key('home-hero-material-surface'),
              clipBehavior: Clip.antiAlias,
              color: colors.surfaceRaised,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                side: BorderSide(color: colors.outlineSoft),
              ),
              child: HomeAtmosphere(
                cool: true,
                child: Padding(
                  key: const Key('home-hero-memory-card'),
                  padding: const EdgeInsets.all(16),
                  child: constraints.maxWidth >= 560
                      ? Row(
                          children: [
                            Expanded(child: copy),
                            const SizedBox(width: 16),
                            const Expanded(child: art),
                          ],
                        )
                      : Column(children: [art, copy]),
                ),
              ),
            );
          }
          final textScale = MediaQuery.textScalerOf(context).scale(1);
          final compactLandscape = context.isCompactLandscape;
          final baseHeight = compactLandscape
              ? (MediaQuery.sizeOf(context).height * 0.60).clamp(204.0, 240.0)
              : context.adaptiveCapabilities.supportsGeneralTwoPane
              ? (constraints.maxWidth / 1.45).clamp(304.0, 520.0)
              : (constraints.maxWidth * 0.84).clamp(258.0, 304.0);
          final height = compactLandscape
              ? baseHeight + math.max(0, textScale - 1.3) * 120
              : baseHeight + math.max(0, textScale - 1.3) * 400;

          return PressableScale(
            enabled: true,
            pressedScale: 0.985,
            child: GestureDetector(
              onTap: onMemoryTap,
              child: SizedBox(
                key: const Key('home-hero-memory-card'),
                height: height,
                child: Material(
                  key: const Key('home-hero-material-surface'),
                  color: colors.surfaceRaised,
                  elevation: 1,
                  shadowColor: colors.primaryInk.withValues(alpha: 0.18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    side: BorderSide(color: colors.outlineSoft),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag: memoryCoverHeroTag(
                          current.id,
                          origin: homeHeroMemoryOrigin,
                        ),
                        createRectTween: memoryCoverRectTween,
                        flightShuttleBuilder: memoryCoverFlightShuttleBuilder,
                        transitionOnUserGestures: true,
                        child: _HeroImage(memory: current, colors: colors),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.02),
                              Colors.black.withValues(alpha: 0.08),
                              Colors.black.withValues(alpha: 0.78),
                            ],
                            stops: const [0, 0.42, 1],
                          ),
                        ),
                      ),
                      _HeroMemoryContent(
                        memory: current,
                        badgeLabel: badgeLabel,
                        viewLabel: viewLabel,
                        localeName: localeName,
                        fallbackTitle: emptyTitle,
                        onPressed: onMemoryTap,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class HomeSmartCardsRow extends StatelessWidget {
  final HomeInsightCardData insight;
  final HomeSuggestionCardData suggestion;
  final VoidCallback onInsightTap;
  final VoidCallback onSuggestionTap;

  const HomeSmartCardsRow({
    super.key,
    required this.insight,
    required this.suggestion,
    required this.onInsightTap,
    required this.onSuggestionTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final stackCards = textScale > 1.3 || constraints.maxWidth < 360;
        final cards = [
          _HomeInsightCard(data: insight, onTap: onInsightTap),
          _HomeSuggestionCard(data: suggestion, onTap: onSuggestionTap),
        ];
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: stackCards
              ? Column(
                  children: [
                    cards.first,
                    const SizedBox(height: AppSpacing.sm),
                    cards.last,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: cards.first),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: cards.last),
                  ],
                ),
        );
      },
    );
  }
}

class HomeAtlasCard extends StatelessWidget {
  final String ctaLabel;
  final String shareLabel;
  final String countriesLabel;
  final String destinationsLabel;
  final String placesLabel;
  final String exploredLabel;
  final int countriesCount;
  final int destinationsCount;
  final int placesCount;
  final int exploredPercent;
  final List<Country> countries;
  final VoidCallback onTap;
  final VoidCallback? onShare;

  const HomeAtlasCard({
    super.key,
    required this.ctaLabel,
    this.shareLabel = '',
    required this.countriesLabel,
    required this.destinationsLabel,
    required this.placesLabel,
    required this.exploredLabel,
    required this.countriesCount,
    required this.destinationsCount,
    required this.placesCount,
    required this.exploredPercent,
    required this.countries,
    required this.onTap,
    this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final compactLandscape = context.isCompactLandscape;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: PressableScale(
        pressedScale: 0.985,
        child: GestureDetector(
          onTap: onTap,
          child: SizedBox(
            key: const Key('home-atlas-card'),
            // Keep Home's atlas as a compact, glanceable destination. The
            // full map belongs one tap away, while this card keeps enough map
            // visible to make the four progress figures feel grounded.
            height: compactLandscape
                ? 220 + math.max(0, textScale - 1) * 95
                : 266 + math.max(0, textScale - 1) * 160,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF111B25),
                  boxShadow: AppShadows.raisedPanel,
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: TravelAtlasMiniPreview(
                        countries: countries,
                        tone: TravelAtlasPreviewTone.dark,
                        showVisitedMarkers: false,
                      ),
                    ),
                    Positioned(
                      left: AppSpacing.md,
                      right: AppSpacing.md,
                      // Actions belong to the bottom edge of this compact
                      // destination card; the metrics naturally sit above.
                      bottom: 0,
                      child: _AtlasControlPanel(
                        countriesCount: countriesCount,
                        destinationsCount: destinationsCount,
                        placesCount: placesCount,
                        exploredPercent: exploredPercent,
                        countriesLabel: countriesLabel,
                        destinationsLabel: destinationsLabel,
                        placesLabel: placesLabel,
                        exploredLabel: exploredLabel,
                        ctaLabel: ctaLabel,
                        shareLabel: shareLabel,
                        onOpen: onTap,
                        onShare: onShare,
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

/// Keeps the information layer deliberately separate from the atlas itself.
/// The map is an orientation surface; counts and actions are the only controls
/// that need to compete with it on the Home screen.
const _atlasForeground = Color(0xFFF8F5EE);

class _AtlasControlPanel extends StatelessWidget {
  final int countriesCount;
  final int destinationsCount;
  final int placesCount;
  final int exploredPercent;
  final String countriesLabel;
  final String destinationsLabel;
  final String placesLabel;
  final String exploredLabel;
  final String ctaLabel;
  final String shareLabel;
  final VoidCallback onOpen;
  final VoidCallback? onShare;

  const _AtlasControlPanel({
    required this.countriesCount,
    required this.destinationsCount,
    required this.placesCount,
    required this.exploredPercent,
    required this.countriesLabel,
    required this.destinationsLabel,
    required this.placesLabel,
    required this.exploredLabel,
    required this.ctaLabel,
    required this.shareLabel,
    required this.onOpen,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final metrics = [
      _AtlasMetric(value: countriesCount.toString(), label: countriesLabel),
      _AtlasMetric(
        value: destinationsCount.toString(),
        label: destinationsLabel,
      ),
      _AtlasMetric(value: placesCount.toString(), label: placesLabel),
      _AtlasMetric(value: '%$exploredPercent', label: exploredLabel),
    ];
    final hasShare = onShare != null && shareLabel.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final usesAccessibleStack =
                  MediaQuery.textScalerOf(context).scale(1) >= 1.45;
              if (usesAccessibleStack) {
                final columnWidth = (constraints.maxWidth - AppSpacing.md) / 2;
                return Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final metric in metrics)
                      SizedBox(width: columnWidth, child: metric),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var index = 0; index < metrics.length; index++)
                    Expanded(
                      child: _AtlasMetric(
                        value: [
                          countriesCount.toString(),
                          destinationsCount.toString(),
                          placesCount.toString(),
                          '%$exploredPercent',
                        ][index],
                        label: [
                          countriesLabel,
                          destinationsLabel,
                          placesLabel,
                          exploredLabel,
                        ][index],
                        compact: true,
                        showLeadingDivider: index > 0,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: _AtlasActionButton(
                  label: ctaLabel,
                  icon: Icons.public_rounded,
                  onPressed: onOpen,
                ),
              ),
              if (hasShare) const SizedBox(width: AppSpacing.xs),
              if (hasShare)
                Expanded(
                  child: _AtlasActionButton(
                    label: shareLabel,
                    icon: Icons.ios_share_rounded,
                    onPressed: onShare,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AtlasActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  const _AtlasActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    // This surface is intentionally dark in both app themes. Theme
    // foreground tokens can be dark in dark mode, so it needs a fixed,
    // contrast-safe foreground instead.
    const foreground = _atlasForeground;
    return Semantics(
      button: true,
      label: label,
      child: PressableScale(
        enabled: onPressed != null,
        pressedScale: 0.975,
        child: SizedBox(
          height: 48,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Tooltip(
                message: label,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: foreground, size: 18),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.buttonLabel(
                          foreground,
                        ).copyWith(fontSize: 13),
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

class HomeRecentMemoriesStrip extends StatelessWidget {
  final List<FeedMemory> memories;
  final String title;
  final String actionLabel;
  final String emptyTitle;
  final String emptySubtitle;
  final String localeName;
  final VoidCallback onViewAll;
  final ValueChanged<FeedMemory> onMemoryTap;

  const HomeRecentMemoriesStrip({
    super.key,
    required this.memories,
    required this.title,
    required this.actionLabel,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.localeName,
    required this.onViewAll,
    required this.onMemoryTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1);
                final stackHeader =
                    textScale > 1.3 || constraints.maxWidth < 340;
                final titleWidget = Text(
                  title,
                  style: AppTypography.sectionTitle(
                    colors.textPrimary,
                  ).copyWith(fontSize: 20),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                );
                final actionWidget = TextButton(
                  onPressed: onViewAll,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.textSecondary,
                    textStyle: AppTypography.caption(colors.textSecondary),
                  ),
                  child: Text(
                    actionLabel,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
                if (stackHeader) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      titleWidget,
                      const SizedBox(height: AppSpacing.xxs),
                      actionWidget,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: titleWidget),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: actionWidget,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (memories.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: PressableScale(
                key: const Key('home-recent-memories-empty-pressable'),
                pressedScale: 0.965,
                pressedOpacity: 0.96,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onViewAll,
                  child: EditorialCard(
                    elevated: false,
                    backgroundColor: colors.surfaceRaised,
                    child: Row(
                      children: [
                        Icon(
                          Icons.photo_camera_outlined,
                          color: colors.iconMuted,
                          size: 30,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                emptyTitle,
                                style: AppTypography.cardTitle(
                                  colors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                emptySubtitle,
                                style: AppTypography.bodySmall(
                                  colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height:
                  132 +
                  math.max(0, MediaQuery.textScalerOf(context).scale(1) - 1) *
                      64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                itemCount: memories.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final memory = memories[index];
                  return _RecentMemoryVisualCard(
                    memory: memory,
                    localeName: localeName,
                    fallbackTitle: emptyTitle,
                    onTap: () => onMemoryTap(memory),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class HomeTravelBookCallout extends StatelessWidget {
  final TravelBookProject? project;
  final TravelBookPage? page;

  /// Second consecutive interior page for landscape spread previews.
  final TravelBookPage? secondPage;
  final int pageCount;
  final bool isLoading;
  final String sectionTitle;
  final String emptyTitle;
  final String emptySubtitle;
  final String loadingLabel;
  final String openBookLabel;
  final String allBooksLabel;
  final String createBookLabel;
  final String Function(int count) pageCountLabel;
  final VoidCallback? onOpenBook;
  final VoidCallback onOpenAllBooks;
  final VoidCallback onCreateBook;

  const HomeTravelBookCallout({
    super.key,
    required this.project,
    required this.page,
    this.secondPage,
    required this.pageCount,
    required this.isLoading,
    required this.sectionTitle,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.loadingLabel,
    required this.openBookLabel,
    required this.allBooksLabel,
    required this.createBookLabel,
    required this.pageCountLabel,
    required this.onOpenBook,
    required this.onOpenAllBooks,
    required this.onCreateBook,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final hasProject = project != null;
    final isEmpty = !hasProject && !isLoading;
    final title = hasProject
        ? project!.title
        : (isLoading ? loadingLabel : emptyTitle);
    final subtitle = hasProject
        ? _projectSubtitle(project!)
        : (isLoading ? '' : emptySubtitle);
    final primaryLabel = hasProject ? openBookLabel : createBookLabel;
    final primaryAction = hasProject ? onOpenBook : onCreateBook;
    return LayoutBuilder(
      builder: (context, local) {
        final useLandscapeStage =
            hasProject &&
            TravelBookSpreadShell.fits(
              width: local.maxWidth - AppSpacing.lg * 2,
              height: math.min(
                local.maxHeight,
                MediaQuery.sizeOf(context).height * .60,
              ),
            );

        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: PressableScale(
            key: const Key('home-travel-book-pressable'),
            enabled: !isLoading,
            pressedScale: 0.975,
            pressedOpacity: 0.97,
            child: useLandscapeStage
                ? _TravelBookCalloutSurface(
                    colors: colors,
                    child: _TravelBookLandscapeSpreadLayout(
                      project: project,
                      page: page,
                      secondPage: secondPage,
                      isLoading: isLoading,
                      sectionTitle: sectionTitle,
                      title: title,
                      subtitle: subtitle,
                      metadata: hasProject ? pageCountLabel(pageCount) : null,
                      primaryLabel: primaryLabel,
                      primaryAction: primaryAction,
                      allBooksLabel: allBooksLabel,
                      onAllBooks: onOpenAllBooks,
                    ),
                  )
                : _TravelBookCalloutSurface(
                    colors: colors,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final useStackedActions = textScale > 1.3;
                          final actions = _TravelBookCalloutActions(
                            primaryLabel: primaryLabel,
                            primaryAction: isLoading ? null : primaryAction,
                            allBooksLabel: allBooksLabel,
                            onAllBooks: onOpenAllBooks,
                            stacked: useStackedActions,
                          );

                          if (constraints.maxWidth >= 560) {
                            return Row(
                              key: const Key('home-travel-book-landscape'),
                              children: [
                                SizedBox(
                                  width: constraints.maxWidth * 0.30,
                                  child: isEmpty
                                      ? const Center(child: HomeBookObject())
                                      : FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: _TravelBookPageStack(
                                            project: project,
                                            page: page,
                                            isLoading: isLoading,
                                          ),
                                        ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        sectionTitle,
                                        style: AppTypography.sectionTitle(
                                          colors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      _TravelBookCalloutCopy(
                                        title: title,
                                        subtitle: subtitle,
                                        metadata: hasProject
                                            ? pageCountLabel(pageCount)
                                            : null,
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      actions,
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  sectionTitle,
                                  key: const Key(
                                    'home-travel-book-section-title',
                                  ),
                                  style: AppTypography.sectionTitle(
                                    colors.textPrimary,
                                  ).copyWith(fontSize: 24),
                                ),
                              ),
                              SizedBox(
                                height: isEmpty
                                    ? AppSpacing.md
                                    : AppSpacing.xxs,
                              ),
                              if (isEmpty)
                                _TravelBookEmptyState(
                                  title: title,
                                  subtitle: subtitle,
                                )
                              else
                                _TravelBookFeaturedPreview(
                                  project: project,
                                  page: page,
                                  secondPage: null,
                                  isLoading: isLoading,
                                  title: title,
                                  subtitle: subtitle,
                                  metadata: hasProject
                                      ? pageCountLabel(pageCount)
                                      : null,
                                  forceVertical: useStackedActions,
                                ),
                              SizedBox(
                                height: hasProject
                                    ? AppSpacing.sm
                                    : AppSpacing.md,
                              ),
                              actions,
                            ],
                          );
                        },
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }

  static String _projectSubtitle(TravelBookProject project) {
    final subtitle = project.subtitle?.trim();
    return subtitle ?? '';
  }
}

class _TravelBookCalloutSurface extends StatelessWidget {
  final AppColorTokens colors;
  final Widget child;

  const _TravelBookCalloutSurface({required this.colors, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const Key('home-travel-book-card'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xxl),
        border: Border.all(color: colors.outlineSoft),
        boxShadow: AppShadows.softCard,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xxl),
        child: HomeAtmosphere(child: child),
      ),
    );
  }
}

/// Copy and actions have their own column; the book is sized from its pages.
/// Large accessibility text can grow the card instead of covering the book.
class _TravelBookLandscapeSpreadLayout extends StatelessWidget {
  final TravelBookProject? project;
  final TravelBookPage? page;
  final TravelBookPage? secondPage;
  final bool isLoading;
  final String sectionTitle;
  final String title;
  final String subtitle;
  final String? metadata;
  final String primaryLabel;
  final VoidCallback? primaryAction;
  final String allBooksLabel;
  final VoidCallback onAllBooks;

  const _TravelBookLandscapeSpreadLayout({
    required this.project,
    required this.page,
    required this.secondPage,
    required this.isLoading,
    required this.sectionTitle,
    required this.title,
    required this.subtitle,
    required this.metadata,
    required this.primaryLabel,
    required this.primaryAction,
    required this.allBooksLabel,
    required this.onAllBooks,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final media = MediaQuery.of(context);
    final chrome = ShellChromeScope.of(context);
    final availableHeight =
        media.size.height -
        media.viewPadding.top -
        chrome.protectedBottomInset -
        AppSpacing.xl;
    final stageHeight = availableHeight.clamp(200.0, 272.0);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final copyWidth = (constraints.maxWidth * 0.29).clamp(176.0, 260.0);
          final buttonStyle = FilledButton.styleFrom(
            backgroundColor: colors.primaryActionDark,
            foregroundColor: colors.primaryActionForeground,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          );
          if (!context.adaptiveCapabilities.isShortWindow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sectionTitle,
                  key: const Key('home-travel-book-section-title'),
                  style: AppTypography.sectionTitle(colors.textPrimary),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: (constraints.maxWidth / 2.88).clamp(180.0, 320.0),
                  child: _TravelBookPageSpreadOverlay(
                    project: project,
                    page: page,
                    secondPage: secondPage,
                    isLoading: isLoading,
                  ),
                ),
                const SizedBox(height: 12),
                _TravelBookCalloutCopy(
                  title: title,
                  subtitle: subtitle,
                  metadata: metadata,
                ),
                const SizedBox(height: 12),
                _TravelBookCalloutActions(
                  primaryLabel: primaryLabel,
                  primaryAction: primaryAction,
                  allBooksLabel: allBooksLabel,
                  onAllBooks: onAllBooks,
                  stacked: false,
                ),
              ],
            );
          }
          return Row(
            key: const Key('home-travel-book-landscape'),
            children: [
              SizedBox(
                key: const Key('home-travel-book-landscape-copy'),
                width: copyWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        sectionTitle,
                        key: const Key('home-travel-book-section-title'),
                        style: AppTypography.sectionTitle(colors.textPrimary)
                            .copyWith(
                              fontSize: 20,
                              height: 1.12,
                              letterSpacing: -0.5,
                            ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      key: const Key('home-travel-book-project-title'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardTitle(
                        colors.textPrimary,
                      ).copyWith(fontSize: 16, height: 1.2),
                    ),
                    if (metadata != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        metadata!,
                        style: AppTypography.caption(
                          colors.textSecondary,
                        ).copyWith(fontSize: 12, height: 1.2),
                      ),
                    ],
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: isLoading ? null : primaryAction,
                        style: buttonStyle,
                        icon: const Icon(Icons.auto_stories_rounded, size: 18),
                        label: Text(primaryLabel, textAlign: TextAlign.center),
                      ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: onAllBooks,
                        style: TextButton.styleFrom(
                          foregroundColor: colors.textPrimary,
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                        ),
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                        label: Text(allBooksLabel, textAlign: TextAlign.center),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SizedBox(
                  height: stageHeight - 32,
                  child: _TravelBookPageSpreadOverlay(
                    project: project,
                    page: page,
                    secondPage: secondPage,
                    isLoading: isLoading,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TravelBookPageSpreadOverlay extends StatelessWidget {
  final TravelBookProject? project;
  final TravelBookPage? page;
  final TravelBookPage? secondPage;
  final bool isLoading;

  const _TravelBookPageSpreadOverlay({
    required this.project,
    required this.page,
    required this.secondPage,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final project = this.project;
    final firstSpec = _tryParseBookPage(page?.specJson);
    final secondSpec = _tryParseBookPage(secondPage?.specJson);
    final colors = AppColorTokens.of(context);

    Widget preview(TravelBookPageSpec? spec, TravelBookPage? sourcePage) {
      if (project == null || spec == null || sourcePage == null) {
        return _TravelBookPageFallback(colors: colors, isLoading: isLoading);
      }
      return TravelBookPagePreviewCard(
        key: ValueKey('home-travel-book-page-preview-${sourcePage.id}'),
        spec: spec,
        theme: _themeForHomeProject(project),
        localeTag: project.localeTag,
        compact: true,
        bookStyle: true,
        aspectRatio: _pageAspectRatio(project),
      );
    }

    return SizedBox(
      key: const Key('home-travel-book-featured-preview'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final ratio = _pageAspectRatio(project);
            final width = math.min(
              constraints.maxWidth,
              math.max(0.0, constraints.maxHeight - 21) * (ratio * 2) + 19,
            );
            return Center(
              child: SizedBox(
                width: width,
                child: HomeBookBinding(
                  spread: true,
                  child: AspectRatio(
                    aspectRatio: ratio * 2,
                    child: Row(
                      children: [
                        Expanded(child: preview(firstSpec, page)),
                        Expanded(
                          child: secondPage == null
                              ? const ColoredBox(
                                  key: Key('travel-book-blank-page'),
                                  color: Color(0xfff5f0e4),
                                  child: SizedBox.expand(),
                                )
                              : preview(secondSpec, secondPage),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The zero-state is a real book scene with live localized copy above it.
class _TravelBookEmptyState extends StatelessWidget {
  final String title;
  final String subtitle;

  const _TravelBookEmptyState({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const art = HomeBookObject();
        final colors = AppColorTokens.of(context);
        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              key: const Key('home-travel-book-empty-title'),
              style: AppTypography.cardTitle(colors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              key: const Key('home-travel-book-empty-subtitle'),
              style: AppTypography.bodySmall(colors.textSecondary),
            ),
          ],
        );
        return Padding(
          key: const Key('home-travel-book-empty-state'),
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: constraints.maxWidth >= 520
              ? Row(
                  children: [
                    art,
                    const SizedBox(width: 24),
                    Expanded(child: copy),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: art),
                    copy,
                  ],
                ),
        );
      },
    );
  }
}

class _TravelBookFeaturedPreview extends StatelessWidget {
  final TravelBookProject? project;
  final TravelBookPage? page;
  final TravelBookPage? secondPage;
  final bool isLoading;
  final String title;
  final String subtitle;
  final String? metadata;
  final bool forceVertical;

  const _TravelBookFeaturedPreview({
    required this.project,
    required this.page,
    this.secondPage,
    required this.isLoading,
    required this.title,
    required this.subtitle,
    required this.metadata,
    required this.forceVertical,
  });

  @override
  Widget build(BuildContext context) {
    final artwork = _TravelBookPageStack(
      project: project,
      page: page,
      secondPage: secondPage,
      isLoading: isLoading,
      emphasized: true,
    );
    final copy = _TravelBookCalloutCopy(
      title: title,
      subtitle: subtitle,
      metadata: metadata,
      prominent: true,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // On narrow phones, letting the cover take its own full row creates a
        // much more legible artifact than shrinking it back into a thumbnail.
        final useVertical = forceVertical || constraints.maxWidth < 620;
        if (useVertical) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(alignment: Alignment.center, child: artwork),
              const SizedBox(height: AppSpacing.sm),
              copy,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            artwork,
            const SizedBox(width: AppSpacing.lg),
            Expanded(child: copy),
          ],
        );
      },
    );
  }
}

class _TravelBookCalloutCopy extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? metadata;
  final bool prominent;

  const _TravelBookCalloutCopy({
    required this.title,
    required this.subtitle,
    required this.metadata,
    this.prominent = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          key: const Key('home-travel-book-project-title'),
          style: AppTypography.cardTitle(
            colors.textPrimary,
          ).copyWith(fontSize: prominent ? 20 : 18, height: 1.16),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppTypography.bodySmall(colors.textSecondary),
            maxLines: prominent ? 3 : 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        if (metadata != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            metadata!,
            style: AppTypography.caption(
              colors.textPrimary,
            ).copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ],
    );
  }
}

class _TravelBookCalloutActions extends StatelessWidget {
  final String primaryLabel;
  final VoidCallback? primaryAction;
  final String allBooksLabel;
  final VoidCallback onAllBooks;
  final bool stacked;

  const _TravelBookCalloutActions({
    required this.primaryLabel,
    required this.primaryAction,
    required this.allBooksLabel,
    required this.onAllBooks,
    required this.stacked,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final primary = Semantics(
      button: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: FilledButton.icon(
          onPressed: primaryAction,
          style: FilledButton.styleFrom(
            backgroundColor: colors.primaryActionDark,
            foregroundColor: colors.primaryActionForeground,
            disabledBackgroundColor: colors.disabledSurface,
            disabledForegroundColor: colors.disabledForeground,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
          ),
          icon: const Icon(Icons.auto_stories_rounded, size: 18),
          label: Text(primaryLabel, textAlign: TextAlign.center),
        ),
      ),
    );
    final allBooks = Semantics(
      button: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: TextButton.icon(
          onPressed: onAllBooks,
          style: TextButton.styleFrom(
            foregroundColor: colors.primaryActionDark,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
          ),
          iconAlignment: IconAlignment.end,
          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
          label: Text(allBooksLabel, textAlign: TextAlign.center),
        ),
      ),
    );

    return AppActionCluster(stack: stacked, children: [primary, allBooks]);
  }
}

class _TravelBookPageStack extends StatelessWidget {
  final TravelBookProject? project;
  final TravelBookPage? page;
  final TravelBookPage? secondPage;
  final bool isLoading;
  final bool emphasized;

  const _TravelBookPageStack({
    required this.project,
    required this.page,
    this.secondPage,
    required this.isLoading,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final spec = _tryParseBookPage(page?.specJson);
    final current = project;
    final paper = spec != null && current != null
        ? TravelBookPagePreviewCard(
            key: ValueKey('home-travel-book-page-preview-${page!.id}'),
            spec: spec,
            theme: _themeForHomeProject(current),
            localeTag: current.localeTag,
            compact: true,
            bookStyle: true,
            aspectRatio: _pageAspectRatio(current),
          )
        : _TravelBookPageFallback(
            colors: AppColorTokens.of(context),
            isLoading: isLoading,
          );
    return Semantics(
      image: true,
      label: current?.title,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final limit = emphasized ? 340.0 : 140.0;
          final width = math.min(
            constraints.maxWidth.isFinite ? constraints.maxWidth : limit,
            limit,
          );
          return SizedBox(
            key: emphasized
                ? const Key('home-travel-book-featured-preview')
                : null,
            width: width,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              child: HomeBookBinding(
                child: AspectRatio(
                  aspectRatio: _pageAspectRatio(current),
                  child: paper,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TravelBookPageFallback extends StatelessWidget {
  final AppColorTokens colors;
  final bool isLoading;

  const _TravelBookPageFallback({
    required this.colors,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryActionForeground,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: colors.outlineSoft),
      ),
      child: isLoading
          ? Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: colors.primaryActionDark,
                ),
              ),
            )
          : _TravelBookMotif(colors: colors),
    );
  }
}

TravelBookPageSpec? _tryParseBookPage(String? source) {
  if (source == null || source.trim().isEmpty) return null;
  try {
    return TravelBookPageSpec.fromJsonString(source);
  } on FormatException {
    return null;
  } on ArgumentError {
    return null;
  }
}

double _pageAspectRatio(TravelBookProject? project) {
  return TravelBookFormatId.polarstepsLandscape297x210.pageAspectRatio;
}

TravelBookThemePack _themeForHomeProject(TravelBookProject project) {
  final themeId = TravelBookThemeId.values.firstWhere(
    (value) => value.name == project.themeId,
    orElse: () => TravelBookThemeId.modernMagazine,
  );
  final formatId = TravelBookFormatId.values.firstWhere(
    (value) => value.name == project.formatId,
    orElse: () => TravelBookFormatId.polarstepsLandscape297x210,
  );
  final colorId = TravelBookThemeColorId.values.firstWhere(
    (value) => value.name == project.themeColorId,
    orElse: () => TravelBookThemeColorId.oceanBlue,
  );
  final base = resolveTravelBookThemePack(
    baseThemeId: themeId,
    formatId: formatId,
    themeColorId: colorId,
  );
  try {
    final source = project.editorStateJson;
    if (source == null || source.trim().isEmpty) return base;
    final settings = TravelBookEditorState.fromJsonString(source).settings;
    return withTravelBookPageColors(
      base,
      pageBackgroundColorHex: settings.pageBackgroundColorHex,
      textColorHex: settings.textColorHex,
      allowLowContrastText: settings.allowLowContrastText,
    );
  } on Object {
    return base;
  }
}

class HomeDraftCompactCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const HomeDraftCompactCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      child: EditorialCard(
        onTap: onTap,
        elevated: false,
        backgroundColor: colors.surfaceGlassLike,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        radius: AppRadius.lg,
        child: Row(
          children: [
            Icon(Icons.edit_note_rounded, color: colors.accentWarm, size: 22),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.buttonLabel(colors.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.caption(colors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_rounded,
              color: colors.iconMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class HomeEditorialSkeleton extends StatelessWidget {
  const HomeEditorialSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      child: Column(
        children: [
          _SkeletonBlock(height: 308, colors: colors),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(child: _SkeletonBlock(height: 150, colors: colors)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: _SkeletonBlock(height: 150, colors: colors)),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _SkeletonBlock(height: 132, colors: colors),
          const SizedBox(height: AppSpacing.lg),
          _SkeletonBlock(height: 242, colors: colors),
          const SizedBox(height: AppSpacing.lg),
          _SkeletonBlock(height: 116, colors: colors),
        ],
      ),
    );
  }
}

class _HeroImage extends StatelessWidget {
  final FeedMemory memory;
  final AppColorTokens colors;

  const _HeroImage({required this.memory, required this.colors});

  @override
  Widget build(BuildContext context) {
    final path = memory.firstPhotoPath ?? memory.firstThumbnailPath;
    if (!memory.hasPhoto || path == null || path.isEmpty) {
      return CustomPaint(painter: _HomeHeroBackdropPainter(colors));
    }

    return Image.file(
      File(path),
      fit: BoxFit.cover,
      cacheWidth: 900,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) =>
          CustomPaint(painter: _HomeHeroBackdropPainter(colors)),
    );
  }
}

class _HeroMemoryContent extends StatelessWidget {
  final FeedMemory memory;
  final String badgeLabel;
  final String viewLabel;
  final String localeName;
  final String fallbackTitle;
  final VoidCallback? onPressed;

  const _HeroMemoryContent({
    required this.memory,
    required this.badgeLabel,
    required this.viewLabel,
    required this.localeName,
    required this.fallbackTitle,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    const mediaForeground = AppContentContrastColors.mediaForeground;
    const mediaForegroundMuted = AppContentContrastColors.mediaForegroundMuted;
    final location = memory.locationString.trim();
    final stackFooter = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    final locationWidget = Row(
      children: [
        Icon(Icons.location_on_outlined, size: 17, color: mediaForegroundMuted),
        const SizedBox(width: AppSpacing.xxs),
        Expanded(
          child: Text(
            location,
            style: AppTypography.caption(mediaForegroundMuted),
            maxLines: stackFooter ? 2 : 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
    final actionWidget = TextButton(
      key: const ValueKey('home-hero-view-memory-action'),
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppContentContrastColors.mediaActionForeground,
        backgroundColor: AppContentContrastColors.mediaActionBackground,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        textStyle: AppTypography.buttonLabel(
          AppContentContrastColors.mediaActionForeground,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              viewLabel,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const Icon(Icons.arrow_forward_rounded, size: 18),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: AlignmentDirectional.topStart,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceGlassLike.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: colors.primaryActionForeground.withValues(alpha: 0.28),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  badgeLabel,
                  style: AppTypography.caption(
                    colors.primaryInk,
                  ).copyWith(fontWeight: FontWeight.w700),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          const Spacer(),
          Text(
            memory.formattedDate(localeName),
            style: AppTypography.caption(
              mediaForegroundMuted,
            ).copyWith(fontSize: 13),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            memory.displayTitleOr(fallbackTitle),
            style: AppTypography.editorialPageTitle(
              mediaForeground,
            ).copyWith(fontSize: 28, shadows: _textShadows),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.md),
          if (stackFooter)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (location.isNotEmpty) locationWidget,
                if (location.isNotEmpty) const SizedBox(height: AppSpacing.sm),
                SizedBox(width: double.infinity, child: actionWidget),
              ],
            )
          else
            Row(
              children: [
                if (location.isNotEmpty)
                  Expanded(child: locationWidget)
                else
                  const Spacer(),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: actionWidget,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _HeroEmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final String ctaLabel;
  final VoidCallback onPressed;

  const _HeroEmptyState({
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.editorialPageTitle(
              colors.textPrimary,
            ).copyWith(fontSize: 28, height: 1.04),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            style: AppTypography.bodySmall(
              colors.textSecondary,
            ).copyWith(height: 1.28),
          ),
          const SizedBox(height: AppSpacing.md),
          EditorialPrimaryButton(
            label: ctaLabel,
            icon: Icons.arrow_forward_rounded,
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}

/// A full-card visual story for the first memory. Text and actions stay as
/// live widgets above it so localization and accessibility remain intact.
class _HomeEmptyMemoryArtwork extends StatelessWidget {
  const _HomeEmptyMemoryArtwork();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: AspectRatio(
          aspectRatio: 768 / 360,
          child: Image.asset(
            'assets/home/cards/empty_hero.png',
            key: const ValueKey('home-empty-memory-artwork'),
            fit: BoxFit.contain,
            cacheWidth: 1024,
            filterQuality: FilterQuality.high,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

class _HomeInsightCard extends StatelessWidget {
  final HomeInsightCardData data;
  final VoidCallback onTap;

  const _HomeInsightCard({required this.data, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final icon = switch (data.kind) {
      HomeInsightKind.thisMonth => Icons.calendar_month_outlined,
      HomeInsightKind.topDestination => Icons.travel_explore_outlined,
      HomeInsightKind.worldProgress => Icons.public_rounded,
    };
    final accent = switch (data.kind) {
      HomeInsightKind.thisMonth => colors.success,
      HomeInsightKind.topDestination => colors.planned,
      HomeInsightKind.worldProgress => colors.accentWarm,
    };

    return _HomeSmartCardSurface(
      accent: accent,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    data.title,
                    style: AppTypography.caption(
                      colors.textPrimary,
                    ).copyWith(fontSize: 13, fontWeight: FontWeight.w800),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                _MiniIconBadge(icon: icon, accent: accent),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                if (int.tryParse(data.primaryValue) case final value?)
                  AnimatedCountText(
                    value: value.toDouble(),
                    duration: AppMotion.progress,
                    curve: AppMotion.progressCurve,
                    style: AppTypography.statNumber(
                      colors.textPrimary,
                    ).copyWith(fontSize: 34, height: 0.96),
                  )
                else
                  Flexible(
                    child: Text(
                      data.primaryValue,
                      style: AppTypography.cardTitle(
                        colors.textPrimary,
                      ).copyWith(fontSize: 25, height: 1),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                if (data.primaryUnit != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      data.primaryUnit!,
                      style: AppTypography.bodySmall(
                        colors.textSecondary,
                      ).copyWith(fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              data.subtitle,
              style: AppTypography.caption(colors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: _InsightVisual(data: data, accent: accent),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeSuggestionCard extends StatelessWidget {
  final HomeSuggestionCardData data;
  final VoidCallback onTap;

  const _HomeSuggestionCard({required this.data, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final icon = switch (data.kind) {
      HomeSuggestionKind.draft => Icons.check_circle_outline_rounded,
      HomeSuggestionKind.lastPlace => Icons.place_outlined,
      HomeSuggestionKind.onThisDay => Icons.history_rounded,
      HomeSuggestionKind.travelBook => Icons.auto_stories_outlined,
      HomeSuggestionKind.importPrompt => Icons.auto_awesome_rounded,
      HomeSuggestionKind.firstMemory => Icons.add_rounded,
    };
    final accent = switch (data.kind) {
      HomeSuggestionKind.draft => colors.success,
      HomeSuggestionKind.lastPlace => colors.planned,
      HomeSuggestionKind.onThisDay => colors.accentWarm,
      HomeSuggestionKind.travelBook => colors.wishlist,
      HomeSuggestionKind.importPrompt => colors.planned,
      HomeSuggestionKind.firstMemory => colors.success,
    };

    return _HomeSmartCardSurface(
      accent: accent,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    data.title,
                    style: AppTypography.caption(
                      colors.textPrimary,
                    ).copyWith(fontSize: 13, fontWeight: FontWeight.w800),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                _MiniIconBadge(icon: icon, accent: accent),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              data.headline,
              style: AppTypography.cardTitle(
                colors.textPrimary,
              ).copyWith(fontSize: 17, height: 1.12),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              data.subtitle,
              style: AppTypography.caption(colors.textSecondary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.bottomEnd,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _SuggestionArtifact(
                    kind: data.kind,
                    visual: data.visual,
                    accent: accent,
                    imagePath: data.imagePath,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    data.ctaLabel,
                    key: const ValueKey('home-suggestion-cta-label'),
                    style: AppTypography.buttonLabel(
                      colors.textPrimary,
                    ).copyWith(fontSize: 12, height: 1.12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.xxs),
                Icon(Icons.arrow_forward_rounded, color: accent, size: 16),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniIconBadge extends StatelessWidget {
  final IconData icon;
  final Color accent;

  const _MiniIconBadge({required this.icon, required this.accent});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 36,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: 0.18),
              accent.withValues(alpha: 0.07),
            ],
          ),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: accent.withValues(alpha: 0.24)),
        ),
        child: Icon(icon, size: 18, color: accent),
      ),
    );
  }
}

class _InsightVisual extends StatelessWidget {
  final HomeInsightCardData data;
  final Color accent;

  const _InsightVisual({required this.data, required this.accent});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return SizedBox(
      width: double.infinity,
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceSoft.withValues(alpha: 0.52),
              border: Border.all(
                color: colors.outlineSoft.withValues(alpha: 0.7),
              ),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: switch (data.visual) {
              HomeInsightVisual.bars => CustomPaint(
                painter: _MemoryBarsPainter(
                  colors,
                  accent: accent,
                  values: data.barValues,
                ),
                child: const SizedBox.expand(),
              ),
              HomeInsightVisual.destination => const Padding(
                padding: EdgeInsets.all(AppSpacing.xs),
                child: _HomeCardArtwork(
                  assetPath: 'assets/home/cards/active_city.png',
                ),
              ),
              HomeInsightVisual.world => Padding(
                padding: EdgeInsets.all(AppSpacing.xs),
                child: _WorldProgressArtwork(
                  progressPercent: data.progressPercent ?? 0,
                  accent: accent,
                ),
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _HomeSmartCardSurface extends StatelessWidget {
  final Color accent;
  final VoidCallback onTap;
  final Widget child;

  const _HomeSmartCardSurface({
    required this.accent,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return Semantics(
      button: true,
      child: PressableScale(
        pressedScale: 0.985,
        child: Material(
          key: const Key('home-smart-card-material-surface'),
          color: colors.surfaceRaised,
          elevation: 1,
          shadowColor: colors.primaryInk.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(AppRadius.xl),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            // Two cards share a row on phone widths. Turkish and several of
            // the supported locales need a little more vertical room than
            // compact English copy, especially with Samsung's font scaling.
            height: 248 + math.max(0, textScale - 1) * 112,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.surfaceRaised,
                  Color.alphaBlend(
                    accent.withValues(alpha: 0.055),
                    colors.surfaceRaised,
                  ),
                ],
              ),
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: colors.outlineSoft),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _SuggestionArtifact extends StatelessWidget {
  final HomeSuggestionKind kind;
  final HomeSuggestionVisual visual;
  final Color accent;
  final String? imagePath;

  const _SuggestionArtifact({
    required this.kind,
    required this.visual,
    required this.accent,
    required this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final path = imagePath?.trim();
    // A photo is content only for an actual memory suggestion. A navigation
    // card must not turn into an unrelated photo after async hydration.
    final canShowPhoto = kind == HomeSuggestionKind.onThisDay;
    final artworkPath = switch (kind) {
      HomeSuggestionKind.draft => 'assets/home/cards/draft.png',
      HomeSuggestionKind.lastPlace => 'assets/home/cards/last_place.png',
      HomeSuggestionKind.onThisDay => 'assets/home/cards/on_this_day.png',
      HomeSuggestionKind.travelBook => 'assets/home/cards/travel_book.png',
      HomeSuggestionKind.importPrompt =>
        'assets/home/cards/today_suggestion.png',
      HomeSuggestionKind.firstMemory => 'assets/home/cards/first_memory.png',
    };
    return ExcludeSemantics(
      child: SizedBox(
        key: ValueKey('home-suggestion-artifact-${kind.name}'),
        width: 76,
        height: 64,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: accent.withValues(alpha: 0.24)),
            ),
            child: canShowPhoto && path != null && path.isNotEmpty
                ? _SuggestionPhoto(path: path, accent: accent)
                : Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxs),
                    child: _HomeCardArtwork(assetPath: artworkPath),
                  ),
          ),
        ),
      ),
    );
  }
}

class _WorldProgressArtwork extends StatelessWidget {
  final int progressPercent;
  final Color accent;

  const _WorldProgressArtwork({
    required this.progressPercent,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final progress = (progressPercent.clamp(0, 100)) / 100;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: progress),
      duration: AppMotion.durationOf(
        context,
        AppMotion.progress,
        reducedDuration: Duration.zero,
      ),
      curve: AppMotion.standardEnterCurve,
      builder: (context, value, _) => CustomPaint(
        foregroundPainter: _WorldProgressRingPainter(
          progress: value,
          accent: accent,
          track: colors.outlineSoft,
        ),
        child: const Padding(
          padding: EdgeInsets.all(AppSpacing.xxs),
          child: _HomeCardArtwork(
            assetPath: 'assets/home/cards/world_progress.png',
          ),
        ),
      ),
    );
  }
}

class _WorldProgressRingPainter extends CustomPainter {
  final double progress;
  final Color accent;
  final Color track;

  const _WorldProgressRingPainter({
    required this.progress,
    required this.accent,
    required this.track,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) * .44;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round
      ..color = track.withValues(alpha: .72);
    canvas.drawCircle(center, radius, base);
    if (progress <= 0) return;
    base.color = accent;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, base);
  }

  @override
  bool shouldRepaint(covariant _WorldProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accent != accent ||
      oldDelegate.track != track;
}

class _HomeCardArtwork extends StatelessWidget {
  final String assetPath;

  const _HomeCardArtwork({required this.assetPath});

  @override
  Widget build(BuildContext context) {
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final logicalSide = math.max(
          constraints.maxWidth,
          constraints.maxHeight,
        );
        final decodeSide = (logicalSide * devicePixelRatio)
            .ceil()
            .clamp(1, 384)
            .toInt();
        return Image.asset(
          assetPath,
          fit: BoxFit.contain,
          cacheWidth: decodeSide,
          cacheHeight: decodeSide,
          filterQuality: FilterQuality.medium,
        );
      },
    );
  }
}

// Kept as a defensive fallback for asset-recovery builds.
// ignore: unused_element
class _SuggestionSymbol extends StatelessWidget {
  final HomeSuggestionKind kind;
  final HomeSuggestionVisual visual;
  final Color accent;
  final AppColorTokens colors;

  const _SuggestionSymbol({
    required this.kind,
    required this.visual,
    required this.accent,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    if (kind == HomeSuggestionKind.travelBook) {
      return _TravelBookSuggestionMark(accent: accent, colors: colors);
    }
    if (kind == HomeSuggestionKind.lastPlace) {
      return _ResumePlaceSuggestionMark(accent: accent, colors: colors);
    }

    return CustomPaint(
      painter: _SuggestionArtifactPainter(
        colors,
        accent: accent,
        visual: visual,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _ResumePlaceSuggestionMark extends StatelessWidget {
  final Color accent;
  final AppColorTokens colors;

  const _ResumePlaceSuggestionMark({
    required this.accent,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        PositionedDirectional(
          start: 12,
          end: 12,
          child: Container(
            height: 2,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.24),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ),
        PositionedDirectional(
          start: 11,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.42),
              shape: BoxShape.circle,
            ),
            child: const SizedBox.square(dimension: 7),
          ),
        ),
        PositionedDirectional(
          end: 9,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.22),
                  blurRadius: 12,
                ),
              ],
            ),
            child: SizedBox.square(
              dimension: 35,
              child: Icon(
                Icons.near_me_rounded,
                color: colors.surfaceRaised,
                size: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TravelBookSuggestionMark extends StatelessWidget {
  final Color accent;
  final AppColorTokens colors;

  const _TravelBookSuggestionMark({required this.accent, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.translate(
          offset: const Offset(7, -2),
          child: Transform.rotate(
            angle: 0.08,
            child: Container(
              width: 38,
              height: 48,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: accent.withValues(alpha: 0.20)),
              ),
            ),
          ),
        ),
        Container(
          width: 40,
          height: 51,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [accent, Color.lerp(accent, colors.textPrimary, 0.20)!],
            ),
            borderRadius: BorderRadius.circular(9),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.22),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              PositionedDirectional(
                start: 7,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 2,
                  color: colors.surfaceRaised.withValues(alpha: 0.52),
                ),
              ),
              Center(
                child: Icon(
                  Icons.auto_stories_rounded,
                  color: colors.surfaceRaised,
                  size: 19,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SuggestionPhoto extends StatelessWidget {
  final String path;
  final Color accent;

  const _SuggestionPhoto({required this.path, required this.accent});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.file(
          File(path),
          fit: BoxFit.cover,
          cacheWidth: 180,
          errorBuilder: (_, _, _) => ColoredBox(
            color: colors.surfaceSoft,
            child: Icon(
              Icons.photo_outlined,
              color: colors.iconMuted,
              size: 22,
            ),
          ),
        ),
        PositionedDirectional(
          end: 5,
          bottom: 5,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
              border: Border.all(color: colors.surfaceRaised, width: 2),
            ),
            child: const SizedBox.square(dimension: 10),
          ),
        ),
      ],
    );
  }
}

class _AtlasMetric extends StatelessWidget {
  final String value;
  final String label;
  final bool compact;
  final bool showLeadingDivider;

  const _AtlasMetric({
    required this.value,
    required this.label,
    this.compact = false,
    this.showLeadingDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: showLeadingDivider
              ? Border(
                  left: BorderSide(
                    color: _atlasForeground.withValues(alpha: 0.16),
                  ),
                )
              : null,
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: showLeadingDivider ? AppSpacing.xs : 0,
          ),
          child: Column(
            crossAxisAlignment: compact
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: AppTypography.statNumber(_atlasForeground).copyWith(
                  // Home atlas values need to remain supportive metadata,
                  // not compete with the map or the destination actions.
                  fontSize: compact ? 21 : 20,
                  height: 0.98,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: compact ? TextAlign.center : TextAlign.start,
              ),
              Text(
                label,
                style:
                    AppTypography.caption(
                      _atlasForeground.withValues(alpha: 0.76),
                    ).copyWith(
                      fontSize: compact ? 9 : 10,
                      height: 1.08,
                      fontWeight: FontWeight.w700,
                      letterSpacing: compact ? -0.1 : 0,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: compact ? TextAlign.center : TextAlign.start,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentMemoryVisualCard extends StatelessWidget {
  final FeedMemory memory;
  final String localeName;
  final String fallbackTitle;
  final VoidCallback onTap;

  const _RecentMemoryVisualCard({
    required this.memory,
    required this.localeName,
    required this.fallbackTitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final path = memory.firstThumbnailPath ?? memory.firstPhotoPath;

    return PressableScale(
      key: ValueKey('home-recent-memory-pressable-${memory.id}'),
      pressedScale: 0.965,
      pressedOpacity: 0.96,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 92,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Hero(
                  tag: memoryCoverHeroTag(
                    memory.id,
                    origin: homeRecentMemoryOrigin,
                  ),
                  createRectTween: memoryCoverRectTween,
                  flightShuttleBuilder: memoryCoverFlightShuttleBuilder,
                  transitionOnUserGestures: true,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (path != null && path.isNotEmpty)
                          Image.file(
                            File(path),
                            fit: BoxFit.cover,
                            cacheWidth: 260,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) =>
                                _RecentMemoryPlaceholder(colors: colors),
                          )
                        else
                          _RecentMemoryPlaceholder(colors: colors),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.34),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                memory.displayTitleOr(fallbackTitle),
                style: AppTypography.caption(
                  colors.textPrimary,
                ).copyWith(fontWeight: FontWeight.w700),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                memory.formattedDate(localeName),
                style: AppTypography.caption(
                  colors.textMuted,
                ).copyWith(fontSize: 10),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentMemoryPlaceholder extends StatelessWidget {
  final AppColorTokens colors;

  const _RecentMemoryPlaceholder({required this.colors});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.surfaceSoft, colors.cardGradientEnd],
        ),
      ),
      child: Icon(Icons.photo_outlined, color: colors.iconMuted, size: 24),
    );
  }
}

class _TravelBookMotif extends StatelessWidget {
  final AppColorTokens colors;

  const _TravelBookMotif({required this.colors});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _TravelBookMotifPainter(colors));
  }
}

class _SkeletonBlock extends StatelessWidget {
  final double height;
  final AppColorTokens colors;

  const _SkeletonBlock({required this.height, required this.colors});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _SkeletonPainter(colors)),
      ),
    );
  }
}

const _textShadows = [
  Shadow(color: Color(0x99000000), blurRadius: 12, offset: Offset(0, 2)),
];

class _HomeHeroBackdropPainter extends CustomPainter {
  final AppColorTokens colors;

  const _HomeHeroBackdropPainter(this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bg = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          colors.cardGradientStart,
          colors.surfaceSoft,
          colors.appBackgroundAlt,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    final sun = Paint()
      ..color = colors.accentWarm.withValues(alpha: 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26);
    canvas.drawCircle(Offset(size.width * 0.74, size.height * 0.25), 56, sun);

    final ridge = Paint()
      ..color = colors.primaryInk.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.2,
        size.height * 0.56,
        size.width * 0.42,
        size.height * 0.72,
      )
      ..quadraticBezierTo(
        size.width * 0.62,
        size.height * 0.88,
        size.width,
        size.height * 0.64,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, ridge);
  }

  @override
  bool shouldRepaint(covariant _HomeHeroBackdropPainter oldDelegate) =>
      oldDelegate.colors != colors;
}

class _MemoryBarsPainter extends CustomPainter {
  final AppColorTokens colors;
  final Color accent;
  final List<int> values;

  const _MemoryBarsPainter(
    this.colors, {
    required this.accent,
    this.values = const [],
  });

  @override
  void paint(Canvas canvas, Size size) {
    final source = values.isEmpty ? const [1, 2, 1, 3, 2, 4, 5, 6] : values;
    final maxValue = source.fold<int>(1, math.max);
    final normalized = source
        .take(8)
        .map((value) => (value / maxValue).clamp(0.16, 1.0))
        .toList(growable: false);
    const horizontalPadding = 12.0;
    const topPadding = 9.0;
    const bottomPadding = 8.0;
    final plotHeight = math.max(1, size.height - topPadding - bottomPadding);
    final availableWidth = math.max(1, size.width - horizontalPadding * 2);
    final gap = math.min(7.0, availableWidth * 0.045);
    final width =
        (availableWidth - gap * (normalized.length - 1)) / normalized.length;
    final baselineY = size.height - bottomPadding;

    canvas.drawLine(
      Offset(horizontalPadding, baselineY),
      Offset(size.width - horizontalPadding, baselineY),
      Paint()
        ..color = colors.outlineSoft.withValues(alpha: 0.9)
        ..strokeWidth = 1,
    );

    for (var i = 0; i < normalized.length; i++) {
      final h = plotHeight * normalized[i];
      final x = horizontalPadding + i * (width + gap);
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, baselineY - h, width, h),
        Radius.circular(math.min(width / 2, 4)),
      );
      canvas.drawRRect(
        r,
        Paint()
          ..color = accent.withValues(
            alpha: i == normalized.length - 1 ? 0.96 : 0.34 + i * 0.055,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MemoryBarsPainter oldDelegate) =>
      oldDelegate.colors != colors ||
      oldDelegate.accent != accent ||
      oldDelegate.values != values;
}

class _SuggestionArtifactPainter extends CustomPainter {
  final AppColorTokens colors;
  final Color accent;
  final HomeSuggestionVisual visual;

  const _SuggestionArtifactPainter(
    this.colors, {
    required this.accent,
    required this.visual,
  });

  @override
  void paint(Canvas canvas, Size size) {
    switch (visual) {
      case HomeSuggestionVisual.draft:
        _paintChecklist(canvas, size);
      case HomeSuggestionVisual.memory:
        _paintMemory(canvas, size);
      case HomeSuggestionVisual.travelBook:
        _paintBook(canvas, size);
      case HomeSuggestionVisual.import:
        _paintImport(canvas, size);
    }
  }

  void _paintChecklist(Canvas canvas, Size size) {
    final paper = RRect.fromRectAndRadius(
      Rect.fromLTWH(12, 7, size.width - 24, size.height - 14),
      const Radius.circular(7),
    );
    canvas.drawRRect(paper, Paint()..color = colors.surfaceRaised);
    final line = Paint()
      ..color = colors.outlineStrong.withValues(alpha: 0.48)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final y = 18.0 + i * 10;
      canvas.drawCircle(
        Offset(22, y),
        3,
        Paint()
          ..color = i < 2 ? accent : Colors.transparent
          ..style = i < 2 ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      canvas.drawLine(Offset(30, y), Offset(size.width - 17 - i * 4, y), line);
    }
  }

  void _paintMemory(Canvas canvas, Size size) {
    final card = RRect.fromRectAndRadius(
      Rect.fromLTWH(13, 9, size.width - 26, size.height - 18),
      const Radius.circular(7),
    );
    canvas.drawRRect(card, Paint()..color = colors.surfaceRaised);
    final route = Path()
      ..moveTo(20, size.height * 0.66)
      ..cubicTo(
        size.width * 0.34,
        size.height * 0.24,
        size.width * 0.58,
        size.height * 0.78,
        size.width - 19,
        size.height * 0.34,
      );
    canvas.drawPath(
      route,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(size.width - 20, size.height * 0.34),
      4,
      Paint()..color = accent,
    );
  }

  void _paintBook(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(16, 10, 30, size.height - 20),
        const Radius.circular(6),
      ),
      Paint()..color = colors.surfaceRaised,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(22, 7, 30, size.height - 14),
        const Radius.circular(6),
      ),
      Paint()..color = accent.withValues(alpha: 0.82),
    );
    canvas.drawLine(
      const Offset(29, 14),
      Offset(29, size.height - 14),
      Paint()
        ..color = colors.surfaceRaised.withValues(alpha: 0.72)
        ..strokeWidth = 2,
    );
  }

  void _paintImport(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(3, 1);
    canvas.rotate(-0.08);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(11, 11, 34, 32),
        const Radius.circular(6),
      ),
      Paint()..color = colors.surfaceRaised,
    );
    final landscape = Path()
      ..moveTo(15, 37)
      ..lineTo(25, 25)
      ..lineTo(31, 31)
      ..lineTo(37, 22)
      ..lineTo(43, 37)
      ..close();
    canvas.drawPath(landscape, Paint()..color = accent.withValues(alpha: 0.5));
    canvas.restore();
    canvas.drawCircle(
      Offset(size.width - 16, size.height - 15),
      10,
      Paint()..color = accent,
    );
    canvas.drawLine(
      Offset(size.width - 21, size.height - 15),
      Offset(size.width - 11, size.height - 15),
      Paint()
        ..color = colors.surfaceRaised
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(size.width - 16, size.height - 20),
      Offset(size.width - 16, size.height - 10),
      Paint()
        ..color = colors.surfaceRaised
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SuggestionArtifactPainter oldDelegate) =>
      oldDelegate.colors != colors ||
      oldDelegate.accent != accent ||
      oldDelegate.visual != visual;
}

class _TravelBookMotifPainter extends CustomPainter {
  final AppColorTokens colors;

  const _TravelBookMotifPainter(this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [colors.primaryInk, colors.accentWarm],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);

    final pagePaint = Paint()..color = colors.primaryActionForeground;
    final left = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.18,
        size.height * 0.2,
        size.width * 0.3,
        size.height * 0.58,
      ),
      const Radius.circular(5),
    );
    final right = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.52,
        size.height * 0.18,
        size.width * 0.3,
        size.height * 0.58,
      ),
      const Radius.circular(5),
    );
    canvas.drawRRect(left, pagePaint);
    canvas.drawRRect(
      right,
      pagePaint..color = colors.primaryActionForeground.withValues(alpha: 0.86),
    );

    final line = Paint()
      ..color = colors.accentWarm.withValues(alpha: 0.42)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final y = size.height * (0.34 + i * 0.12);
      canvas.drawLine(
        Offset(size.width * 0.24, y),
        Offset(size.width * 0.42, y),
        line,
      );
      canvas.drawLine(
        Offset(size.width * 0.58, y),
        Offset(size.width * 0.75, y),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TravelBookMotifPainter oldDelegate) =>
      oldDelegate.colors != colors;
}

class _SkeletonPainter extends CustomPainter {
  final AppColorTokens colors;

  const _SkeletonPainter(this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          colors.surfaceRaised,
          colors.surfaceSoft.withValues(alpha: 0.56),
          colors.surfaceRaised,
        ],
        stops: const [0, 0.5, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, paint);

    final shine = Paint()
      ..color = colors.primaryActionForeground.withValues(alpha: 0.2)
      ..blendMode = BlendMode.softLight;
    final w = math.max(size.width, size.height) * 0.42;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.72, size.height * 0.18),
        width: w,
        height: w,
      ),
      shine,
    );
  }

  @override
  bool shouldRepaint(covariant _SkeletonPainter oldDelegate) =>
      oldDelegate.colors != colors;
}

/// A stable pair of feed regions; resize changes capacity, never task ownership.
class HomeAdaptiveLead extends StatelessWidget {
  const HomeAdaptiveLead({
    super.key,
    required this.primary,
    required this.supporting,
  });
  final Widget primary, supporting;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide =
          context.adaptiveCapabilities.supportsGeneralTwoPane &&
          constraints.maxWidth >= 720;
      return Flex(
        key: const ValueKey('home-adaptive-lead'),
        direction: wide ? Axis.horizontal : Axis.vertical,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(flex: wide ? 7 : 0, child: primary),
          if (!AppMultiRegionScope.activeOf(context))
            Flexible(flex: wide ? 4 : 0, child: supporting),
        ],
      );
    },
  );
}
