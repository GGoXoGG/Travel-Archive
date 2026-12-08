import 'package:flutter/foundation.dart';
import 'dart:ui' show DisplayFeature, DisplayFeatureType, DisplayFeatureState;
import 'package:flutter/widgets.dart';

/// Window-space usable rectangles. A flat, non-occluding fold does not split
/// the display. Occluding hinges and half-open folds do.
class AppDisplayRegions {
  const AppDisplayRegions(this.regions);
  final List<Rect> regions;
  factory AppDisplayRegions.resolve(Size size, List<DisplayFeature> features) {
    var regions = <Rect>[Offset.zero & size];
    for (final feature in features) {
      if (feature.type != DisplayFeatureType.hinge &&
          !(feature.type == DisplayFeatureType.fold &&
              feature.state == DisplayFeatureState.postureHalfOpened)) {
        continue;
      }
      final hinge = feature.bounds;
      final next = <Rect>[];
      for (final region in regions) {
        if (hinge.top <= region.top &&
            hinge.bottom >= region.bottom &&
            hinge.left > region.left &&
            hinge.right < region.right) {
          next.add(
            Rect.fromLTRB(region.left, region.top, hinge.left, region.bottom),
          );
          next.add(
            Rect.fromLTRB(hinge.right, region.top, region.right, region.bottom),
          );
        } else if (hinge.left <= region.left &&
            hinge.right >= region.right &&
            hinge.top > region.top &&
            hinge.bottom < region.bottom) {
          next.add(
            Rect.fromLTRB(region.left, region.top, region.right, hinge.top),
          );
          next.add(
            Rect.fromLTRB(
              region.left,
              hinge.bottom,
              region.right,
              region.bottom,
            ),
          );
        } else {
          next.add(region);
        }
      }
      regions = next;
    }
    return AppDisplayRegions(List.unmodifiable(regions));
  }
}

/// Geometry relative to the retained navigator's content bounds. Routes can
/// consume these continuous rectangles without owning another navigator.
class AppRegionScope extends InheritedWidget {
  const AppRegionScope({
    super.key,
    required this.regions,
    this.effectiveRect,
    required super.child,
  });
  final List<Rect> regions;

  /// The hosting continuous rectangle in the parent's content coordinates.
  /// Null on flat displays preserves window-level adaptive behavior; local
  /// padding/navigation constraints remain the responsibility of LayoutBuilder.
  final Rect? effectiveRect;
  Size? get effectiveSize => effectiveRect?.size;
  static AppRegionScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppRegionScope>();
  static List<Rect> of(BuildContext context) =>
      maybeOf(context)?.regions ?? const [];
  @override
  bool updateShouldNotify(AppRegionScope oldWidget) =>
      effectiveRect != oldWidget.effectiveRect ||
      !listEquals(regions, oldWidget.regions);
}

class AppMultiRegionScope extends InheritedWidget {
  const AppMultiRegionScope({
    super.key,
    required this.active,
    required super.child,
  });
  final bool active;
  static bool activeOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<AppMultiRegionScope>()
          ?.active ??
      false;
  @override
  bool updateShouldNotify(AppMultiRegionScope oldWidget) =>
      active != oldWidget.active;
}

/// Primary content and contextual content retain stable slots in both modes.
/// Ordinary pages use one continuous region; supported pages use both sides.
class AppMultiRegionContent extends StatelessWidget {
  const AppMultiRegionContent({
    super.key,
    required this.primary,
    this.supporting,
    this.overlaySupportingWhenFlat = false,
  });
  final Widget primary;
  final Widget? supporting;
  final bool overlaySupportingWhenFlat;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scope = AppRegionScope.maybeOf(context);
      final regions = scope?.regions ?? const <Rect>[];
      final split =
          regions.length == 2 &&
          regions.first.top == regions.last.top &&
          regions.first.width >= 280 &&
          regions.last.width >= 320 &&
          supporting != null;
      final whole = Offset.zero & constraints.biggest;
      final primaryRect = split
          ? regions.last
          : regions.isNotEmpty
          ? regions.reduce(
              (a, b) =>
                  a.size.longestSide * a.size.shortestSide >=
                      b.size.longestSide * b.size.shortestSide
                  ? a
                  : b,
            )
          : whole;
      // With no separating feature the shell publishes one full content region.
      final secondaryRect = split ? regions.first : primaryRect;
      return AppMultiRegionScope(
        active: split,
        child: Stack(
          children: [
            Positioned.fromRect(
              rect: primaryRect,
              child: AppRegionScope(
                regions: [Offset.zero & primaryRect.size],
                effectiveRect: scope?.effectiveRect != null
                    ? primaryRect
                    : null,
                child: primary,
              ),
            ),
            Positioned.fromRect(
              rect: secondaryRect,
              child: Offstage(
                offstage: !split && !overlaySupportingWhenFlat,
                child: AppRegionScope(
                  regions: [Offset.zero & secondaryRect.size],
                  effectiveRect: scope?.effectiveRect != null
                      ? secondaryRect
                      : null,
                  child: supporting ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Stable shell slots. In book posture supported routes receive both remaining
/// content regions; ordinary routes receive the larger continuous region.
/// In tabletop posture rail and content share the same ergonomic region.
class AppRegionShell extends StatelessWidget {
  const AppRegionShell({
    super.key,
    required this.navigation,
    required this.content,
    required this.navigationWidth,
    this.supportsMultipleRegions = false,
  });
  final Widget navigation, content;
  final double navigationWidth;
  final bool supportsMultipleRegions;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final regions = AppDisplayRegions.resolve(
        // Shell constraints and OS display features are global geometry, never
        // the adaptive metrics inherited from a content-region scope.
        constraints.biggest,
        MediaQuery.of(context).displayFeatures,
      ).regions;
      final first = regions.first;
      final last = regions.last;
      final book = regions.length == 2 && first.top == last.top;
      final multi =
          book &&
          supportsMultipleRegions &&
          first.width - navigationWidth >= 280 &&
          last.width >= 320;
      final continuous = regions.reduce(
        (a, b) => a.width * a.height >= b.width * b.height ? a : b,
      );
      final navigationRegion = book ? first : continuous;
      final contentRect = multi
          ? Rect.fromLTRB(
              first.left + navigationWidth,
              first.top,
              last.right,
              last.bottom,
            )
          : book
          ? last
          : Rect.fromLTRB(
              continuous.left + navigationWidth,
              continuous.top,
              continuous.right,
              continuous.bottom,
            );
      final contentRegions = multi
          ? [
              Rect.fromLTRB(
                first.left + navigationWidth,
                first.top,
                first.right,
                first.bottom,
              ).shift(-contentRect.topLeft),
              last.shift(-contentRect.topLeft),
            ]
          : [Offset.zero & contentRect.size];
      return Stack(
        children: [
          Positioned(
            left: navigationRegion.left,
            top: navigationRegion.top,
            width: navigationWidth,
            height: navigationRegion.height,
            child: navigation,
          ),
          Positioned.fromRect(
            rect: contentRect,
            child: AppRegionScope(
              regions: contentRegions,
              // A multi-region coordinator can discover both rectangles, but
              // ordinary content decisions use its primary continuous region.
              effectiveRect: regions.length > 1 ? contentRegions.last : null,
              child: content,
            ),
          ),
        ],
      );
    },
  );
}

/// Pushed routes without a shell still avoid separating display features.
class AppContinuousRegion extends StatelessWidget {
  const AppContinuousRegion({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final parentScope = AppRegionScope.maybeOf(context);
      // A shell has already translated these rectangles into content space.
      // Reapplying OS hinge coordinates inside it would split the wrong space
      // or erase the effective metrics of an already continuous route.
      final regions =
          parentScope?.regions ??
          AppDisplayRegions.resolve(
            constraints.biggest,
            MediaQuery.of(context).displayFeatures,
          ).regions;
      final region = regions.reduce(
        (a, b) => a.width * a.height >= b.width * b.height ? a : b,
      );
      return Stack(
        children: [
          Positioned.fromRect(
            rect: region,
            child: AppRegionScope(
              regions: [Offset.zero & region.size],
              effectiveRect:
                  parentScope?.effectiveRect != null || regions.length > 1
                  ? region
                  : null,
              child: child,
            ),
          ),
        ],
      );
    },
  );
}
