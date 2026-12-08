import '../domain/travel_book_page_spec.dart';
import 'travel_book_memory_layout_solver.dart';

/// Machine-readable reasons why a persisted adaptive photo layout cannot be
/// trusted by preview/PDF renderers.
enum TravelBookResolvedPhotoLayoutIssueCode {
  missingLayout,
  unsupportedSolverVersion,
  invalidStageAspectRatio,
  invalidTotalCost,
  unknownPlanId,
  nonCanonicalPlanId,
  planIdGeometryMismatch,
  photoCountMismatch,
  duplicatePhotoSlot,
  invalidPhotoAspectRatio,
  invalidRect,
  duplicateRectSlot,
  orphanRectSlot,
  missingRectForPhoto,
  aspectRatioMismatch,
  overlappingRects,
}

class TravelBookResolvedPhotoLayoutIssue {
  final TravelBookResolvedPhotoLayoutIssueCode code;
  final int? slot;
  final int? otherSlot;
  final String? photoId;

  const TravelBookResolvedPhotoLayoutIssue({
    required this.code,
    this.slot,
    this.otherSlot,
    this.photoId,
  });

  String get diagnosticKey {
    final buffer = StringBuffer(code.name);
    if (slot != null) buffer.write(':$slot');
    if (otherSlot != null) buffer.write(':$otherSlot');
    if (photoId != null && photoId!.isNotEmpty) buffer.write(':$photoId');
    return buffer.toString();
  }
}

class TravelBookResolvedPhotoPlacement {
  final PhotoBlock photo;
  final PhotoLayoutRectSpec rect;

  const TravelBookResolvedPhotoPlacement({
    required this.photo,
    required this.rect,
  });
}

class TravelBookResolvedPhotoLayoutValidationResult {
  final PhotoLayoutBlock? layout;
  final List<TravelBookResolvedPhotoPlacement> placements;
  final List<TravelBookResolvedPhotoLayoutIssue> issues;

  const TravelBookResolvedPhotoLayoutValidationResult({
    required this.layout,
    required this.placements,
    required this.issues,
  });

  bool get isValid => layout != null && issues.isEmpty;
}

/// Validates the exact normalized geometry persisted into a page spec.
///
/// This is deliberately shared by composition diagnostics, preview and PDF.
/// A layout is either canonical everywhere or rejected everywhere; renderer
/// adapters no longer get to apply weaker private interpretations of the same
/// persisted geometry.
class TravelBookResolvedPhotoLayoutValidator {
  static const double defaultAspectRatioTolerance = 0.0025;
  static const double _overlapEpsilon = 1e-8;

  const TravelBookResolvedPhotoLayoutValidator();

  TravelBookResolvedPhotoLayoutValidationResult validate({
    required PhotoLayoutBlock? layout,
    required List<PhotoBlock> photos,
    double aspectRatioTolerance = defaultAspectRatioTolerance,
  }) {
    if (layout == null) {
      return const TravelBookResolvedPhotoLayoutValidationResult(
        layout: null,
        placements: <TravelBookResolvedPhotoPlacement>[],
        issues: <TravelBookResolvedPhotoLayoutIssue>[
          TravelBookResolvedPhotoLayoutIssue(
            code: TravelBookResolvedPhotoLayoutIssueCode.missingLayout,
          ),
        ],
      );
    }

    final issues = <TravelBookResolvedPhotoLayoutIssue>[];
    // Persisted adaptive geometry is solver-versioned physical state. It is
    // unsafe to reinterpret an older solver's rectangles under newer scoring,
    // spacing or plan-id semantics even when the raw numbers still happen to
    // fit. Any non-current generation is therefore rejected and regenerated
    // through the shared deterministic recovery path used by preview and PDF.
    if (layout.solverVersion !=
        TravelBookMemoryLayoutSolver.currentSolverVersion) {
      issues.add(
        const TravelBookResolvedPhotoLayoutIssue(
          code: TravelBookResolvedPhotoLayoutIssueCode.unsupportedSolverVersion,
        ),
      );
    }
    if (!layout.stageAspectRatio.isFinite || layout.stageAspectRatio <= 0) {
      issues.add(
        const TravelBookResolvedPhotoLayoutIssue(
          code: TravelBookResolvedPhotoLayoutIssueCode.invalidStageAspectRatio,
        ),
      );
    }
    if (layout.totalCost != null && !layout.totalCost!.isFinite) {
      issues.add(
        const TravelBookResolvedPhotoLayoutIssue(
          code: TravelBookResolvedPhotoLayoutIssueCode.invalidTotalCost,
        ),
      );
    }
    if (layout.solverVersion ==
        TravelBookMemoryLayoutSolver.currentSolverVersion) {
      const solver = TravelBookMemoryLayoutSolver();
      final planId = layout.planId?.trim();
      // Current-generation geometry without an exact fingerprint is not
      // canonical. Accepting it would let hand-authored/stale rectangles bypass
      // the solver contract and produce preview/PDF drift or letterboxing.
      if (planId == null ||
          planId.isEmpty ||
          !solver.isCurrentExactPlanId(planId)) {
        issues.add(
          const TravelBookResolvedPhotoLayoutIssue(
            code: TravelBookResolvedPhotoLayoutIssueCode.nonCanonicalPlanId,
          ),
        );
      } else {
        final sortedPhotos = List<PhotoBlock>.from(photos)
          ..sort((a, b) => a.slot.compareTo(b.slot));
        final ratios = <double>[
          for (final photo in sortedPhotos) photo.aspectRatio,
        ];
        TravelBookPhotoLayoutPlan? identifiedPlan;
        if (ratios.isNotEmpty &&
            ratios.length <= 6 &&
            ratios.every((ratio) => ratio.isFinite && ratio > 0)) {
          for (final candidate in solver.candidatePlans(aspectRatios: ratios)) {
            if (solver.matchesPlanId(candidate, planId)) {
              identifiedPlan = candidate;
              break;
            }
          }
        }
        if (identifiedPlan == null) {
          issues.add(
            const TravelBookResolvedPhotoLayoutIssue(
              code: TravelBookResolvedPhotoLayoutIssueCode.unknownPlanId,
            ),
          );
        } else if (!_matchesIdentifiedPlan(
          layout: layout,
          plan: identifiedPlan,
          sortedPhotos: sortedPhotos,
        )) {
          issues.add(
            const TravelBookResolvedPhotoLayoutIssue(
              code:
                  TravelBookResolvedPhotoLayoutIssueCode.planIdGeometryMismatch,
            ),
          );
        }
      }
    }
    if (layout.rects.length != photos.length) {
      issues.add(
        const TravelBookResolvedPhotoLayoutIssue(
          code: TravelBookResolvedPhotoLayoutIssueCode.photoCountMismatch,
        ),
      );
    }

    final photoBySlot = <int, PhotoBlock>{};
    for (final photo in photos) {
      if (photoBySlot.containsKey(photo.slot)) {
        issues.add(
          TravelBookResolvedPhotoLayoutIssue(
            code: TravelBookResolvedPhotoLayoutIssueCode.duplicatePhotoSlot,
            slot: photo.slot,
            photoId: photo.photoId,
          ),
        );
      } else {
        photoBySlot[photo.slot] = photo;
      }
      if (!photo.aspectRatio.isFinite || photo.aspectRatio <= 0) {
        issues.add(
          TravelBookResolvedPhotoLayoutIssue(
            code:
                TravelBookResolvedPhotoLayoutIssueCode.invalidPhotoAspectRatio,
            slot: photo.slot,
            photoId: photo.photoId,
          ),
        );
      }
    }

    final rectBySlot = <int, PhotoLayoutRectSpec>{};
    for (final rect in layout.rects) {
      if (!rect.isValid) {
        issues.add(
          TravelBookResolvedPhotoLayoutIssue(
            code: TravelBookResolvedPhotoLayoutIssueCode.invalidRect,
            slot: rect.slot,
          ),
        );
        continue;
      }
      if (rectBySlot.containsKey(rect.slot)) {
        issues.add(
          TravelBookResolvedPhotoLayoutIssue(
            code: TravelBookResolvedPhotoLayoutIssueCode.duplicateRectSlot,
            slot: rect.slot,
          ),
        );
        continue;
      }
      rectBySlot[rect.slot] = rect;
      final photo = photoBySlot[rect.slot];
      if (photo == null) {
        issues.add(
          TravelBookResolvedPhotoLayoutIssue(
            code: TravelBookResolvedPhotoLayoutIssueCode.orphanRectSlot,
            slot: rect.slot,
          ),
        );
        continue;
      }
      if (layout.stageAspectRatio.isFinite &&
          layout.stageAspectRatio > 0 &&
          photo.aspectRatio.isFinite &&
          photo.aspectRatio > 0) {
        final physicalRatio =
            (rect.width * layout.stageAspectRatio) / rect.height;
        final relativeError =
            (physicalRatio - photo.aspectRatio).abs() / photo.aspectRatio;
        if (!relativeError.isFinite || relativeError > aspectRatioTolerance) {
          issues.add(
            TravelBookResolvedPhotoLayoutIssue(
              code: TravelBookResolvedPhotoLayoutIssueCode.aspectRatioMismatch,
              slot: rect.slot,
              photoId: photo.photoId,
            ),
          );
        }
      }
    }

    for (final photo in photos) {
      if (!rectBySlot.containsKey(photo.slot)) {
        issues.add(
          TravelBookResolvedPhotoLayoutIssue(
            code: TravelBookResolvedPhotoLayoutIssueCode.missingRectForPhoto,
            slot: photo.slot,
            photoId: photo.photoId,
          ),
        );
      }
    }

    final validRects = rectBySlot.values.toList(growable: false);
    for (var first = 0; first < validRects.length; first++) {
      for (var second = first + 1; second < validRects.length; second++) {
        if (_overlap(validRects[first], validRects[second])) {
          issues.add(
            TravelBookResolvedPhotoLayoutIssue(
              code: TravelBookResolvedPhotoLayoutIssueCode.overlappingRects,
              slot: validRects[first].slot,
              otherSlot: validRects[second].slot,
            ),
          );
        }
      }
    }

    final placements = <TravelBookResolvedPhotoPlacement>[];
    if (issues.isEmpty) {
      final slots = photoBySlot.keys.toList(growable: false)..sort();
      for (final slot in slots) {
        placements.add(
          TravelBookResolvedPhotoPlacement(
            photo: photoBySlot[slot]!,
            rect: rectBySlot[slot]!,
          ),
        );
      }
    }

    return TravelBookResolvedPhotoLayoutValidationResult(
      layout: layout,
      placements: List<TravelBookResolvedPhotoPlacement>.unmodifiable(
        placements,
      ),
      issues: List<TravelBookResolvedPhotoLayoutIssue>.unmodifiable(issues),
    );
  }

  bool _matchesIdentifiedPlan({
    required PhotoLayoutBlock layout,
    required TravelBookPhotoLayoutPlan plan,
    required List<PhotoBlock> sortedPhotos,
  }) {
    if (layout.rects.length != plan.rects.length ||
        sortedPhotos.length != plan.rects.length) {
      return false;
    }
    if ((layout.stageAspectRatio - plan.stageAspectRatio).abs() > 1e-7) {
      return false;
    }
    final rectBySlot = <int, PhotoLayoutRectSpec>{
      for (final rect in layout.rects) rect.slot: rect,
    };
    for (var index = 0; index < sortedPhotos.length; index++) {
      final actual = rectBySlot[sortedPhotos[index].slot];
      final expected = plan.rects[index];
      if (actual == null ||
          (actual.left - expected.left).abs() > 1e-7 ||
          (actual.top - expected.top).abs() > 1e-7 ||
          (actual.width - expected.width).abs() > 1e-7 ||
          (actual.height - expected.height).abs() > 1e-7) {
        return false;
      }
    }
    return true;
  }

  bool _overlap(PhotoLayoutRectSpec first, PhotoLayoutRectSpec second) {
    final overlapWidth =
        (first.right < second.right ? first.right : second.right) -
        (first.left > second.left ? first.left : second.left);
    final overlapHeight =
        (first.bottom < second.bottom ? first.bottom : second.bottom) -
        (first.top > second.top ? first.top : second.top);
    return overlapWidth > _overlapEpsilon && overlapHeight > _overlapEpsilon;
  }
}
