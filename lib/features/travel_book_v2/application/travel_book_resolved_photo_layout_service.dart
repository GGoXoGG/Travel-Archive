import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_memory_layout_solver.dart';
import 'travel_book_resolved_photo_layout_validator.dart';

/// Where the canonical geometry consumed by a renderer came from.
enum TravelBookResolvedPhotoLayoutSource { persisted, deterministicFallback }

class TravelBookResolvedPhotoLayoutResolution {
  final PhotoLayoutBlock layout;
  final List<TravelBookResolvedPhotoPlacement> placements;
  final TravelBookResolvedPhotoLayoutSource source;
  final List<TravelBookResolvedPhotoLayoutIssue> rejectedPersistedIssues;

  const TravelBookResolvedPhotoLayoutResolution({
    required this.layout,
    required this.placements,
    required this.source,
    this.rejectedPersistedIssues = const <TravelBookResolvedPhotoLayoutIssue>[],
  });

  bool get recoveredInvalidPersistedLayout =>
      source == TravelBookResolvedPhotoLayoutSource.deterministicFallback &&
      rejectedPersistedIssues.isNotEmpty;
}

/// One deterministic geometry boundary shared by preview and PDF.
///
/// Adaptive V4 pages persist a resolved [PhotoLayoutBlock] and should normally
/// take the fast [TravelBookResolvedPhotoLayoutSource.persisted] path. Legacy,
/// manually-created, or partially migrated pages can still lack a valid block.
/// In that case both renderers regenerate the *same canonical geometry* using
/// the solver's target stage ratio rather than their own current widget/PDF
/// constraints. This prevents preview/export drift during recovery.
class TravelBookResolvedPhotoLayoutService {
  final TravelBookMemoryLayoutSolver _solver;
  final TravelBookResolvedPhotoLayoutValidator _validator;

  const TravelBookResolvedPhotoLayoutService({
    TravelBookMemoryLayoutSolver solver = const TravelBookMemoryLayoutSolver(),
    TravelBookResolvedPhotoLayoutValidator validator =
        const TravelBookResolvedPhotoLayoutValidator(),
  }) : _solver = solver,
       _validator = validator;

  TravelBookResolvedPhotoLayoutResolution resolve({
    required PhotoLayoutBlock? persistedLayout,
    required List<PhotoBlock> photos,
    TravelBookLayoutVariant? preferredVariant,
  }) {
    if (photos.isEmpty) {
      throw ArgumentError.value(
        photos,
        'photos',
        'Resolved photo layout requires at least one photo.',
      );
    }

    final persistedValidation = _validator.validate(
      layout: persistedLayout,
      photos: photos,
    );
    if (persistedValidation.isValid) {
      return TravelBookResolvedPhotoLayoutResolution(
        layout: persistedValidation.layout!,
        placements: persistedValidation.placements,
        source: TravelBookResolvedPhotoLayoutSource.persisted,
      );
    }

    // Canonical recovery order is semantic slot order, never incidental block
    // iteration order. Persisted specs from older/manual editors can serialize
    // PhotoBlocks in a different order while keeping stable slot numbers. If
    // recovery solved against that accidental order, preview/PDF could attach
    // a valid rectangle to the wrong photo or generate a plan id that the
    // slot-aware validator immediately rejects. Sorting here makes recovery
    // deterministic and identical to current-generation persistence semantics.
    final sortedPhotos = List<PhotoBlock>.from(photos)
      ..sort((a, b) => a.slot.compareTo(b.slot));
    final seenSlots = <int>{};
    final ratios = <double>[];
    for (final photo in sortedPhotos) {
      if (!seenSlots.add(photo.slot)) {
        throw StateError(
          'Cannot recover adaptive photo layout with duplicate slot ${photo.slot}.',
        );
      }
      if (!photo.aspectRatio.isFinite || photo.aspectRatio <= 0) {
        throw StateError(
          'Cannot recover adaptive photo layout with invalid aspect ratio '
          'for ${photo.photoId}.',
        );
      }
      ratios.add(photo.aspectRatio);
    }

    // Recovery is a safety path shared by preview and PDF, so it must obey
    // the same physical-legibility gate as automatic composition/editor
    // choices. Falling back to the raw candidate set can preserve aspect ratio
    // yet still create an unusable sliver for extreme mixed media.
    final compatible = _solver.compatiblePlans(
      aspectRatios: ratios,
      // Critical parity rule: never use renderer-local constraints here.
      stageAspectRatio: TravelBookMemoryLayoutSolver.defaultStageAspectRatio,
    );
    if (compatible.isEmpty) {
      throw StateError(
        'Cannot recover adaptive photo layout because no compatible no-crop '
        'geometry exists.',
      );
    }
    final preferred = preferredVariant == null
        ? const <TravelBookPhotoLayoutPlan>[]
        : compatible
              .where((candidate) => candidate.variant == preferredVariant)
              .toList(growable: false);
    final plan = _leastCost(preferred.isNotEmpty ? preferred : compatible);
    final recovered = PhotoLayoutBlock(
      solverVersion: TravelBookMemoryLayoutSolver.currentSolverVersion,
      planId: _solver.planIdFor(plan),
      stageAspectRatio: plan.stageAspectRatio,
      debugLabel: '${plan.debugLabel}:recovered',
      totalCost: plan.totalCost,
      rects: <PhotoLayoutRectSpec>[
        for (var index = 0; index < plan.rects.length; index++)
          PhotoLayoutRectSpec(
            slot: sortedPhotos[index].slot,
            left: plan.rects[index].left,
            top: plan.rects[index].top,
            width: plan.rects[index].width,
            height: plan.rects[index].height,
          ),
      ],
    );
    final recoveredValidation = _validator.validate(
      layout: recovered,
      photos: photos,
    );
    if (!recoveredValidation.isValid) {
      throw StateError(
        'Deterministic Travel Book photo-layout recovery produced invalid '
        'geometry: ${recoveredValidation.issues.map((issue) => issue.diagnosticKey).join(',')}',
      );
    }
    return TravelBookResolvedPhotoLayoutResolution(
      layout: recovered,
      placements: recoveredValidation.placements,
      source: TravelBookResolvedPhotoLayoutSource.deterministicFallback,
      rejectedPersistedIssues: persistedValidation.issues,
    );
  }

  TravelBookPhotoLayoutPlan _leastCost(List<TravelBookPhotoLayoutPlan> plans) {
    if (plans.isEmpty) {
      throw ArgumentError.value(
        plans,
        'plans',
        'At least one plan is required.',
      );
    }
    var best = plans.first;
    for (final candidate in plans.skip(1)) {
      if (candidate.totalCost < best.totalCost) best = candidate;
    }
    return best;
  }
}
