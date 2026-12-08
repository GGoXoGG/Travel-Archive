import '../../../core/widgets/app_action_cluster.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/design/app_design.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/database_providers.dart';
import '../../../app/providers/entity_providers.dart';
import '../../../app/providers/operations_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../../core/poi_content/poi_content_models.dart';
import '../../../core/poi_content/poi_content_request_session.dart';
import '../application/poi_reversibility_service.dart';
import '../application/poi_relationship_operation_service.dart';
import '../../../core/utils/locale_formatters.dart';
import '../../../core/utils/city_map_navigation.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/memory_hero.dart';
import '../../../core/widgets/geo_entity_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../memory/presentation/memory_detail_screen.dart';
import 'poi_ui.dart';
import '../../../core/widgets/app_dialog.dart';

class PoiDetailRouteArgs {
  final String name;
  final String type;
  final double lat;
  final double lon;
  final bool isUserCreated;
  final String? imageUrl;

  const PoiDetailRouteArgs({
    required this.name,
    required this.type,
    required this.lat,
    required this.lon,
    required this.isUserCreated,
    this.imageUrl,
  });
}

class PoiScreen extends ConsumerWidget {
  final String poiId;
  final PoiDetailRouteArgs? preview;

  const PoiScreen({super.key, required this.poiId, this.preview});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final poiAsync = ref.watch(
      localizedPoiProvider((poiId: poiId, languageCode: languageCode)),
    );
    final memoriesAsync = ref.watch(memoriesByPoiProvider(poiId));

    return Scaffold(
      backgroundColor: colors.appBackground,
      body: PoiBackground(
        child: SafeArea(
          child: poiAsync.when(
            // Relationship/status revisions re-run the POI projection. Keep the
            // already-rendered detail tree while that small mutable overlay is
            // refreshed instead of flashing back to the full-screen loader.
            skipLoadingOnReload: true,
            skipLoadingOnRefresh: true,
            data: (poi) {
              final typeColor = poiTypeColor(context, poi.type);
              final typeIcon = poiTypeIcon(poi.type);
              return _PoiOperationalBody(
                title: poi.name,
                onBack: () => context.pop(),
                actions: [
                  GeoEntityTopBarAction(
                    icon: Icons.map_outlined,
                    label: l10n.a11yShowOnMap,
                    onPressed: () =>
                        unawaited(_showPoiOnMap(context, ref, poi)),
                  ),
                  if (poi.isUserCreated)
                    GeoEntityTopBarAction(
                      icon: Icons.delete_outline_rounded,
                      label: MaterialLocalizations.of(
                        context,
                      ).deleteButtonTooltip,
                      destructive: true,
                      onPressed: () =>
                          _confirmDeletePoi(context, ref, poi, poi.name),
                    ),
                ],
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: PoiHeroCard(
                        title: poi.name,
                        typeLabel: l10n.poiTypeLabel(poi.type),
                        typeIcon: typeIcon,
                        typeColor: typeColor,
                        heroImageUrl: poi.imageUrl,
                        heroTag: 'poi_origin_${poi.id}',
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: AnimatedSectionReveal(
                        delay: AppMotion.revealDelay1,
                        child: _PoiInfoCard(poi: poi),
                      ),
                    ),
                  ),
                  const SliverPadding(
                    padding: EdgeInsets.only(top: AppSpacing.md),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: AnimatedSectionReveal(
                        delay: AppMotion.revealDelay2,
                        child: PoiRelationshipStatusBar(poi: poi),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: AnimatedSectionReveal(
                        delay: AppMotion.revealDelay4,
                        child: _MemoryHeaderWithButtons(
                          poiId: poiId,
                          poi: poi,
                          memoriesAsync: memoriesAsync,
                        ),
                      ),
                    ),
                  ),
                  memoriesAsync.when(
                    skipLoadingOnReload: true,
                    skipLoadingOnRefresh: true,
                    data: (memories) {
                      if (memories.isEmpty) {
                        return SliverToBoxAdapter(
                          child: PoiStateCard(
                            icon: Icons.camera_alt_outlined,
                            title: l10n.poiNoMemoriesYet,
                            subtitle: l10n.poiAddFirstMemory,
                            action: EditorialPrimaryButton(
                              label: l10n.poiAddMemory,
                              icon: Icons.add_rounded,
                              onPressed: () => context.push(
                                '/poi/${Uri.encodeComponent(poiId)}/memory/new',
                              ),
                            ),
                          ),
                        );
                      }
                      return SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final memory = memories[index];
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: StaggeredRevealItem(
                                index: index,
                                maxAnimatedItems: 5,
                                child: _MemoryCard(memory: memory, ref: ref),
                              ),
                            );
                          }, childCount: memories.length),
                        ),
                      );
                    },
                    loading: () => SliverToBoxAdapter(
                      child: PoiStateCard(
                        icon: Icons.photo_library_rounded,
                        title: l10n.commonLoading,
                        subtitle: l10n.poiMemories,
                        loading: true,
                      ),
                    ),
                    error: (_, _) => SliverToBoxAdapter(
                      child: PoiStateCard(
                        icon: Icons.error_outline_rounded,
                        title: l10n.commonSomethingWentWrong,
                        subtitle: l10n.commonTryAgainLater,
                      ),
                    ),
                  ),
                  const SliverPadding(
                    padding: EdgeInsets.only(bottom: AppSpacing.xxl),
                  ),
                ],
              );
            },
            loading: () => preview == null
                ? PoiStateCard(
                    icon: Icons.place_rounded,
                    title: l10n.commonLoading,
                    subtitle: l10n.poiLoadingDetails,
                    loading: true,
                  )
                : _PoiLoadingPreview(poiId: poiId, preview: preview!),
            error: (_, _) => PoiStateCard(
              icon: Icons.error_outline_rounded,
              title: l10n.commonSomethingWentWrong,
              subtitle: l10n.commonTryAgainLater,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showPoiOnMap(
    BuildContext context,
    WidgetRef ref,
    Poi poi,
  ) async {
    try {
      final place = await ref.read(
        destinationProvider(poi.travelPlaceId).future,
      );
      if (!context.mounted) return;
      if (place == null) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: context.l10n.commonSomethingWentWrong,
        );
        return;
      }
      await CityMapNavigation.open(
        context,
        countryId: place.countryId,
        destinationId: place.id,
        initialPoiId: poi.id,
      );
    } catch (_) {
      if (!context.mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.commonSomethingWentWrong,
      );
    }
  }

  Future<void> _confirmDeletePoi(
    BuildContext context,
    WidgetRef ref,
    Poi poi,
    String poiName,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.poiDeletePlace),
        content: Text(l10n.poiTrashWarning(poiName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.commonMoveToTrash,
              style: TextStyle(color: AppColorTokens.of(context).error),
            ),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) return;
    final result = await ref
        .read(poiReversibilityServiceProvider)
        .moveUserPoiToTrash(poi.id);
    if (!context.mounted) return;
    if (result is OperationSuccess<TrashedUserPoi>) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.saved,
        title: l10n.poiMovedToTrash,
        actionLabel: l10n.commonUndo,
        onAction: () async {
          final restored = await ref
              .read(poiReversibilityServiceProvider)
              .restoreUserPoi(result.value.trashEntryId);
          if (!context.mounted) return;
          if (restored is! OperationSuccess<String>) {
            AppFeedback.showStatus(
              context,
              kind: AppFeedbackKind.error,
              title: l10n.poiRestoreFailed,
            );
          }
        },
      );
      if (context.canPop()) context.pop();
      return;
    }
    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.error,
      title: l10n.poiDeleteFailed,
    );
  }
}

class _PoiOperationalBody extends StatefulWidget {
  const _PoiOperationalBody({
    required this.title,
    required this.onBack,
    required this.actions,
    required this.slivers,
  });

  final String title;
  final VoidCallback onBack;
  final List<GeoEntityTopBarAction> actions;
  final List<Widget> slivers;

  @override
  State<_PoiOperationalBody> createState() => _PoiOperationalBodyState();
}

class _PoiOperationalBodyState extends State<_PoiOperationalBody> {
  final _scrollController = ScrollController();
  final _collapseController = GeoEntityTitleCollapseController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    _collapseController.addListener(_handleCollapse);
  }

  void _handleScroll() =>
      _collapseController.update(_scrollController.position.pixels);

  void _handleCollapse() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _collapseController
      ..removeListener(_handleCollapse)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppContentFrame(
      role: AppContentRole.wideDetail,
      child: Column(
        children: [
          GeoEntityTopBar(
            title: widget.title,
            collapsed: _collapseController.collapsed,
            onBack: widget.onBack,
            actions: widget.actions,
          ),
          Expanded(
            child: CustomScrollView(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: widget.slivers,
            ),
          ),
        ],
      ),
    );
  }
}

/// POI detail card. Remote prose/media have an attributable, locale-aware
/// source of truth; legacy POI fields remain only as a non-destructive
/// fallback while an entity cannot be resolved.
class _PoiInfoCard extends ConsumerStatefulWidget {
  final Poi poi;
  const _PoiInfoCard({required this.poi});

  @override
  ConsumerState<_PoiInfoCard> createState() => _PoiInfoCardState();
}

class _PoiInfoCardState extends ConsumerState<_PoiInfoCard> {
  static const _detailLoadDeadline = Duration(seconds: 20);

  PoiContentBundle? _contentBundle;
  bool _loading = false;
  bool _loadFailed = false;
  _PoiDescriptionExpansion _descriptionExpansion =
      _PoiDescriptionExpansion.preview;
  String? _lastLanguageCode;
  var _loadRevision = 0;
  PoiContentRequestSession? _contentRequestSession;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final languageCode = Localizations.localeOf(context).languageCode;
    if (_lastLanguageCode == languageCode) return;
    _lastLanguageCode = languageCode;
    _loadDetail(languageCode);
  }

  Future<void> _loadDetail(
    String languageCode, {
    bool forceRefresh = false,
  }) async {
    _contentRequestSession?.cancel();
    final requestSession = PoiContentRequestSession();
    _contentRequestSession = requestSession;
    final revision = ++_loadRevision;
    final repository = ref.read(poiContentRepositoryProvider);
    if (mounted) {
      setState(() {
        _loading = true;
        _loadFailed = false;
      });
    }
    try {
      if (!forceRefresh) {
        final cached = await repository.readCached(
          widget.poi,
          locale: Locale(languageCode),
        );
        if (!mounted || revision != _loadRevision) return;
        if (cached != null) {
          setState(() => _contentBundle = cached);
        }
      }

      final content = await repository
          .load(
            widget.poi,
            locale: Locale(languageCode),
            forceRefresh: forceRefresh,
            session: requestSession,
          )
          .timeout(_detailLoadDeadline);
      if (!mounted || revision != _loadRevision) return;
      setState(() {
        _contentBundle = content;
        _loadFailed = false;
      });
    } on TimeoutException {
      if (!mounted || revision != _loadRevision) return;
      setState(() => _loadFailed = true);
    } catch (_) {
      if (!mounted || revision != _loadRevision) return;
      setState(() => _loadFailed = true);
    } finally {
      if (mounted && revision == _loadRevision) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  void dispose() {
    _contentRequestSession?.cancel();
    _loadRevision++;
    super.dispose();
  }

  void _advanceDescription() {
    setState(() {
      _descriptionExpansion = switch (_descriptionExpansion) {
        _PoiDescriptionExpansion.preview => _PoiDescriptionExpansion.expanded,
        _PoiDescriptionExpansion.expanded => _PoiDescriptionExpansion.full,
        _PoiDescriptionExpansion.full => _PoiDescriptionExpansion.preview,
      };
    });
  }

  void _collapseDescription() {
    setState(() => _descriptionExpansion = _PoiDescriptionExpansion.preview);
  }

  int get _descriptionMaxLines => switch (_descriptionExpansion) {
    _PoiDescriptionExpansion.preview => 4,
    _PoiDescriptionExpansion.expanded => 20,
    // `TextOverflow.ellipsis` with an unbounded max-lines value can collapse
    // back to a single painted line on some Android text layouts. A generous,
    // explicit cap preserves the full summary's natural height.
    _PoiDescriptionExpansion.full => 200,
  };

  bool _descriptionOverflows({
    required String description,
    required TextStyle style,
    required double maxWidth,
    required int maxLines,
    required TextScaler textScaler,
    required TextDirection textDirection,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: description, style: style),
      textDirection: textDirection,
      textScaler: textScaler,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    final overflows = painter.didExceedMaxLines;
    painter.dispose();
    return overflows;
  }

  @override
  Widget build(BuildContext context) {
    final poi = widget.poi;
    final colors = AppColorTokens.of(context);
    final typeColor = poiTypeColor(context, poi.type);
    final typeIcon = poiTypeIcon(poi.type);
    final content = _contentBundle?.content;
    final media = _contentBundle?.media.toList(growable: false) ?? const [];
    final description = content?.body ?? poi.description;
    return EditorialCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            media.isNotEmpty
                ? PoiMediaCarousel(
                    media: media,
                    cache: ref.read(poiMediaDiskCacheProvider),
                    unavailableLabel: context.l10n.poiPhotoUnavailable,
                  )
                : SizedBox(
                    height: 188,
                    width: double.infinity,
                    child: _loading
                        ? ColoredBox(
                            color: colors.surfaceSoft,
                            child: Center(
                              child: SizedBox.square(
                                dimension: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colors.accentWarm,
                                ),
                              ),
                            ),
                          )
                        : PoiPhotoPlaceholder(
                            label: context.l10n.poiPhotoUnavailable,
                            onRetry: poi.isUserCreated
                                ? null
                                : () => _loadDetail(
                                    _lastLanguageCode ?? 'en',
                                    forceRefresh: true,
                                  ),
                          ),
                  ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      PoiPill(
                        icon: typeIcon,
                        label: context.l10n.poiTypeLabel(poi.type),
                        color: typeColor,
                        filled: true,
                      ),
                    ],
                  ),
                  if (_loading) ...[
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colors.accentWarm,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          context.l10n.poiLoadingDetails,
                          style: AppTypography.caption(colors.textMuted),
                        ),
                      ],
                    ),
                  ] else if ((media.isNotEmpty || poi.isUserCreated) &&
                      (_loadFailed || _contentBundle?.isRetryable == true)) ...[
                    const SizedBox(height: AppSpacing.md),
                    TextButton.icon(
                      onPressed: () => _loadDetail(
                        _lastLanguageCode ?? 'en',
                        forceRefresh: true,
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(context.l10n.commonRetry),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  if (content?.isEnglishFallback == true) ...[
                    Text(
                      '${context.l10n.settingsLanguageEnglish} · ${content!.source}',
                      style: AppTypography.caption(colors.textMuted),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                  if (description != null && description.trim().isNotEmpty)
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final style = AppTypography.body(colors.textSecondary);
                        final isFull =
                            _descriptionExpansion ==
                            _PoiDescriptionExpansion.full;
                        final currentMaxLines = isFull
                            ? null
                            : _descriptionMaxLines;
                        final canMeasure =
                            constraints.maxWidth.isFinite &&
                            constraints.maxWidth > 0;
                        final previewOverflows =
                            canMeasure &&
                            _descriptionOverflows(
                              description: description,
                              style: style,
                              maxWidth: constraints.maxWidth,
                              maxLines: 4,
                              textScaler: MediaQuery.textScalerOf(context),
                              textDirection: Directionality.of(context),
                            );
                        final hasMore =
                            currentMaxLines != null &&
                            canMeasure &&
                            _descriptionOverflows(
                              description: description,
                              style: style,
                              maxWidth: constraints.maxWidth,
                              maxLines: currentMaxLines,
                              textScaler: MediaQuery.textScalerOf(context),
                              textDirection: Directionality.of(context),
                            );
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              description,
                              style: style,
                              maxLines: currentMaxLines,
                              // An unbounded ellipsis layout can collapse to
                              // one line on Android. Full text clips only at
                              // the viewport, never at an arbitrary line cap.
                              overflow: isFull
                                  ? TextOverflow.clip
                                  : TextOverflow.ellipsis,
                            ),
                            if (previewOverflows) ...[
                              const SizedBox(height: AppSpacing.xs),
                              TextButton(
                                onPressed: hasMore
                                    ? _advanceDescription
                                    : _collapseDescription,
                                child: Text(
                                  hasMore
                                      ? context.l10n.poiReadMore
                                      : context.l10n.poiShowLess,
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    )
                  else if (_loadFailed ||
                      _contentBundle?.isRetryable == true) ...[
                    Text(
                      context.l10n.poiNoCachedDescriptionBody,
                      style: AppTypography.bodySmall(colors.textSecondary),
                    ),
                  ] else if (!_loading) ...[
                    Text(
                      context.l10n.poiNoCachedDescriptionBody,
                      style: AppTypography.bodySmall(colors.textSecondary),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  _PoiInfoLine(
                    icon: Icons.gps_fixed_rounded,
                    text: LocaleFormatters.coordinates(
                      context,
                      poi.lat,
                      poi.lon,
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

enum _PoiDescriptionExpansion { preview, expanded, full }

class _PoiLoadingPreview extends StatelessWidget {
  final String poiId;
  final PoiDetailRouteArgs preview;

  const _PoiLoadingPreview({required this.poiId, required this.preview});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final typeColor = poiTypeColor(context, preview.type);
    final typeIcon = poiTypeIcon(preview.type);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          sliver: SliverToBoxAdapter(
            child: PoiHeroCard(
              title: preview.name,
              typeLabel: l10n.poiTypeLabel(preview.type),
              typeIcon: typeIcon,
              typeColor: typeColor,
              heroImageUrl: preview.imageUrl,
              heroTag: 'poi_origin_$poiId',
              onBack: () => context.pop(),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          sliver: SliverToBoxAdapter(
            child: LinearProgressIndicator(
              minHeight: 2,
              color: colors.accentWarm,
              backgroundColor: Colors.transparent,
            ),
          ),
        ),
      ],
    );
  }
}

class _PoiInfoLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _PoiInfoLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Icon(icon, color: colors.iconMuted, size: 16),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption(colors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Status bar — visited/planned/wishlist toggle
class PoiRelationshipStatusBar extends ConsumerWidget {
  final Poi poi;
  const PoiRelationshipStatusBar({super.key, required this.poi});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColorTokens.of(context);
    final relationshipsAsync = ref.watch(poiRelationshipStateProvider(poi.id));
    final relationships = relationshipsAsync.asData?.value;
    return PoiSectionCard(
      icon: Icons.check_circle_outline_rounded,
      title: context.l10n.poiVisitStatusTitle,
      accentColor: colors.visited,
      child: AppActionCluster(
        children: [
          PoiStatusChip(
            label: context.l10n.poiVisited,
            icon: Icons.check_circle,
            color: colors.visited,
            selected: relationships?.visited ?? false,
            onTap: relationships != null
                ? () => _setStatus(context, ref, 'visited')
                : null,
          ),
          PoiStatusChip(
            label: context.l10n.poiWishlist,
            icon: Icons.favorite,
            color: colors.wishlist,
            selected: relationships?.wishlist ?? false,
            onTap: relationships == null
                ? null
                : () => _setStatus(context, ref, 'wishlist'),
          ),
          PoiStatusChip(
            label: context.l10n.poiPlanned,
            icon: Icons.event,
            color: colors.planned,
            selected: relationships?.planned ?? false,
            onTap: relationships == null
                ? null
                : () => _setStatus(context, ref, 'planned'),
          ),
        ],
      ),
    );
  }

  Future<void> _setStatus(
    BuildContext context,
    WidgetRef ref,
    String newStatus,
  ) async {
    final watch = Stopwatch()..start();
    if (kDebugMode || kProfileMode) {
      debugPrint('[POIPerf] status_tap action=$newStatus');
    }
    final service = ref.read(poiRelationshipOperationServiceProvider);
    final result = await service.toggleStatus(poiId: poi.id, status: newStatus);
    watch.stop();
    if (kDebugMode || kProfileMode) {
      debugPrint(
        '[POIPerf] status_operation_complete action=$newStatus '
        'durationMs=${watch.elapsedMilliseconds} '
        'outcome=${result.runtimeType}',
      );
    }
    if (context.mounted) {
      final success = result is OperationSuccess<PoiRelationshipChange>;
      final wasSelected = result is OperationSuccess<PoiRelationshipChange>
          ? result.value.previouslySelected == true
          : false;
      final message = success
          ? newStatus == 'visited'
                ? wasSelected
                      ? context.l10n.countryMapUnmarked
                      : context.l10n.countryMapMarkedVisited
                : newStatus == 'wishlist'
                ? wasSelected
                      ? context.l10n.poiStatusWishlistRemoved(poi.name)
                      : context.l10n.poiStatusWishlistAdded(poi.name)
                : wasSelected
                ? context.l10n.poiStatusPlannedRemoved(poi.name)
                : context.l10n.poiStatusPlannedAdded(poi.name)
          : result is OperationFailed<PoiRelationshipChange>
          ? context.l10n.poiVisitUpdateFailed
          : context.l10n.commonSomethingWentWrong;
      AppFeedback.showStatus(
        context,
        kind: !success
            ? AppFeedbackKind.blocked
            : newStatus == 'planned'
            ? AppFeedbackKind.planned
            : newStatus == 'wishlist'
            ? AppFeedbackKind.wishlist
            : AppFeedbackKind.visited,
        title: message,
        actionLabel: success ? context.l10n.commonUndo : null,
        onAction: success
            ? () async {
                await service.undo(result.value.undoToken);
              }
            : null,
      );
    }
  }
}

class _MemoryCard extends StatelessWidget {
  final MemoryEntry memory;
  final WidgetRef ref;
  const _MemoryCard({required this.memory, required this.ref});

  @override
  Widget build(BuildContext context) {
    final photosAsync = ref.watch(photosByMemoryProvider(memory.id));
    final date = DateTime.fromMillisecondsSinceEpoch(memory.entryDateTime);
    final dateStr = LocaleFormatters.shortDate(context, date);

    return photosAsync.when(
      data: (photos) {
        final cardCoverPath = photos.isEmpty
            ? null
            : photos.first.thumbnailPath ?? photos.first.localPath;
        final detailCoverPath = photos.isEmpty ? null : photos.first.localPath;
        final photosLabel = photos.length > 1
            ? context.l10n.poiPhotosCount(photos.length)
            : null;
        return PoiMemoryCard(
          photoPath: cardCoverPath,
          dateLabel: dateStr,
          title: memory.title,
          note: memory.note,
          rating: memory.rating,
          photosLabel: photosLabel,
          heroTag: memoryCoverHeroTag(memory.id, origin: 'poi'),
          onTap: () async {
            unawaited(
              precacheMemoryDetailCover(context, path: detailCoverPath),
            );
            await context.push(
              '/memory/${Uri.encodeComponent(memory.id)}?origin=poi',
              extra: MemoryDetailRouteArgs(
                coverPath: detailCoverPath,
                coverAspectRatio: null,
              ),
            );
          },
        );
      },
      loading: () => PoiMemoryCard(
        dateLabel: dateStr,
        title: memory.title,
        note: memory.note,
        rating: memory.rating,
        heroTag: memoryCoverHeroTag(memory.id, origin: 'poi'),
        onTap: () => context.push(
          '/memory/${Uri.encodeComponent(memory.id)}?origin=poi',
          extra: const MemoryDetailRouteArgs(),
        ),
      ),
      error: (_, _) => PoiMemoryCard(
        dateLabel: dateStr,
        title: memory.title,
        note: memory.note,
        rating: memory.rating,
        heroTag: memoryCoverHeroTag(memory.id, origin: 'poi'),
        onTap: () => context.push(
          '/memory/${Uri.encodeComponent(memory.id)}?origin=poi',
          extra: const MemoryDetailRouteArgs(),
        ),
      ),
    );
  }
}

/// Memory header with quick and detailed creation actions.
class _MemoryHeaderWithButtons extends ConsumerWidget {
  final String poiId;
  final Poi poi;
  final AsyncValue<List<MemoryEntry>> memoriesAsync;

  const _MemoryHeaderWithButtons({
    required this.poiId,
    required this.poi,
    required this.memoriesAsync,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final placeAsync = ref.watch(destinationProvider(poi.travelPlaceId));
    final poiName = ref
        .watch(
          localizedPoiNameProvider((
            poi: poi,
            languageCode: locale.languageCode,
          )),
        )
        .maybeWhen(data: (value) => value, orElse: () => poi.name);
    final place = placeAsync.maybeWhen(
      data: (value) => value,
      orElse: () => null,
    );
    final placeName = place == null
        ? null
        : ref
              .watch(
                localizedPlaceNameProvider((
                  place: place,
                  languageCode: locale.languageCode,
                )),
              )
              .maybeWhen(data: (value) => value, orElse: () => place.name);

    final colors = AppColorTokens.of(context);
    final memoryTitle = memoriesAsync.maybeWhen(
      skipLoadingOnReload: true,
      skipLoadingOnRefresh: true,
      data: (memories) => '${l10n.poiMemories} (${memories.length})',
      orElse: () => l10n.poiMemories,
    );

    return PoiSectionCard(
      icon: Icons.photo_library_rounded,
      title: memoryTitle,
      accentColor: colors.accentWarm,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Normal phone cards retain one concise action row. Stack only on a
          // genuinely narrow surface, where two readable labels cannot fit.
          final compact = constraints.maxWidth < 280;
          final quick = EditorialSecondaryButton(
            label: l10n.poiQuickAdd,
            icon: Icons.bolt_rounded,
            expand: true,
            onPressed: () {
              context.push(
                '/poi/${Uri.encodeComponent(poiId)}/memory/quick',
                extra: {'poiName': poiName, 'placeName': placeName},
              );
            },
          );
          final full = EditorialPrimaryButton(
            label: l10n.poiAddMemory,
            icon: Icons.add_rounded,
            expand: true,
            onPressed: () =>
                context.push('/poi/${Uri.encodeComponent(poiId)}/memory/new'),
          );
          return AppActionCluster(stack: compact, children: [quick, full]);
        },
      ),
    );
  }
}
