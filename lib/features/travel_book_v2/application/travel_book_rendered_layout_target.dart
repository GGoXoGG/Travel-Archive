import '../../../core/database/app_database.dart';
import '../domain/travel_book_editor_state.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_memory_layout_solver.dart';
import 'travel_book_memory_selection.dart';

/// A lossless, in-memory materialization of the pages the user actually sees.
/// Reading choices never persists this state; applying a choice saves it once.
class TravelBookRenderedLayoutTarget {
  final TravelBookEditorState state;
  final String memoryId;
  final TravelBookPhotoPageGroup group;

  const TravelBookRenderedLayoutTarget(this.state, this.memoryId, this.group);

  static TravelBookRenderedLayoutTarget resolve({
    required TravelBookEditorState state,
    required List<TravelBookPage> pages,
    required String pageId,
    required String expectedSpecJson,
  }) {
    final page = pages.where((p) => p.id == pageId).firstOrNull;
    if (page == null || page.specJson != expectedSpecJson) {
      throw StateError('The rendered page changed. Reload layout choices.');
    }
    final step = state.steps
        .where((s) => s.memoryId == page.memoryId)
        .firstOrNull;
    if (step == null || !step.included) {
      throw StateError('The memory is no longer included.');
    }
    final groups = <TravelBookPhotoPageGroup>[];
    final seen = <String>{};
    var sharedNarrative = false;
    var separateNarrative = false;
    TravelBookPhotoPageGroup? target;
    final orderedPages =
        pages.where((p) => p.memoryId == step.memoryId).toList()
          ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    for (final rendered in orderedPages) {
      final spec = TravelBookPageSpec.fromJsonString(rendered.specJson);
      if (spec.pageKind != TravelBookPageKind.memory || rendered.isManual) {
        continue;
      }
      final photos = <PhotoBlock>[
        for (final block in spec.blocks)
          if (block is PhotoBlock)
            block
          else if (block is PhotoGridBlock)
            ...block.photos,
      ]..sort((a, b) => a.slot.compareTo(b.slot));
      final ids = photos.map((p) => p.photoId).toList(growable: false);
      final narrative = spec.blocks.whereType<TextBlock>().any(
        (b) => b.field == 'note' && b.displayValue.trim().isNotEmpty,
      );
      if (narrative) {
        if (ids.isEmpty) {
          separateNarrative = true;
        } else {
          sharedNarrative = true;
        }
      }
      if (ids.isEmpty) continue;
      if (ids.any((id) => !seen.add(id))) {
        throw StateError('Rendered photo groups contain duplicate photos.');
      }
      final existing = step.pageGroups
          .where(
            (g) =>
                g.photoIds.length == ids.length &&
                g.photoIds.toSet().containsAll(ids),
          )
          .firstOrNull;
      // Keep authored overrides with their photo identities even if automatic
      // pagination has moved that group to another position.
      final layout = spec.blocks.whereType<PhotoLayoutBlock>().firstOrNull;
      final singleVariant =
          spec.templateId == TravelBookTemplateId.memoryStoryOpener
          ? (spec.layoutVariant ==
                    TravelBookLayoutVariant.singlePhotoStoryReversed
                ? TravelBookLayoutVariant.singlePhotoStoryReversed
                : TravelBookLayoutVariant.singlePhotoStory)
          : TravelBookLayoutVariant.singlePhotoCard;
      final group = existing?.hasLayoutOverride == true
          ? existing!
          : TravelBookPhotoPageGroup(
              id: existing?.id ?? 'rendered:${rendered.id}',
              photoIds: ids,
              layoutVariantOverride: ids.length == 1
                  ? singleVariant
                  : spec.layoutVariant,
              layoutPlanIdOverride:
                  ids.length > 1 &&
                      const TravelBookMemoryLayoutSolver().isCurrentExactPlanId(
                        layout?.planId,
                      )
                  ? layout!.planId
                  : null,
              heroPhotoIdOverride: existing?.heroPhotoIdOverride,
            );
      groups.add(group);
      if (rendered.id == pageId) target = group;
    }
    final selected = resolveTravelBookSelectedPhotoIds(step).toSet();
    if (target == null ||
        seen.length != selected.length ||
        !seen.containsAll(selected)) {
      throw StateError('Rendered pages no longer cover the selected photos.');
    }
    final nextStep = step.copyWith(
      pageGroups: groups,
      photoGroupingIsManual: true,
      narrativePlacement: sharedNarrative
          ? TravelBookNarrativePlacement.shareWithFirstPhotoPage
          : separateNarrative
          ? TravelBookNarrativePlacement.separateTextPage
          : step.narrativePlacement,
    );
    return TravelBookRenderedLayoutTarget(
      state.copyWith(
        steps: [
          for (final s in state.steps)
            s.memoryId == step.memoryId ? nextStep : s,
        ],
      ),
      step.memoryId,
      target,
    );
  }
}
