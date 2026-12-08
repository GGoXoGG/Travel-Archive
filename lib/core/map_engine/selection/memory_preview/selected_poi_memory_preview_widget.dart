import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../performance/performance_file_image.dart';
import 'selected_poi_memory_preview_controller.dart';
import 'selected_poi_memory_preview_models.dart';
import 'selected_poi_memory_preview_positioner.dart';

class SelectedPoiMemoryPreviewOverlay extends StatelessWidget {
  const SelectedPoiMemoryPreviewOverlay({
    super.key,
    required this.controller,
    required this.onTap,
    required this.semanticsLabel,
    required this.semanticsHint,
  });

  final SelectedPoiMemoryPreviewController controller;
  final VoidCallback onTap;
  final String Function(SelectedPoiMemoryPreviewData data) semanticsLabel;
  final String semanticsHint;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.state;
        final data = state.data;
        final placement = state.placement;
        if (data == null || placement == null) return const SizedBox.shrink();
        final reducedMotion = AppMotion.reduceMotionOf(context);
        final duration = reducedMotion
            ? (state.visible
                  ? AppMotion.schemeOf(
                      context,
                    ).resolve(kind: AppMotionKind.effects).duration
                  : Duration.zero)
            : switch (state.motion) {
                SelectedPoiMemoryPreviewMotion.initial =>
                  AppComponentMotionSpecs.mapPreviewInitial,
                SelectedPoiMemoryPreviewMotion.reappear =>
                  AppComponentMotionSpecs.mapPreviewReappear,
                SelectedPoiMemoryPreviewMotion.dismiss =>
                  AppComponentMotionSpecs.mapPreviewDismiss,
                SelectedPoiMemoryPreviewMotion.gestureHide =>
                  AppComponentMotionSpecs.mapPreviewGestureHide,
              };
        final top =
            placement.side == SelectedPoiMemoryPreviewPlacementSide.above
            ? placement.cardRect.top
            : placement.cardRect.top -
                  SelectedPoiMemoryPreviewPositioner.tailHeight;
        final totalHeight =
            placement.cardRect.height +
            SelectedPoiMemoryPreviewPositioner.tailHeight;
        return Positioned(
          left: placement.cardRect.left,
          top: top,
          width: placement.cardRect.width,
          height: totalHeight,
          child: IgnorePointer(
            ignoring: !state.interactive,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(
                '${data.poiStableId}:${data.coverPhotoId}:${state.motion.name}',
              ),
              duration: duration,
              curve: state.visible ? Curves.easeOutCubic : Curves.easeInCubic,
              tween: Tween<double>(
                begin: state.visible ? 0 : 1,
                end: state.visible ? 1 : 0,
              ),
              builder: (context, value, child) {
                final scaleBegin = switch (state.motion) {
                  SelectedPoiMemoryPreviewMotion.initial => 0.96,
                  SelectedPoiMemoryPreviewMotion.reappear => 0.98,
                  SelectedPoiMemoryPreviewMotion.dismiss => 0.985,
                  SelectedPoiMemoryPreviewMotion.gestureHide => 1,
                };
                final translateBegin = switch (state.motion) {
                  SelectedPoiMemoryPreviewMotion.initial => 6.0,
                  SelectedPoiMemoryPreviewMotion.reappear => 4.0,
                  SelectedPoiMemoryPreviewMotion.dismiss => 2.0,
                  SelectedPoiMemoryPreviewMotion.gestureHide => 0.0,
                };
                final scale = reducedMotion
                    ? 1.0
                    : scaleBegin + ((1 - scaleBegin) * value);
                final translate = reducedMotion
                    ? 0.0
                    : translateBegin * (1 - value);
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, translate),
                    child: Transform.scale(
                      alignment:
                          placement.side ==
                              SelectedPoiMemoryPreviewPlacementSide.above
                          ? Alignment.bottomCenter
                          : Alignment.topCenter,
                      scale: scale,
                      child: child,
                    ),
                  ),
                );
              },
              child: Semantics(
                button: true,
                label: semanticsLabel(data),
                hint: semanticsHint,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: _SelectedPoiMemoryPreviewCard(
                    data: data,
                    placement: placement,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SelectedPoiMemoryPreviewCard extends StatelessWidget {
  const _SelectedPoiMemoryPreviewCard({
    required this.data,
    required this.placement,
  });

  final SelectedPoiMemoryPreviewData data;
  final SelectedPoiMemoryPreviewPlacement placement;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final target = data.targetDecodeLongSide(dpr);
    final card = Container(
      width: data.cardSize.width,
      height: data.cardSize.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          width: 1,
          color: dark
              ? Colors.white.withValues(alpha: 0.24)
              : Colors.white.withValues(alpha: 0.72),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.22 : 0.14),
            offset: const Offset(0, 4),
            blurRadius: 14,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.12 : 0.08),
            offset: const Offset(0, 1),
            blurRadius: 4,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PerformanceFileImage(
              file: File(data.thumbnailPath),
              fit: BoxFit.cover,
              cacheWidth:
                  data.orientation ==
                      SelectedPoiMemoryPreviewOrientation.landscape
                  ? target
                  : null,
              cacheHeight:
                  data.orientation ==
                      SelectedPoiMemoryPreviewOrientation.landscape
                  ? null
                  : target,
              gaplessPlayback: true,
            ),
            if (data.photoCount > 1)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  height: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.68),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    selectedPoiMemoryPreviewBadgeText(data.photoCount),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    final tail = CustomPaint(
      size: const Size(
        SelectedPoiMemoryPreviewPositioner.tailWidth,
        SelectedPoiMemoryPreviewPositioner.tailHeight,
      ),
      painter: _PreviewTailPainter(
        color: dark
            ? const Color(0xFF5F6368)
            : Colors.white.withValues(alpha: 0.92),
        pointsDown:
            placement.side == SelectedPoiMemoryPreviewPlacementSide.above,
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: placement.side == SelectedPoiMemoryPreviewPlacementSide.above
              ? 0
              : SelectedPoiMemoryPreviewPositioner.tailHeight,
          child: card,
        ),
        Positioned(
          left:
              placement.tailCenterX -
              SelectedPoiMemoryPreviewPositioner.tailWidth / 2,
          top: placement.side == SelectedPoiMemoryPreviewPlacementSide.above
              ? data.cardSize.height - 0.5
              : 0,
          child: ExcludeSemantics(child: tail),
        ),
      ],
    );
  }
}

class _PreviewTailPainter extends CustomPainter {
  const _PreviewTailPainter({required this.color, required this.pointsDown});

  final Color color;
  final bool pointsDown;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (pointsDown) {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height);
    } else {
      path
        ..moveTo(size.width / 2, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PreviewTailPainter oldDelegate) =>
      color != oldDelegate.color || pointsDown != oldDelegate.pointsDown;
}
