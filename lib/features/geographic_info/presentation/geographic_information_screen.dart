import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_design.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/entity_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/geography/vnext/geo_models.dart';
import '../../../core/poi_content/poi_content_models.dart';
import '../../../core/poi_content/poi_content_request_session.dart';
import '../../../core/poi_content/poi_media_disk_cache.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/geographic_story_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../gallery/presentation/gallery_viewer_contract.dart';

/// A dedicated editorial surface. Operational search, status, map, and list
/// controls intentionally remain on the country/destination Atlas screens.
class GeographicInformationScreen extends ConsumerWidget {
  final GeoEntityKind kind;
  final String countryId;
  final String? destinationId;

  const GeographicInformationScreen.country({
    super.key,
    required this.countryId,
  }) : kind = GeoEntityKind.country,
       destinationId = null;

  const GeographicInformationScreen.destination({
    super.key,
    required this.countryId,
    required this.destinationId,
  }) : kind = GeoEntityKind.destination,
       assert(destinationId != null);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final locale = Localizations.localeOf(context);
    final entityId = kind == GeoEntityKind.country ? countryId : destinationId!;
    final request = (
      kind: kind,
      id: entityId,
      languageCode: locale.languageCode,
    );
    final contentAsync = ref.watch(geographicContentProvider(request));
    final bundle = contentAsync.maybeWhen(
      data: (value) => value,
      orElse: () => null,
    );
    final heroMedia = bundle?.media.isNotEmpty == true
        ? bundle!.media.first
        : null;

    final countryAsync = ref.watch(countryProvider(countryId));
    final placeAsync = kind == GeoEntityKind.destination
        ? ref.watch(destinationProvider(destinationId!))
        : const AsyncValue<TravelDestination?>.data(null);
    final country = countryAsync.maybeWhen(
      data: (value) => value,
      orElse: () => null,
    );
    final place = placeAsync.maybeWhen(
      data: (value) => value,
      orElse: () => null,
    );
    final countryName = country == null
        ? (bundle?.base.kind == GeoEntityKind.country
              ? bundle!.base.displayName
              : countryId)
        : country.name;
    final title = kind == GeoEntityKind.country
        ? countryName
        : (place?.name ?? bundle?.base.displayName ?? destinationId!);
    final guideTitle = l10n.geographicInfoEntityGuideTitle(title);
    final detailsLabel = kind == GeoEntityKind.country
        ? l10n.geographicInfoCountryDestinationsAction(title)
        : l10n.geographicInfoDestinationPlacesAction(title);

    final countryPlacesAsync = kind == GeoEntityKind.country
        ? ref.watch(destinationsByCountryProvider(countryId))
        : const AsyncValue<List<TravelDestination>>.data(<TravelDestination>[]);
    // Country progress is destination-based and its supporting POI total comes
    // from the aggregate metrics query below. Hydrating hundreds of POIs here
    // only serialized the geo worker and delayed the article, metrics and the
    // following map entry. Destination progress still needs its POI user state.
    final poisAsync = kind == GeoEntityKind.country
        ? const AsyncValue<List<Poi>>.data(<Poi>[])
        : ref.watch(poisByDestinationProvider(destinationId!));
    final countryPlaces = countryPlacesAsync.maybeWhen(
      data: (value) => value,
      orElse: () => const <TravelDestination>[],
    );
    final pois = poisAsync.maybeWhen(
      data: (value) => value,
      orElse: () => const <Poi>[],
    );
    final metrics = ref
        .watch(geoEntityMetricsProvider((kind: kind, id: entityId)))
        .maybeWhen(data: (value) => value, orElse: () => null);
    final exactDestinationCount =
        metrics?.destinationCount ?? countryPlaces.length;
    final exactPoiCount = metrics?.poiCount ?? pois.length;
    final visitedDestinationCount = countryPlaces
        .where((item) => item.status == 'visited')
        .length;
    final visitedPoiCount = pois
        .where((item) => item.status == 'visited')
        .length;
    final mediaCache = ref.watch(poiMediaDiskCacheProvider);
    final progress = GeographicProgressCard(
      visited: kind == GeoEntityKind.country
          ? visitedDestinationCount
          : visitedPoiCount,
      total: kind == GeoEntityKind.country
          ? exactDestinationCount
          : exactPoiCount,
      unitLabel: kind == GeoEntityKind.country
          ? l10n.homeAtlasMetricDestinations
          : l10n.homeAtlasMetricPlaces,
      title: kind == GeoEntityKind.country
          ? l10n.geographicInfoVisitedDestinations
          : l10n.geographicInfoVisitedPlaces,
      supportingCount: kind == GeoEntityKind.country ? exactPoiCount : null,
      supportingLabel: kind == GeoEntityKind.country
          ? l10n.homeAtlasMetricPlaces
          : null,
      onTap: () => _openOperationalDetail(context),
    );

    return Scaffold(
      backgroundColor: colors.appBackground,
      body: _AdaptiveGuideScaffold(
        colors: colors,
        topBarTitle: guideTitle,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/');
          }
        },
        exploreLabel: l10n.geographicInfoExploreMap,
        onExplore: () => _openExplore(context),
        detailsLabel: detailsLabel,
        onDetails: () => _openOperationalDetail(context),
        hero: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GeographicHeroMedia(
              asset: heroMedia,
              cache: ref.watch(poiMediaDiskCacheProvider),
              semanticLabel: title,
              height:
                  context.appWindowMetrics.widthClass == AppWidthClass.compact
                  ? 196
                  : 232,
              onTap: heroMedia == null
                  ? null
                  : () => _openMediaViewer(context, heroMedia, mediaCache),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              style: AppTypography.editorialPageTitle(colors.textPrimary),
            ),
            if (kind == GeoEntityKind.destination) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                countryName,
                style: AppTypography.body(colors.textSecondary),
              ),
            ],
          ],
        ),
        progress: progress,
        article: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GeographicOverviewCard(
              bundle: bundle,
              loading: contentAsync.isLoading,
              title: l10n.statsOverviewTitle,
            ),
            if (contentAsync.hasError) ...[
              EditorialCard(
                padding: AppSpacing.cardPadding,
                child: Row(
                  children: [
                    Icon(Icons.cloud_off_outlined, color: colors.iconMuted),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.commonTryAgainLater,
                        style: AppTypography.body(colors.textSecondary),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          ref.invalidate(geographicContentProvider(request)),
                      child: Text(l10n.commonRetry),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openOperationalDetail(BuildContext context) {
    if (kind == GeoEntityKind.country) {
      context.push('/country/$countryId');
      return;
    }
    context.push(
      '/country/$countryId/destination/${Uri.encodeComponent(destinationId!)}',
    );
  }

  void _openExplore(BuildContext context) {
    if (context.canPop()) {
      context.pop(true);
      return;
    }
    if (kind == GeoEntityKind.country) {
      context.push('/country/$countryId/map');
      return;
    }
    context.push(
      '/country/$countryId/destination/${Uri.encodeComponent(destinationId!)}/map?from=list',
    );
  }

  Future<void> _openMediaViewer(
    BuildContext context,
    PoiMediaAsset asset,
    PoiMediaDiskCache cache,
  ) async {
    final session = PoiContentRequestSession();
    try {
      final file = await cache.thumbnailFile(asset, session: session);
      if (file == null || !context.mounted) return;
      await context.push<void>(
        '/gallery/view',
        extra: PhotoViewerRouteArgs(
          photos: <PhotoViewerItem>[
            PhotoViewerItem(
              id: asset.assetKey,
              localPath: file.path,
              attribution: PhotoViewerAttribution(
                title: asset.fileTitle,
                sourceLabel: 'Wikimedia Commons',
                sourcePageUrl: asset.sourcePageUrl,
                originalUrl: asset.originalUrl,
                author: asset.author,
                credit: asset.credit,
                licenseName: asset.licenseName,
                licenseUrl: asset.licenseUrl,
              ),
              loadHighDefinitionPath: () async {
                final hdFile = await cache.highDefinitionFile(
                  asset,
                  session: session,
                );
                return hdFile?.path;
              },
            ),
          ],
          initialIndex: 0,
        ),
      );
    } finally {
      session.cancel();
    }
  }
}

class _InformationTopBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const _InformationTopBar({required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Row(
          children: [
            EditorialIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: onBack,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.topBarTitle(colors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdaptiveGuideScaffold extends StatelessWidget {
  final AppColorTokens colors;
  final String topBarTitle;
  final VoidCallback onBack;
  final String exploreLabel;
  final VoidCallback onExplore;
  final String detailsLabel;
  final VoidCallback onDetails;
  final Widget hero;
  final Widget progress;
  final Widget article;

  const _AdaptiveGuideScaffold({
    required this.colors,
    required this.topBarTitle,
    required this.onBack,
    required this.exploreLabel,
    required this.onExplore,
    required this.detailsLabel,
    required this.onDetails,
    required this.hero,
    required this.progress,
    required this.article,
  });

  @override
  Widget build(BuildContext context) {
    final width = context.appWindowMetrics.widthClass;
    final twoPane = width.index >= AppWidthClass.expanded.index;
    final actions = _GuideActions(
      exploreLabel: exploreLabel,
      onExplore: onExplore,
      detailsLabel: detailsLabel,
      onDetails: onDetails,
    );
    final articleChildren = <Widget>[
      hero,
      if (!twoPane) ...[const SizedBox(height: AppSpacing.lg), progress],
      const SizedBox(height: AppSpacing.xl),
      article,
      if (!twoPane) ...[
        const SizedBox(height: AppSpacing.lg),
        _GuideDetailsAction(label: detailsLabel, onPressed: onDetails),
      ],
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[colors.appBackgroundAlt, colors.appBackground],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            _InformationTopBar(title: topBarTitle, onBack: onBack),
            Expanded(
              child: twoPane
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _GuideScrollRegion(
                            maxContentWidth: 760,
                            children: articleChildren,
                          ),
                        ),
                        SizedBox(
                          width: width.index >= AppWidthClass.large.index
                              ? 400
                              : 344,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.surfaceSoft.withValues(alpha: 0.4),
                              border: BorderDirectional(
                                start: BorderSide(color: colors.dividerSoft),
                              ),
                            ),
                            child: _GuideScrollRegion(
                              maxContentWidth: 400,
                              children: [
                                progress,
                                const SizedBox(height: AppSpacing.lg),
                                actions,
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : Stack(
                      children: [
                        Positioned.fill(
                          child: _GuideScrollRegion(
                            bottomPadding: 112,
                            children: articleChildren,
                          ),
                        ),
                        PositionedDirectional(
                          start: AppSpacing.lg,
                          end: AppSpacing.lg,
                          bottom: AppSpacing.sm,
                          child: _GuideStickyExplore(
                            label: exploreLabel,
                            onPressed: onExplore,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideScrollRegion extends StatelessWidget {
  const _GuideScrollRegion({
    required this.children,
    this.maxContentWidth = 680,
    this.bottomPadding = AppSpacing.xxl,
  });

  final List<Widget> children;
  final double maxContentWidth;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    slivers: [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          bottomPadding,
        ),
        sliver: SliverToBoxAdapter(
          child: Align(
            alignment: AlignmentDirectional.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _GuideStickyExplore extends StatelessWidget {
  const _GuideStickyExplore({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceRaised.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.outlineSoft),
        boxShadow: AppShadows.raisedPanel,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: FilledButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.map_outlined),
          label: Text(label),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
        ),
      ),
    );
  }
}

class _GuideDetailsAction extends StatelessWidget {
  const _GuideDetailsAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.arrow_forward_rounded),
      label: Text(label),
    ),
  );
}

class _GuideActions extends StatelessWidget {
  const _GuideActions({
    required this.exploreLabel,
    required this.onExplore,
    required this.detailsLabel,
    required this.onDetails,
  });

  final String exploreLabel;
  final VoidCallback onExplore;
  final String detailsLabel;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: onExplore,
          icon: const Icon(Icons.map_outlined),
          label: Text(exploreLabel),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton.icon(
          onPressed: onDetails,
          icon: const Icon(Icons.arrow_forward_rounded),
          label: Text(detailsLabel),
        ),
      ],
    );
  }
}
