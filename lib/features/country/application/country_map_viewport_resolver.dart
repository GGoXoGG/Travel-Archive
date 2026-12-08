import 'dart:math' as math;

import 'country_map_disclosure_engine.dart';
import 'country_surface_models.dart';
import 'country_surface_policy_registry.dart';

class CountryMapViewportPlan {
  final SurfaceBounds bounds;
  final double minZoom;
  final double maxZoom;

  const CountryMapViewportPlan({
    required this.bounds,
    required this.minZoom,
    required this.maxZoom,
  });

  double get centerLat => (bounds.minLat + bounds.maxLat) / 2;

  double get centerLon => (bounds.minLon + bounds.maxLon) / 2;
}

abstract final class CountryMapViewportResolver {
  static CountryMapViewportPlan resolveInitialCamera({
    required List<SurfaceNode> nodes,
    required double fallbackLat,
    required double fallbackLon,
    required CountrySurfacePolicy policy,
  }) {
    if (nodes.isEmpty) {
      return CountryMapViewportPlan(
        bounds: SurfaceBounds(
          minLat: fallbackLat - 1.2,
          minLon: fallbackLon - 1.2,
          maxLat: fallbackLat + 1.2,
          maxLon: fallbackLon + 1.2,
        ),
        minZoom: 5.6,
        maxZoom: 6.4,
      );
    }

    final focusNodes = _focusNodes(nodes, policy);
    final rawBounds = _boundsForNodes(focusNodes);
    final paddedBounds = _padBounds(rawBounds);
    final spanLat = paddedBounds.maxLat - paddedBounds.minLat;
    final spanLon = paddedBounds.maxLon - paddedBounds.minLon;
    final widestSpan = math.max(spanLat, spanLon);

    final maxZoom = switch (widestSpan) {
      <= 0.35 => 10.5,
      <= 0.9 => 9.5,
      <= 1.7 => 8.4,
      <= 3.0 => 7.2,
      <= 10.0 => 6.2,
      <= 18.0 => 5.8,
      <= 32.0 => 5.0,
      _ => 4.2,
    };
    final minZoom = switch (widestSpan) {
      <= 1.7 => maxZoom - 0.65,
      <= 3.0 => maxZoom - 0.45,
      <= 10.0 => 5.7,
      <= 18.0 => 5.2,
      <= 32.0 => 4.4,
      _ => 3.5,
    };

    return CountryMapViewportPlan(
      bounds: paddedBounds,
      minZoom: minZoom,
      maxZoom: maxZoom,
    );
  }

  static List<SurfaceNode> _focusNodes(
    List<SurfaceNode> nodes,
    CountrySurfacePolicy policy,
  ) {
    if (nodes.length <=
        policy.regionalHeroLimit + policy.regionalClusterLimit) {
      return nodes;
    }

    final limit = math
        .max(policy.overviewHeroLimit, policy.regionalHeroLimit)
        .clamp(4, 12)
        .toInt();
    final sorted = [...nodes]
      ..sort((left, right) {
        final priorityCompare = CountryMapDisclosureEngine.priorityFor(
          right,
        ).compareTo(CountryMapDisclosureEngine.priorityFor(left));
        if (priorityCompare != 0) return priorityCompare;
        return right.population.compareTo(left.population);
      });
    return sorted.take(limit).toList(growable: false);
  }

  static SurfaceBounds _boundsForNodes(List<SurfaceNode> nodes) {
    if (nodes.length == 1) {
      final node = nodes.first;
      return SurfaceBounds(
        minLat: node.lat - 0.55,
        minLon: node.lon - 0.55,
        maxLat: node.lat + 0.55,
        maxLon: node.lon + 0.55,
      );
    }

    return SurfaceBounds(
      minLat: nodes.map((node) => node.lat).reduce(math.min),
      minLon: nodes.map((node) => node.lon).reduce(math.min),
      maxLat: nodes.map((node) => node.lat).reduce(math.max),
      maxLon: nodes.map((node) => node.lon).reduce(math.max),
    );
  }

  static SurfaceBounds _padBounds(SurfaceBounds bounds) {
    final latSpan = math.max(0.1, bounds.maxLat - bounds.minLat);
    final lonSpan = math.max(0.1, bounds.maxLon - bounds.minLon);
    final compact = math.max(latSpan, lonSpan) <= 1.5;
    final latPadding = compact
        ? (latSpan * 0.18).clamp(0.06, 0.28).toDouble()
        : (latSpan * 0.18).clamp(0.28, 1.6).toDouble();
    final lonPadding = compact
        ? (lonSpan * 0.18).clamp(0.06, 0.28).toDouble()
        : (lonSpan * 0.18).clamp(0.28, 2.0).toDouble();

    return SurfaceBounds(
      minLat: (bounds.minLat - latPadding).clamp(-85.0, 85.0).toDouble(),
      minLon: (bounds.minLon - lonPadding).clamp(-180.0, 180.0).toDouble(),
      maxLat: (bounds.maxLat + latPadding).clamp(-85.0, 85.0).toDouble(),
      maxLon: (bounds.maxLon + lonPadding).clamp(-180.0, 180.0).toDouble(),
    );
  }
}
