import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Stable visual parameters shared by gallery layout and source restoration.
abstract final class GalleryJustifiedLayoutTokens {
  static const double spacing = 6;
  static const double targetRowHeight = 154;
  static const double maxCompletedRowHeight = 214;
  static double rowHeightFor(double width) =>
      (154 + (width - 430).clamp(0, 1400) * .085).clamp(154.0, 250.0);
}

@immutable
class GalleryJustifiedCell {
  final int index;
  final double width;

  const GalleryJustifiedCell({required this.index, required this.width});
}

@immutable
class GalleryJustifiedRow {
  final List<GalleryJustifiedCell> cells;
  final double height;

  const GalleryJustifiedRow({required this.cells, required this.height});
}

/// Packs photos into chronological, edge-aligned rows.
///
/// Unlike masonry, a landscape photo can become wider than its neighbours.
/// The greedy close decision compares the row before and after adding the
/// newest photo, preventing two landscapes from collapsing into a tiny row.
List<GalleryJustifiedRow> buildGalleryJustifiedRows({
  required List<double> aspectRatios,
  required double availableWidth,
  double spacing = GalleryJustifiedLayoutTokens.spacing,
  double? targetRowHeight,
}) {
  if (aspectRatios.isEmpty || availableWidth <= 0) {
    return const <GalleryJustifiedRow>[];
  }

  targetRowHeight ??= GalleryJustifiedLayoutTokens.rowHeightFor(availableWidth);
  final maxHeight = targetRowHeight + 60;
  final normalized = aspectRatios
      .map((ratio) => ratio.isFinite && ratio > 0 ? ratio : 1.0)
      .toList(growable: false);
  final rows = <GalleryJustifiedRow>[];
  final pending = <int>[];

  double justifiedHeight(List<int> indices) {
    final usableWidth = math.max(
      1.0,
      availableWidth - spacing * math.max(0, indices.length - 1),
    );
    final ratioSum = indices.fold<double>(
      0,
      (sum, index) => sum + normalized[index],
    );
    return usableWidth / math.max(ratioSum, 0.01);
  }

  GalleryJustifiedRow createRow(List<int> indices, {required bool isLast}) {
    final naturalHeight = justifiedHeight(indices);
    late final double height;

    if (!isLast) {
      height = math.min(naturalHeight, maxHeight);
    } else {
      // Never inflate an incomplete final row beyond the normal visual rhythm.
      height = math.min(naturalHeight, targetRowHeight!);
    }

    return GalleryJustifiedRow(
      height: height,
      cells: List<GalleryJustifiedCell>.unmodifiable(
        indices.map(
          (index) => GalleryJustifiedCell(
            index: index,
            width: normalized[index] * height,
          ),
        ),
      ),
    );
  }

  for (var index = 0; index < normalized.length; index++) {
    if (normalized[index] >= 4 || normalized[index] <= .25) {
      if (pending.isNotEmpty) {
        rows.add(createRow(List<int>.of(pending), isLast: true));
        pending.clear();
      }
      rows.add(createRow([index], isLast: true));
      continue;
    }
    pending.add(index);
    final currentHeight = justifiedHeight(pending);
    if (currentHeight > targetRowHeight) continue;

    if (pending.length > 1) {
      final withoutNewest = pending.sublist(0, pending.length - 1);
      final previousHeight = justifiedHeight(withoutNewest);
      final previousPenalty = (previousHeight - targetRowHeight).abs();
      final currentPenalty = (currentHeight - targetRowHeight).abs();
      if (previousPenalty < currentPenalty && previousHeight <= maxHeight) {
        final newest = pending.removeLast();
        rows.add(createRow(List<int>.of(pending), isLast: false));
        pending
          ..clear()
          ..add(newest);
        continue;
      }
    }

    rows.add(createRow(List<int>.of(pending), isLast: false));
    pending.clear();
  }

  if (pending.isNotEmpty) {
    rows.add(createRow(List<int>.of(pending), isLast: true));
  }
  return List<GalleryJustifiedRow>.unmodifiable(rows);
}
