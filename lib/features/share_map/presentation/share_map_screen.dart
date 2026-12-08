import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data' as typed_data;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/design/app_design.dart';
import '../../../core/utils/share_sheet_origin.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../app/providers/dashboard_providers.dart';
import '../../../app/providers/entity_providers.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../stats/presentation/stats_ui.dart';
import '../data/share_map_data.dart';
import '../data/share_map_theme.dart';
import 'share_map_composer.dart';
import 'share_map_painter.dart';

class ShareMapScreen extends ConsumerStatefulWidget {
  const ShareMapScreen({super.key});

  @override
  ConsumerState<ShareMapScreen> createState() => _ShareMapScreenState();
}

class _ShareMapScreenState extends ConsumerState<ShareMapScreen> {
  final GlobalKey _repaintKey = GlobalKey();

  GeoJsonData? _geoData;
  bool _loading = true;

  // ── Composer state ─────────────────────────────
  ShareMapTheme _theme = ShareMapTheme.dark;
  ShareMapFormat _format = ShareMapFormat.post;
  ShareMapLayers _layers = const ShareMapLayers();
  ShareMapStatToggles _statToggles = const ShareMapStatToggles();

  // Optional title
  bool _titleEnabled = false;
  String _titleText = '';
  final _titleController = TextEditingController();

  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _loadGeoData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _loadGeoData() async {
    GeoJsonData.clearCache();
    final data = await GeoJsonData.load();
    if (mounted) {
      setState(() {
        _geoData = data;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final countriesAsync = ref.watch(allCountriesProvider);
    final statsAsync = ref.watch(travelStatsProvider);

    return StatsPageShell(
      child: SafeArea(
        child: Column(
          children: [
            _ShareMapCompactHeader(
              title: l10n.shareMapTitle,
              subtitle: l10n.shareMapCtaSubtitle,
            ),
            Expanded(
              child: MotionFadeSwitcher(
                duration: MotionDurations.skeletonSwap,
                beginOffsetY: 0.01,
                child: _loading
                    ? _shareMapLoadingState(
                        key: const ValueKey('share-map-geo-loading'),
                      )
                    : countriesAsync.when(
                        data: (countries) {
                          final statusMap = <String, String>{};
                          for (final c in countries) {
                            if (c.status.isNotEmpty && c.status != 'default') {
                              statusMap[c.id] = c.status;
                            }
                          }

                          return statsAsync.when(
                            data: (dashboard) {
                              final mapStats = ShareMapStats(
                                countriesVisited: dashboard.visitedCountries,
                                destinationsVisited:
                                    dashboard.totalDestinations,
                                placesVisited: dashboard.totalPlaces,
                                totalCountries: dashboard.worldCountryCount,
                              );
                              return _buildBody(statusMap, mapStats);
                            },
                            loading: () => _shareMapLoadingState(
                              key: const ValueKey('share-map-stats-loading'),
                            ),
                            error: (e, _) => _shareMapErrorState(
                              key: const ValueKey('share-map-stats-error'),
                            ),
                          );
                        },
                        loading: () => _shareMapLoadingState(
                          key: const ValueKey('share-map-countries-loading'),
                        ),
                        error: (e, _) => _shareMapErrorState(
                          key: const ValueKey('share-map-countries-error'),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shareMapLoadingState({required Key key}) {
    return StatsStateCard(
      key: key,
      icon: Icons.map_rounded,
      title: context.l10n.shareMapTitle,
      subtitle: context.l10n.commonLoading,
      fillHeight: true,
      action: SizedBox.square(
        dimension: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColorTokens.of(context).accentWarm,
        ),
      ),
    );
  }

  Widget _shareMapErrorState({required Key key}) {
    return StatsStateCard(
      key: key,
      icon: Icons.error_outline_rounded,
      title: context.l10n.commonSomethingWentWrong,
      subtitle: context.l10n.commonTryAgainLater,
      accentColor: AppColorTokens.of(context).error,
      fillHeight: true,
      action: EditorialSecondaryButton(
        label: context.l10n.commonRetry,
        icon: Icons.refresh_rounded,
        onPressed: _loadGeoData,
      ),
    );
  }

  Widget _buildBody(Map<String, String> statusMap, ShareMapStats stats) {
    final resolvedTitle = (_titleEnabled && _titleText.isNotEmpty)
        ? _titleText
        : null;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return LayoutBuilder(
      key: const ValueKey('share-map-body-ready'),
      builder: (context, viewport) {
        final preview = AnimatedSectionReveal(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.xs,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final ratio = _format.aspectRatio;
                final widthFromHeight = constraints.maxHeight * ratio;
                final formatCap = _format == ShareMapFormat.story
                    ? 340.0
                    : 560.0;
                final previewWidth = math.min(
                  math.min(constraints.maxWidth, widthFromHeight),
                  formatCap,
                );
                return Center(
                  child: AnimatedContainer(
                    duration: MotionDurations.card,
                    curve: MotionCurves.entrance,
                    width: previewWidth,
                    child: SizedBox(
                      key: const Key('share-map-main-preview'),
                      width: previewWidth,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _theme.background,
                          borderRadius: AppRadius.borderXl,
                          border: Border.all(
                            color: AppColorTokens.of(context).outlineSoft,
                          ),
                          boxShadow: AppShadows.softCard,
                        ),
                        child: ClipRRect(
                          borderRadius: AppRadius.borderXl,
                          child: ShareMapComposer(
                            repaintKey: _repaintKey,
                            geoData: _geoData!,
                            countryStatuses: statusMap,
                            stats: stats,
                            theme: _theme,
                            format: _format,
                            layers: _layers,
                            statToggles: _statToggles,
                            title: resolvedTitle,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        if (viewport.maxWidth >= 600 && viewport.maxHeight < 480) {
          return Row(
            key: const ValueKey('share-map-landscape'),
            children: [
              Expanded(child: preview),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: _inlineControlsPanel(),
                      ),
                    ),
                    if (!keyboardOpen) _primaryActions(),
                  ],
                ),
              ),
            ],
          );
        }
        return Column(
          children: [
            Expanded(child: preview),
            AnimatedSectionReveal(
              delay: AppMotion.revealDelay1,
              child: _inlineControlsPanel(),
            ),
            Offstage(
              offstage: keyboardOpen,
              child: AnimatedSectionReveal(
                delay: AppMotion.revealDelay2,
                child: _primaryActions(),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _primaryActions() {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceGlassLike,
          border: Border(top: BorderSide(color: colors.outlineSoft)),
          boxShadow: AppShadows.raisedPanel,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1);
            final stacked = constraints.maxWidth < 330 || textScale > 1.45;
            final actions = <Widget>[
              _ExportButton(
                icon: Icons.download_rounded,
                label: l10n.shareMapSave,
                color: AppColorTokens.of(context).visited,
                filled: true,
                isLoading: _isExporting,
                onTap: _isExporting ? null : () => _export(shareAfter: false),
              ),
              _ExportButton(
                icon: Icons.share_rounded,
                label: l10n.shareMapShare,
                color: AppColorTokens.of(context).planned,
                filled: true,
                isLoading: _isExporting,
                onTap: _isExporting ? null : () => _export(shareAfter: true),
              ),
            ];
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var index = 0; index < actions.length; index++) ...[
                    actions[index],
                    if (index != actions.length - 1)
                      const SizedBox(height: AppSpacing.xs),
                  ],
                ],
              );
            }
            return Row(
              children: [
                for (var index = 0; index < actions.length; index++) ...[
                  Expanded(child: actions[index]),
                  if (index != actions.length - 1)
                    const SizedBox(width: AppSpacing.xs),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _inlineControlsPanel() {
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: DecoratedBox(
        key: const Key('share-map-inline-controls'),
        decoration: BoxDecoration(
          color: colors.surfaceGlassLike,
          borderRadius: AppRadius.borderXl,
          border: Border.all(color: colors.outlineSoft),
          boxShadow: AppShadows.softCard,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 500 &&
                      MediaQuery.textScalerOf(context).scale(1) > 1.3) {
                    return Column(
                      children: [
                        _formatSelector(),
                        const SizedBox(height: AppSpacing.xs),
                        _themeSelector(),
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _formatSelector()),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(child: _themeSelector()),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              _layerToggles(),
              const SizedBox(height: AppSpacing.xs),
              _statTogglesRow(),
              const SizedBox(height: AppSpacing.xs),
              _titleSection(),
            ],
          ),
        ),
      ),
    );
  }

  void _updateManualCustomization(VoidCallback mutation) {
    setState(mutation);
  }

  // ─── Format selector ──────────────────────────────────────
  Widget _formatSelector() {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    return _ControlGroup(
      label: l10n.shareMapFormatSection,
      child: Row(
        children: ShareMapFormat.values.map((f) {
          final selected = f == _format;
          return Expanded(
            child: PressableScale(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: ValueKey('share-map-format-${f.name}'),
                  onTap: () => _updateManualCustomization(() => _format = f),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: AnimatedContainer(
                    duration: MotionDurations.card,
                    curve: MotionCurves.entrance,
                    constraints: const BoxConstraints(minHeight: 34),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxs,
                      vertical: AppSpacing.xxs,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? colors.primaryActionDark
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _formatLabel(l10n, f),
                          style: TextStyle(
                            color: selected
                                ? colors.primaryActionForeground
                                : colors.textSecondary,
                            fontSize: 11,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Theme selector ───────────────────────────────────────
  Widget _themeSelector() {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    return _ControlGroup(
      label: l10n.shareMapThemeSection,
      child: Row(
        children: ShareMapTheme.all.map((t) {
          final selected = t.id == _theme.id;
          return Expanded(
            child: PressableScale(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: ValueKey('share-map-theme-${t.id}'),
                  onTap: () => _updateManualCustomization(() => _theme = t),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: AnimatedContainer(
                    duration: MotionDurations.card,
                    curve: MotionCurves.entrance,
                    constraints: const BoxConstraints(minHeight: 34),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxs,
                      vertical: AppSpacing.xxs,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? t.id == 'dark'
                                ? t.background
                                : colors.canvasWarm
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: selected && t.id != 'dark'
                          ? Border.all(color: colors.outlineStrong)
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: t.background,
                            shape: BoxShape.circle,
                            border: Border.all(color: t.border),
                          ),
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            _themeLabel(l10n, t),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: selected
                                  ? t.id == 'dark'
                                        ? t.textPrimary
                                        : colors.textPrimary
                                  : colors.textSecondary,
                              fontSize: 10.5,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Layer toggles ────────────────────────────────────────
  Widget _layerToggles() {
    final l10n = context.l10n;
    return _ControlGroup(
      label: l10n.shareMapLayersSection,
      child: Row(
        children: [
          _chip(
            l10n.statsVisited,
            AppColorTokens.of(context).visited,
            _layers.showVisited,
            (v) => _updateManualCustomization(
              () => _layers = _layers.copyWith(showVisited: v),
            ),
            key: const ValueKey('share-map-layer-visited'),
          ),
          const SizedBox(width: AppSpacing.xxs),
          _chip(
            l10n.statsPlanned,
            AppColorTokens.of(context).planned,
            _layers.showPlanned,
            (v) => _updateManualCustomization(
              () => _layers = _layers.copyWith(showPlanned: v),
            ),
            key: const ValueKey('share-map-layer-planned'),
          ),
          const SizedBox(width: AppSpacing.xxs),
          _chip(
            l10n.statsWishlist,
            AppColorTokens.of(context).wishlist,
            _layers.showWishlist,
            (v) => _updateManualCustomization(
              () => _layers = _layers.copyWith(showWishlist: v),
            ),
            key: const ValueKey('share-map-layer-wishlist'),
          ),
        ],
      ),
    );
  }

  // ─── Per-stat toggles ─────────────────────────────────────
  Widget _statTogglesRow() {
    final l10n = context.l10n;
    return _ControlGroup(
      label: l10n.shareMapStatsSection,
      child: Row(
        children: [
          _chip(
            l10n.statsCountriesCount,
            AppColorTokens.of(context).visited,
            _statToggles.showCountries,
            (v) => _updateManualCustomization(
              () => _statToggles = _statToggles.copyWith(showCountries: v),
            ),
          ),
          const SizedBox(width: AppSpacing.xxs),
          _chip(
            l10n.statsDestinationsCount,
            AppColorTokens.of(context).planned,
            _statToggles.showDestinations,
            (v) => _updateManualCustomization(
              () => _statToggles = _statToggles.copyWith(showDestinations: v),
            ),
          ),
          const SizedBox(width: AppSpacing.xxs),
          _chip(
            l10n.statsPlacesCount,
            AppColorTokens.of(context).wishlist,
            _statToggles.showPlaces,
            (v) => _updateManualCustomization(
              () => _statToggles = _statToggles.copyWith(showPlaces: v),
            ),
          ),
          const SizedBox(width: AppSpacing.xxs),
          _chip(
            l10n.shareMapExplored,
            AppColorTokens.of(context).textPrimary,
            _statToggles.showExplored,
            (v) => _updateManualCustomization(
              () => _statToggles = _statToggles.copyWith(showExplored: v),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Reusable chip ────────────────────────────────────────
  Widget _chip(
    String label,
    Color color,
    bool active,
    ValueChanged<bool> onChanged, {
    Key? key,
  }) {
    return Expanded(
      child: PressableScale(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: key,
            onTap: () => onChanged(!active),
            borderRadius: BorderRadius.circular(8),
            child: AnimatedContainer(
              duration: MotionDurations.card,
              curve: MotionCurves.entrance,
              constraints: const BoxConstraints(minHeight: 32),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
              decoration: BoxDecoration(
                color: active
                    ? color.withValues(alpha: 0.16)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: active
                      ? color.withValues(alpha: 0.42)
                      : Colors.transparent,
                ),
              ),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    color: active
                        ? color
                        : AppColorTokens.of(context).textMuted,
                    fontSize: 9.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Title section ────────────────────────────────────────
  Widget _titleSection() {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    return AnimatedSize(
      duration: MotionDurations.card,
      curve: MotionCurves.entrance,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                l10n.shareMapTitleSection,
                style: AppTypography.caption(
                  colors.textMuted,
                ).copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              SizedBox(
                height: 30,
                child: Switch.adaptive(
                  value: _titleEnabled,
                  activeTrackColor: AppColorTokens.of(context).visited,
                  onChanged: (v) =>
                      _updateManualCustomization(() => _titleEnabled = v),
                ),
              ),
            ],
          ),
          if (_titleEnabled) ...[
            const SizedBox(height: AppSpacing.xs),
            Container(
              decoration: BoxDecoration(
                color: colors.surfaceRaised,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: colors.outlineSoft),
              ),
              child: TextField(
                controller: _titleController,
                style: AppTypography.bodySmall(colors.textPrimary),
                decoration: InputDecoration(
                  hintText: l10n.shareMapDefaultTitle,
                  hintStyle: AppTypography.bodySmall(colors.textMuted),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.sm,
                  ),
                  isDense: true,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                onChanged: (v) =>
                    _updateManualCustomization(() => _titleText = v),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatLabel(AppLocalizations l10n, ShareMapFormat format) {
    return switch (format) {
      ShareMapFormat.post => l10n.shareMapFormatPost,
      ShareMapFormat.story => l10n.shareMapFormatStory,
    };
  }

  String _themeLabel(AppLocalizations l10n, ShareMapTheme theme) {
    return switch (theme.id) {
      'dark' => l10n.shareMapThemeDark,
      _ => l10n.shareMapThemeLight,
    };
  }

  // ─── Export logic ─────────────────────────────────────────
  Future<void> _export({required bool shareAfter}) async {
    if (_isExporting) return;

    final l10n = context.l10n;
    setState(() => _isExporting = true);

    try {
      // Wait a frame so RepaintBoundary is stable
      await Future.delayed(const Duration(milliseconds: 100));

      final image = await ShareMapComposer.captureImage(
        _repaintKey,
        targetWidth: _format.width * 4, // 4320px
      );
      if (image == null) throw StateError('capture_failed');

      final typed_data.ByteData? byteData;
      try {
        byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      if (byteData == null) throw StateError('encoding_failed');

      final bytes = byteData.buffer.asUint8List();

      final dir = await getTemporaryDirectory();
      final filePath =
          '${dir.path}/travel_map_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File(filePath);
      await file.writeAsBytes(bytes);

      if (!mounted) return;

      if (shareAfter) {
        await SharePlus.instance.share(
          ShareParams(
            sharePositionOrigin: shareSheetOrigin(context),
            files: [XFile(filePath)],
            text: _titleEnabled && _titleText.isNotEmpty ? _titleText : null,
          ),
        );
      } else {
        // Save directly to device gallery
        await Gal.putImage(filePath, album: 'Travel Archive');
        if (mounted) {
          AppFeedback.showStatus(
            context,
            kind: AppFeedbackKind.saved,
            title: l10n.shareMapSavedToGallery,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: l10n.shareMapExportFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }
}

// ══════════════════════════════════════════════════════════════
//  Reusable sub-widgets
// ══════════════════════════════════════════════════════════════

class _ShareMapCompactHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _ShareMapCompactHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          const AppRouteLeadingButton(close: true, fallbackLocation: '/stats'),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.cardTitle(
                    colors.textPrimary,
                  ).copyWith(fontSize: 22, height: 1.05),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
        ],
      ),
    );
  }
}

class _ControlGroup extends StatelessWidget {
  final String label;
  final Widget child;

  const _ControlGroup({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(
              label,
              style: AppTypography.caption(colors.textMuted).copyWith(
                fontSize: 10,
                height: 1,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.25,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceSoft.withValues(alpha: 0.72),
            borderRadius: AppRadius.borderMd,
            border: Border.all(
              color: colors.outlineSoft.withValues(alpha: 0.82),
            ),
          ),
          child: Padding(padding: const EdgeInsets.all(3), child: child),
        ),
      ],
    );
  }
}

class _ExportButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool filled;
  final bool isLoading;
  final VoidCallback? onTap;

  const _ExportButton({
    required this.icon,
    required this.label,
    required this.color,
    this.filled = false,
    required this.isLoading,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final filledForeground = AppContentContrastColors.foregroundOn(color);
    return PressableScale(
      enabled: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: AnimatedContainer(
            duration: MotionDurations.card,
            curve: MotionCurves.entrance,
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.sm,
              horizontal: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: filled
                    ? [color, Color.lerp(color, colors.primaryInk, 0.14)!]
                    : [
                        color.withValues(alpha: 0.2),
                        color.withValues(alpha: 0.08),
                      ],
              ),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: filled
                    ? Colors.white.withValues(alpha: 0.22)
                    : color.withValues(alpha: 0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: filled ? 0.24 : 0.1),
                  blurRadius: filled ? 14 : 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: filled ? filledForeground : color,
                    ),
                  )
                else
                  Icon(
                    icon,
                    color: filled ? filledForeground : color,
                    size: 20,
                  ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: onTap == null
                          ? colors.textMuted
                          : filled
                          ? filledForeground
                          : color,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0,
                    ),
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
