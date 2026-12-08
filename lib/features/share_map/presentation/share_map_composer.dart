import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../l10n/app_localizations.dart';
import '../data/share_map_data.dart';
import '../data/share_map_theme.dart';
import 'share_map_painter.dart';

/// Assembles the final export image.
///
/// Architecture:
///   Stack layer 1: Map fills ENTIRE canvas (Positioned.fill)
///   Stack layer 2: Optional title at top (gradient scrim)
///   Stack layer 3: Legend + dynamic stats at bottom (gradient scrim)
const String _shareMapFontFamily = 'Inter';

class ShareMapComposer extends StatelessWidget {
  final GlobalKey repaintKey;
  final GeoJsonData geoData;
  final Map<String, String> countryStatuses;
  final ShareMapStats stats;
  final ShareMapTheme theme;
  final ShareMapFormat format;
  final ShareMapLayers layers;
  final ShareMapStatToggles statToggles;
  final String? title; // optional top title

  const ShareMapComposer({
    super.key,
    required this.repaintKey,
    required this.geoData,
    required this.countryStatuses,
    required this.stats,
    required this.theme,
    required this.format,
    required this.layers,
    required this.statToggles,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: repaintKey,
      child: AspectRatio(
        aspectRatio: format.aspectRatio,
        child: Stack(
          children: [
            // ── Layer 1: Map fills ENTIRE canvas ────
            Positioned.fill(
              child: CustomPaint(
                painter: ShareMapPainter(
                  geoData: geoData,
                  countryStatuses: countryStatuses,
                  theme: theme,
                  layers: layers,
                  projection: projectionForFormat(format),
                ),
                size: Size.infinite,
              ),
            ),

            // ── Layer 2: Optional title at top ────
            if (title != null && title!.isNotEmpty)
              Positioned(left: 0, right: 0, top: 0, child: _topTitle()),

            // ── Layer 3: Bottom overlay (legend + stats) ────
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _bottomOverlay(context),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Top title with subtle gradient scrim ──────────────────
  Widget _topTitle() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            theme.background,
            theme.background.withValues(alpha: 0.7),
            theme.background.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        28,
        format == ShareMapFormat.story ? 40 : 20,
        28,
        24,
      ),
      child: Text(
        title!,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: _shareMapFontFamily,
          color: theme.textPrimary.withValues(alpha: 0.85),
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          height: 1.3,
        ),
      ),
    );
  }

  // ─── Bottom overlay (legend + dynamic stats) ───────────────
  Widget _bottomOverlay(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            theme.background.withValues(alpha: 0.0),
            theme.background.withValues(alpha: 0.85),
            theme.background,
          ],
          stops: const [0.0, 0.35, 0.7],
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        format == ShareMapFormat.story ? 24 : 16,
        24,
        format == ShareMapFormat.story ? 48 : 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(fit: BoxFit.scaleDown, child: _legend(context)),
          if (statToggles.hasAny) ...[
            const SizedBox(height: 20),
            _dynamicStatsRow(context),
          ],
        ],
      ),
    );
  }

  // ─── Legend ────────────────────────────────────────────────
  Widget _legend(BuildContext context) {
    final l10n = context.l10n;
    final items = <Widget>[];
    if (layers.showVisited) {
      items.add(_dot(theme.visited, l10n.statsVisited));
    }
    if (layers.showPlanned) {
      items.add(_dot(theme.planned, l10n.statsPlanned));
    }
    if (layers.showWishlist) {
      items.add(_dot(theme.wishlist, l10n.statsWishlist));
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 16),
          items[i],
        ],
      ],
    );
  }

  Widget _dot(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(
        label,
        style: TextStyle(
          fontFamily: _shareMapFontFamily,
          color: theme.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.3,
        ),
      ),
    ],
  );

  // ─── Dynamic Stats Row ─────────────────────────────────────
  // Renders only the stats that are toggled on.
  // 1 stat = premium centered large number
  // 2-4 stats = row with dot separators, auto-spaced
  Widget _dynamicStatsRow(BuildContext context) {
    final l10n = context.l10n;
    final pct = (stats.worldExploredFraction * 100).toStringAsFixed(1);
    final entries = <_StatEntry>[];

    if (statToggles.showCountries) {
      entries.add(
        _StatEntry(
          '${stats.countriesVisited}',
          l10n.statsCountriesCount,
          false,
        ),
      );
    }
    if (statToggles.showDestinations) {
      entries.add(
        _StatEntry(
          '${stats.destinationsVisited}',
          l10n.statsDestinationsCount,
          false,
        ),
      );
    }
    if (statToggles.showPlaces) {
      entries.add(
        _StatEntry('${stats.placesVisited}', l10n.statsPlacesCount, false),
      );
    }
    if (statToggles.showExplored) {
      entries.add(_StatEntry('$pct%', l10n.shareMapExplored, true));
    }

    if (entries.isEmpty) return const SizedBox.shrink();

    // Single stat — display larger and centered
    if (entries.length == 1) {
      final e = entries.first;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            e.value,
            style: TextStyle(
              fontFamily: _shareMapFontFamily,
              color: e.accent ? theme.textPrimary : theme.textSecondary,
              fontSize: 44,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.2,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            e.label,
            style: TextStyle(
              fontFamily: _shareMapFontFamily,
              color: theme.textMuted,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    // Multiple stats — row with separators
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (int i = 0; i < entries.length; i++) ...[
            if (i > 0) _sep(),
            _statColumn(entries[i]),
          ],
        ],
      ),
    );
  }

  Widget _statColumn(_StatEntry e) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          e.value,
          style: TextStyle(
            fontFamily: _shareMapFontFamily,
            color: e.accent ? theme.textPrimary : theme.textSecondary,
            fontSize: e.accent ? 38 : 34,
            fontWeight: e.accent ? FontWeight.w800 : FontWeight.w700,
            letterSpacing: e.accent ? -1.0 : -0.8,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          e.label,
          style: TextStyle(
            fontFamily: _shareMapFontFamily,
            color: theme.textMuted,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _sep() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Text(
      '·',
      style: TextStyle(
        fontFamily: _shareMapFontFamily,
        color: theme.textMuted.withValues(alpha: 0.3),
        fontSize: 24,
      ),
    ),
  );

  // ─── Export helper ─────────────────────────────────────────
  static Future<ui.Image?> captureImage(
    GlobalKey key, {
    required int targetWidth,
  }) async {
    if (targetWidth <= 0) return null;

    // A route may be dismissed during the small export preparation delay.
    // Calling findRenderObject on that inactive GlobalKey context throws the
    // framework assertion shown to the user instead of yielding a recoverable
    // export failure.
    final boundaryContext = key.currentContext;
    if (boundaryContext == null || !boundaryContext.mounted) return null;
    final renderObject = boundaryContext.findRenderObject();
    if (renderObject is! RenderRepaintBoundary ||
        !renderObject.attached ||
        !renderObject.hasSize ||
        renderObject.size.width <= 0) {
      return null;
    }

    final logicalWidth = renderObject.size.width;
    final pixelRatio = targetWidth / logicalWidth;

    return renderObject.toImage(pixelRatio: pixelRatio);
  }
}

class _StatEntry {
  final String value;
  final String label;
  final bool accent; // true for Explored % (gets brighter/larger treatment)
  const _StatEntry(this.value, this.label, this.accent);
}
