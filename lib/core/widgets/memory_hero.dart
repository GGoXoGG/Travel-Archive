import 'app_media_geometry.dart';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'adaptive_local_photo.dart';

const String homeHeroMemoryOrigin = 'home-hero';
const String homeRecentMemoryOrigin = 'home-recent';

String memoryCoverHeroTag(String memoryId, {required String origin}) {
  return 'memory_cover_${origin}_$memoryId';
}

RectTween memoryCoverRectTween(Rect? begin, Rect? end) {
  // Memory covers move between a compact list crop and a centered detail
  // frame. An arcing center tween makes that large surface sweep sideways
  // across unrelated cards; a direct rect interpolation keeps its spatial
  // relationship obvious in both directions.
  return RectTween(begin: begin, end: end);
}

/// The detail cover uses this fixed geometry when selecting its decode size.
/// Navigation precaching and the destination widget must share the same value
/// so they resolve to the exact same Flutter image-cache key.
// Leave room for the memory title and its location on a phone's first screen.
// Tapping the cover opens the original photo in the full-screen viewer.
const double memoryDetailCoverMaxHeight = 320;

ImageProvider<Object> memoryDetailCoverImageProvider({
  required String path,
  required Size viewportSize,
  required double devicePixelRatio,
  double? aspectRatio,
}) {
  final boundedRatio = AdaptivePhotoGeometry.boundedAspectRatio(
    aspectRatio ?? AdaptivePhotoGeometry.fallbackAspectRatio,
  );
  final cacheWidth = AdaptivePhotoGeometry.coverDecodeWidth(
    logicalWidth: viewportSize.width,
    logicalHeight: memoryDetailCoverMaxHeight,
    aspectRatio: boundedRatio,
    devicePixelRatio: devicePixelRatio,
  );
  return ResizeImage.resizeIfNeeded(cacheWidth, null, FileImage(File(path)));
}

/// Warms the exact full-width image used by the memory detail Hero.
///
/// Failure is intentionally non-fatal: navigation must remain available for
/// a missing/corrupt local file and the detail screen already owns an error
/// placeholder for that case.
Future<double?> precacheMemoryDetailCover(
  BuildContext context, {
  required String? path,
  double? aspectRatio,
}) async {
  final normalizedPath = path?.trim();
  if (normalizedPath == null || normalizedPath.isEmpty) return null;
  final media = MediaQuery.of(context);
  final resolvedAspectRatio =
      aspectRatio ?? await _readEncodedImageAspectRatio(normalizedPath);
  if (!context.mounted) return resolvedAspectRatio;
  try {
    await precacheImage(
      memoryDetailCoverImageProvider(
        path: normalizedPath,
        viewportSize: media.size,
        devicePixelRatio: media.devicePixelRatio,
        aspectRatio: resolvedAspectRatio,
      ),
      context,
    );
    return resolvedAspectRatio;
  } catch (_) {
    return resolvedAspectRatio;
  }
}

Future<double?> _readEncodedImageAspectRatio(String path) async {
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  try {
    buffer = await ui.ImmutableBuffer.fromFilePath(path);
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    if (descriptor.width <= 0 || descriptor.height <= 0) return null;
    return validMediaAspectRatio(descriptor.width / descriptor.height);
  } catch (_) {
    return null;
  } finally {
    descriptor?.dispose();
    buffer?.dispose();
  }
}

/// Keeps the already-decoded source cover alive for the complete flight.
/// The destination is precached separately and takes over only after the
/// overlay has landed, preventing a one-frame empty image between providers.
Widget memoryCoverFlightShuttleBuilder(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection flightDirection,
  BuildContext fromHeroContext,
  BuildContext toHeroContext,
) {
  // Use the uncropped detail canvas for the flight in either direction. The
  // fixed canvas prevents repeated image decodes as the flight rect changes.
  final detailContext = flightDirection == HeroFlightDirection.push
      ? toHeroContext
      : fromHeroContext;
  final fromHero = detailContext.widget as Hero;
  final fromRenderObject = detailContext.findRenderObject();
  final sourceSize = fromRenderObject is RenderBox && fromRenderObject.hasSize
      ? fromRenderObject.size
      : const Size(1, 1);
  final beginRadius = flightDirection == HeroFlightDirection.push ? 18.0 : 24.0;
  final endRadius = flightDirection == HeroFlightDirection.push ? 24.0 : 18.0;

  // A Hero lays its shuttle out using continuously changing route-overlay
  // constraints. Returning the compact source child directly leaves its
  // original 104x116 constraints intact, which makes it travel as a small
  // island before snapping to the detail geometry. FittedBox gives the
  // already-decoded child a stable intrinsic canvas and lets it cover every
  // intermediate rect without triggering a new image decode on each frame.
  return ExcludeSemantics(
    child: AnimatedBuilder(
      animation: animation,
      child: SizedBox.fromSize(size: sourceSize, child: fromHero.child),
      builder: (context, child) {
        final radius = ui.lerpDouble(beginRadius, endRadius, animation.value)!;
        return ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.contain,
                clipBehavior: Clip.hardEdge,
                child: child,
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// Keeps a newly loaded destination cover invisible until its route has
/// actually landed.
///
/// A memory can finish loading while the initial Hero is still flying. Without
/// this guard, replacing the loading endpoint with the data endpoint exposes a
/// second copy of the image underneath the overlay. Once the route completes,
/// the guard stays open for the lifetime of the page so interactive pop can
/// capture the real destination normally.
class MemoryHeroArrivalGuard extends StatefulWidget {
  final Widget child;

  const MemoryHeroArrivalGuard({super.key, required this.child});

  @override
  State<MemoryHeroArrivalGuard> createState() => _MemoryHeroArrivalGuardState();
}

class _MemoryHeroArrivalGuardState extends State<MemoryHeroArrivalGuard> {
  Animation<double>? _routeAnimation;
  bool _hasArrived = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextAnimation = ModalRoute.of(context)?.animation;
    if (identical(nextAnimation, _routeAnimation)) return;
    _routeAnimation?.removeStatusListener(_handleStatus);
    _routeAnimation = nextAnimation;
    _hasArrived = nextAnimation == null || nextAnimation.isCompleted;
    nextAnimation?.addStatusListener(_handleStatus);
  }

  void _handleStatus(AnimationStatus status) {
    if (_hasArrived || status != AnimationStatus.completed || !mounted) return;
    setState(() => _hasArrived = true);
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_handleStatus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Opacity(opacity: _hasArrived ? 1 : 0, child: widget.child);
  }
}
