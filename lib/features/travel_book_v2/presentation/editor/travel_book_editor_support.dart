import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../../core/database/app_database.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/travel_book_memory_layout_solver.dart';
import '../../application/travel_book_memory_selection.dart';
import '../../application/travel_book_source_service.dart';
import '../../application/travel_book_color_utils.dart';
import '../../domain/travel_book_editor_state.dart';
import '../../domain/travel_book_page_spec.dart';
import '../../domain/travel_book_theme.dart';
import '../../domain/travel_book_types.dart';
import '../travel_book_v2_l10n.dart';

/// Read-only bridge between one rendered page and canonical editor intent.
/// It never owns state; it only tells presentation which existing command
/// surface is valid for the current selection.
class TravelBookEditorPageContext {
  final TravelBookPage page;
  final TravelBookPageSpec spec;
  final TravelBookEditorStepState? step;
  final TravelBookPhotoPageGroup? photoGroup;
  final List<String> renderedPhotoIds;
  final List<List<String>> renderedPagePhotoIds;
  final TravelBookNarrativePlacement? renderedNarrativePlacement;
  final bool photosOnlyMode;

  const TravelBookEditorPageContext({
    required this.page,
    required this.spec,
    this.step,
    this.photoGroup,
    this.renderedPhotoIds = const <String>[],
    this.renderedPagePhotoIds = const <List<String>>[],
    this.renderedNarrativePlacement,
    this.photosOnlyMode = false,
  });

  TravelBookPageKind get kind => spec.pageKind;
  bool get isCover => kind == TravelBookPageKind.cover;
  bool get isEnding =>
      kind == TravelBookPageKind.back ||
      kind == TravelBookPageKind.closingSummary;
  bool get isMemory => kind == TravelBookPageKind.memory && step != null;
  bool get _isSinglePhotoOnlyMemory =>
      photosOnlyMode &&
      step != null &&
      resolveTravelBookSelectedPhotoIds(step!).length == 1;
  bool get canChooseLayout =>
      isMemory &&
      !page.isManual &&
      (renderedPhotoIds.isNotEmpty ||
          spec.blocks.any(
            (b) =>
                b is PhotoBlock || (b is PhotoGridBlock && b.photos.isNotEmpty),
          )) &&
      !_isSinglePhotoOnlyMemory;
  bool get canChoosePageDistribution => isMemory && !_isSinglePhotoOnlyMemory;
  bool get canArrangePhotos => isMemory;
  bool get singlePhotoSharesNarrative =>
      photoGroup?.photoIds.length == 1 &&
      (spec.templateId == TravelBookTemplateId.memoryStoryOpener ||
          (spec.templateId == TravelBookTemplateId.memoryHeroCaption &&
              spec.blocks.whereType<TextBlock>().any(
                (block) =>
                    block.field == 'note' &&
                    block.displayValue.trim().isNotEmpty,
              )));
  bool get canEditContent =>
      isCover ||
      isEnding ||
      isMemory ||
      (page.isManual && spec.blocks.any((block) => block is TextBlock));
  bool get canDelete => page.isManual && !kind.isStructural;
}

/// Durable-enough presentation anchor for keeping the reader on the same
/// logical page while generation replaces physical page rows.
///
/// Generated page ids are intentionally not a product identity: pagination
/// can split or merge a memory and create a new row. The editor therefore
/// resolves selection by authored meaning first, then falls back to the
/// nearest surviving page instead of surprising the user with page one.
class TravelBookPageSelectionAnchor {
  final String pageId;
  final int pageIndex;
  final String? memoryId;
  final bool isManual;
  final TravelBookPageKind kind;
  final TravelBookTemplateId templateId;
  final int memoryPageIndex;
  final Set<String> photoIds;
  final String? focusedPhotoId;

  const TravelBookPageSelectionAnchor({
    required this.pageId,
    required this.pageIndex,
    required this.memoryId,
    required this.isManual,
    required this.kind,
    required this.templateId,
    required this.memoryPageIndex,
    required this.photoIds,
    this.focusedPhotoId,
  });
}

TravelBookPageSelectionAnchor? captureTravelBookPageSelection(
  List<TravelBookPage> pages,
  String? selectedPageId, {
  String? focusedPhotoId,
}) {
  if (pages.isEmpty || selectedPageId == null) return null;
  final pageIndex = pages.indexWhere((page) => page.id == selectedPageId);
  if (pageIndex < 0) return null;
  final page = pages[pageIndex];
  final spec = TravelBookPageSpec.fromJsonString(page.specJson);
  final memoryId = page.memoryId?.trim();
  var memoryPageIndex = 0;
  if (memoryId != null && memoryId.isNotEmpty) {
    memoryPageIndex = pages
        .take(pageIndex)
        .where((candidate) => candidate.memoryId?.trim() == memoryId)
        .length;
  }
  final photoIds = _travelBookSpecPhotoIds(spec);
  return TravelBookPageSelectionAnchor(
    pageId: page.id,
    pageIndex: pageIndex,
    memoryId: memoryId == null || memoryId.isEmpty ? null : memoryId,
    isManual: page.isManual,
    kind: spec.pageKind,
    templateId: spec.templateId,
    memoryPageIndex: memoryPageIndex,
    photoIds: photoIds,
    focusedPhotoId: photoIds.contains(focusedPhotoId) ? focusedPhotoId : null,
  );
}

String? resolveTravelBookPageSelection(
  List<TravelBookPage> pages,
  TravelBookPageSelectionAnchor? anchor, {
  String? preferredPageId,
}) {
  if (pages.isEmpty) return null;
  if (preferredPageId != null &&
      pages.any((page) => page.id == preferredPageId)) {
    return preferredPageId;
  }
  if (anchor == null) return pages.first.id;

  if (anchor.memoryId case final memoryId?) {
    final candidates = <({TravelBookPage page, int index, int ordinal})>[];
    var ordinal = 0;
    for (var index = 0; index < pages.length; index++) {
      final page = pages[index];
      if (page.memoryId?.trim() != memoryId) continue;
      candidates.add((page: page, index: index, ordinal: ordinal++));
    }
    if (candidates.isNotEmpty) {
      if (anchor.focusedPhotoId case final focusedPhotoId?) {
        for (final candidate in candidates) {
          final candidatePhotos = _travelBookSpecPhotoIds(
            TravelBookPageSpec.fromJsonString(candidate.page.specJson),
          );
          if (candidatePhotos.contains(focusedPhotoId)) {
            return candidate.page.id;
          }
        }
      }
      if (candidates.any((candidate) => candidate.page.id == anchor.pageId)) {
        return anchor.pageId;
      }
      var best = candidates.first;
      var bestScore = -0x7fffffff;
      for (final candidate in candidates) {
        final spec = TravelBookPageSpec.fromJsonString(candidate.page.specJson);
        final candidatePhotos = _travelBookSpecPhotoIds(spec);
        final overlap = candidatePhotos.intersection(anchor.photoIds).length;
        final score =
            overlap * 1000 +
            (spec.templateId == anchor.templateId ? 100 : 0) -
            (candidate.ordinal - anchor.memoryPageIndex).abs() * 10 -
            (candidate.index - anchor.pageIndex).abs();
        if (score > bestScore) {
          best = candidate;
          bestScore = score;
        }
      }
      return best.page.id;
    }
  }

  if (pages.any((page) => page.id == anchor.pageId)) return anchor.pageId;

  final sameTemplate = pages.indexWhere((page) {
    final spec = TravelBookPageSpec.fromJsonString(page.specJson);
    return page.isManual == anchor.isManual &&
        spec.templateId == anchor.templateId;
  });
  if (sameTemplate >= 0) return pages[sameTemplate].id;

  final sameKind = pages.indexWhere((page) {
    final spec = TravelBookPageSpec.fromJsonString(page.specJson);
    return page.isManual == anchor.isManual && spec.pageKind == anchor.kind;
  });
  if (sameKind >= 0) return pages[sameKind].id;

  return pages[anchor.pageIndex.clamp(0, pages.length - 1)].id;
}

Set<String> _travelBookSpecPhotoIds(TravelBookPageSpec spec) => <String>{
  for (final block in spec.blocks)
    if (block is PhotoBlock) block.photoId,
  for (final block in spec.blocks)
    if (block is PhotoGridBlock)
      for (final photo in block.photos) photo.photoId,
};

bool travelBookPageContainsPhoto(TravelBookPage page, String photoId) =>
    _travelBookSpecPhotoIds(
      TravelBookPageSpec.fromJsonString(page.specJson),
    ).contains(photoId);

/// A quiet elevation treatment for small page previews. The shadow separates
/// the physical page from app chrome without drawing a frame on the page.
class TravelBookPageThumbnailWell extends StatelessWidget {
  final Widget child;

  const TravelBookPageThumbnailWell({super.key, required this.child});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColorTokens.of(context).surfaceRaised,
      borderRadius: BorderRadius.circular(5),
      boxShadow: [
        BoxShadow(
          color: AppColorTokens.of(context).scrim.withValues(alpha: .14),
          blurRadius: 7,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: ClipRRect(borderRadius: BorderRadius.circular(5), child: child),
  );
}

/// Selection-specific commands that are safe for the current authored photo
/// plan. Presentation consumes this read model instead of advertising commands
/// that would be no-ops or would create an invalid/empty memory.
class TravelBookPhotoActionAvailability {
  final bool earlier;
  final bool later;
  final bool previousPage;
  final bool nextPage;
  final bool newPage;
  final bool hero;
  final bool exclude;

  const TravelBookPhotoActionAvailability({
    required this.earlier,
    required this.later,
    required this.previousPage,
    required this.nextPage,
    required this.newPage,
    required this.hero,
    required this.exclude,
  });

  static const none = TravelBookPhotoActionAvailability(
    earlier: false,
    later: false,
    previousPage: false,
    nextPage: false,
    newPage: false,
    hero: false,
    exclude: false,
  );
}

enum TravelBookPhotoMove { earlier, later, previousPage, nextPage, newPage }

class TravelBookPhotoMovePlan {
  final List<List<String>> pagePhotoIds;
  final TravelBookNarrativePlacement narrativePlacement;

  const TravelBookPhotoMovePlan({
    required this.pagePhotoIds,
    required this.narrativePlacement,
  });
}

/// Resolves one direct-manipulation command without exposing the distinction
/// between a narrative-only surface and an authored photo group to widgets.
TravelBookPhotoMovePlan? planTravelBookPhotoMove(
  TravelBookEditorStepState step,
  String photoId,
  TravelBookPhotoMove move, {
  List<String>? renderedPhotoIds,
  List<List<String>>? renderedPagePhotoIds,
  TravelBookNarrativePlacement? renderedNarrativePlacement,
  bool singlePhotoSharesNarrative = false,
}) {
  // Regeneration can briefly leave the page row and the selected photo out of
  // sync. Never let a command shown for one canvas mutate another page group.
  if (renderedPhotoIds != null && !renderedPhotoIds.contains(photoId)) {
    return null;
  }
  final authoredGroups = <List<String>>[
    for (final group in step.pageGroups) List<String>.from(group.photoIds),
  ];
  final renderedGroups = renderedPagePhotoIds == null
      ? null
      : <List<String>>[
          for (final group in renderedPagePhotoIds) List<String>.from(group),
        ];
  final authoredIds = resolveTravelBookSelectedPhotoIds(step).toSet();
  final renderedIds = <String>{
    if (renderedGroups != null)
      for (final group in renderedGroups) ...group,
  };
  final renderedPlanIsLossless =
      renderedGroups != null &&
      renderedGroups.isNotEmpty &&
      renderedGroups.every((group) => group.isNotEmpty) &&
      renderedGroups.fold<int>(0, (sum, group) => sum + group.length) ==
          renderedIds.length &&
      renderedIds.length == authoredIds.length &&
      renderedIds.containsAll(authoredIds);
  // Automatic editor groups are only a seed. The generated book may render a
  // different page order/topology (for example 2+4 while the seed is 4+2).
  // A direct manipulation must materialize the complete visible plan, not mix
  // one visible page with stale siblings from the seed.
  final groups = renderedPlanIsLossless ? renderedGroups : authoredGroups;
  var groupIndex = groups.indexWhere((group) => group.contains(photoId));
  if (groupIndex < 0) return null;
  var photoIndex = groups[groupIndex].indexOf(photoId);
  var narrativePlacement =
      renderedNarrativePlacement ?? step.narrativePlacement;

  if ((move == TravelBookPhotoMove.earlier ||
          move == TravelBookPhotoMove.later) &&
      renderedPhotoIds != null &&
      renderedPhotoIds.length == groups[groupIndex].length &&
      renderedPhotoIds.toSet().containsAll(groups[groupIndex])) {
    // The rail is the user's visual truth. Solver slot order may differ from
    // authored source order, so horizontal commands must start from what is
    // actually painted, not from a stale underlying list.
    groups[groupIndex] = List<String>.from(renderedPhotoIds);
    photoIndex = groups[groupIndex].indexOf(photoId);
  }

  switch (move) {
    case TravelBookPhotoMove.earlier:
      if (photoIndex <= 0) return null;
      final item = groups[groupIndex].removeAt(photoIndex);
      groups[groupIndex].insert(photoIndex - 1, item);
    case TravelBookPhotoMove.later:
      if (photoIndex < 0 || photoIndex >= groups[groupIndex].length - 1) {
        return null;
      }
      final item = groups[groupIndex].removeAt(photoIndex);
      groups[groupIndex].insert(photoIndex + 1, item);
    case TravelBookPhotoMove.previousPage:
      if (groupIndex == 0) {
        if (narrativePlacement !=
            TravelBookNarrativePlacement.separateTextPage) {
          return null;
        }
        if (groups[groupIndex].length > 1) {
          groups[groupIndex].removeAt(photoIndex);
          groups.insert(0, <String>[photoId]);
        }
        narrativePlacement =
            TravelBookNarrativePlacement.shareWithFirstPhotoPage;
      } else {
        if (groups[groupIndex - 1].length >=
            TravelBookPhotoPageGroup.maxPhotosPerPage) {
          return null;
        }
        groups[groupIndex].removeAt(photoIndex);
        groups[groupIndex - 1].add(photoId);
      }
    case TravelBookPhotoMove.nextPage:
      if (groups.length == 1 &&
          groupIndex == 0 &&
          groups.first.length == 1 &&
          (narrativePlacement ==
                  TravelBookNarrativePlacement.shareWithFirstPhotoPage ||
              (narrativePlacement == TravelBookNarrativePlacement.automatic &&
                  singlePhotoSharesNarrative))) {
        // Moving the only photo forward means the story keeps its own first
        // page and the photo becomes the following page. No empty group is
        // manufactured; narrative placement owns that structural distinction.
        narrativePlacement = TravelBookNarrativePlacement.separateTextPage;
        break;
      }
      if (groupIndex >= groups.length - 1 ||
          groups[groupIndex + 1].length >=
              TravelBookPhotoPageGroup.maxPhotosPerPage) {
        return null;
      }
      groups[groupIndex].removeAt(photoIndex);
      groups[groupIndex + 1].insert(0, photoId);
      if (groupIndex == 0 &&
          groups[groupIndex].isEmpty &&
          narrativePlacement ==
              TravelBookNarrativePlacement.shareWithFirstPhotoPage) {
        narrativePlacement = TravelBookNarrativePlacement.separateTextPage;
      }
    case TravelBookPhotoMove.newPage:
      if (groups[groupIndex].length <= 1) return null;
      groups[groupIndex].removeAt(photoIndex);
      groups.insert(groupIndex + 1, <String>[photoId]);
  }

  groups.removeWhere((group) => group.isEmpty);
  return TravelBookPhotoMovePlan(
    pagePhotoIds: <List<String>>[
      for (final group in groups) List<String>.unmodifiable(group),
    ],
    narrativePlacement: narrativePlacement,
  );
}

TravelBookPhotoActionAvailability travelBookPhotoActionAvailability(
  TravelBookEditorStepState? step,
  String? photoId, {
  bool heroAvailable = false,
  List<String>? renderedPhotoIds,
  List<List<String>>? renderedPagePhotoIds,
  TravelBookNarrativePlacement? renderedNarrativePlacement,
  bool singlePhotoSharesNarrative = false,
}) {
  if (step == null || photoId == null) {
    return TravelBookPhotoActionAvailability.none;
  }
  if (renderedPhotoIds != null && !renderedPhotoIds.contains(photoId)) {
    return TravelBookPhotoActionAvailability.none;
  }
  final groupIndex = step.pageGroups.indexWhere(
    (group) => group.photoIds.contains(photoId),
  );
  if (groupIndex < 0) return TravelBookPhotoActionAvailability.none;
  final includedCount = step.pageGroups.fold<int>(
    0,
    (sum, item) => sum + item.photoIds.length,
  );
  return TravelBookPhotoActionAvailability(
    earlier:
        planTravelBookPhotoMove(
          step,
          photoId,
          TravelBookPhotoMove.earlier,
          renderedPhotoIds: renderedPhotoIds,
          renderedPagePhotoIds: renderedPagePhotoIds,
          renderedNarrativePlacement: renderedNarrativePlacement,
        ) !=
        null,
    later:
        planTravelBookPhotoMove(
          step,
          photoId,
          TravelBookPhotoMove.later,
          renderedPhotoIds: renderedPhotoIds,
          renderedPagePhotoIds: renderedPagePhotoIds,
          renderedNarrativePlacement: renderedNarrativePlacement,
        ) !=
        null,
    previousPage:
        planTravelBookPhotoMove(
          step,
          photoId,
          TravelBookPhotoMove.previousPage,
          renderedPagePhotoIds: renderedPagePhotoIds,
          renderedNarrativePlacement: renderedNarrativePlacement,
        ) !=
        null,
    nextPage:
        planTravelBookPhotoMove(
          step,
          photoId,
          TravelBookPhotoMove.nextPage,
          renderedPagePhotoIds: renderedPagePhotoIds,
          renderedNarrativePlacement: renderedNarrativePlacement,
          singlePhotoSharesNarrative: singlePhotoSharesNarrative,
        ) !=
        null,
    newPage:
        planTravelBookPhotoMove(
          step,
          photoId,
          TravelBookPhotoMove.newPage,
          renderedPagePhotoIds: renderedPagePhotoIds,
          renderedNarrativePlacement: renderedNarrativePlacement,
        ) !=
        null,
    hero: heroAvailable,
    exclude: includedCount > 0,
  );
}

/// True only when selecting [photoId] can produce a visible, editorially safe
/// hero result on the currently rendered page. A balanced layout, an already
/// dominant photo, missing geometry, or a photo set with no strict dominant
/// arrangement must not advertise a no-op "Make hero" command.
bool canTravelBookPhotoBecomeHero(
  TravelBookEditorPageContext? pageContext,
  String? photoId,
) {
  final group = pageContext?.photoGroup;
  final normalizedPhotoId = photoId?.trim();
  if (group == null ||
      normalizedPhotoId == null ||
      normalizedPhotoId.isEmpty ||
      group.photoIds.length < 2 ||
      !group.photoIds.contains(normalizedPhotoId) ||
      group.heroPhotoIdOverride == normalizedPhotoId) {
    return false;
  }

  final photos = <String, PhotoBlock>{};
  PhotoLayoutBlock? layout;
  for (final block in pageContext!.spec.blocks) {
    if (block is PhotoBlock) {
      photos[block.photoId] = block;
    } else if (block is PhotoGridBlock) {
      for (final photo in block.photos) {
        photos[photo.photoId] = photo;
      }
    } else if (block is PhotoLayoutBlock) {
      layout = block;
    }
  }
  if (!group.photoIds.every(photos.containsKey)) return false;

  // If the selected photo already occupies a genuinely dominant rendered
  // rectangle, persisting hero intent would not create a visible promotion.
  final selected = photos[normalizedPhotoId]!;
  if (layout != null) {
    PhotoLayoutRectSpec? selectedRect;
    for (final rect in layout.rects) {
      if (rect.slot == selected.slot) selectedRect = rect;
    }
    if (selectedRect != null) {
      final selectedArea = selectedRect.width * selectedRect.height;
      var largestOther = 0.0;
      for (final rect in layout.rects) {
        if (rect.slot == selected.slot) continue;
        final area = rect.width * rect.height;
        if (area > largestOther) largestOther = area;
      }
      if (largestOther > 0 && selectedArea >= largestOther * 1.08) {
        return false;
      }
    }
  }

  final heroOrder = <String>[
    normalizedPhotoId,
    for (final id in group.photoIds)
      if (id != normalizedPhotoId) id,
  ];
  final ratios = <double>[for (final id in heroOrder) photos[id]!.aspectRatio];
  if (ratios.any((ratio) => !ratio.isFinite || ratio <= 0)) return false;
  return const TravelBookMemoryLayoutSolver()
      .editorHeroCompatiblePlans(aspectRatios: ratios)
      .isNotEmpty;
}

/// Expands the organizer's visible chapter order into the complete persisted
/// order expected by [TravelBookEditorStateService]. Excluded memories keep
/// their existing slots so hiding a chapter does not silently rewrite where it
/// will return if it is included again.
List<String> completeTravelBookMemoryOrderForPersistence({
  required TravelBookEditorState state,
  required List<String> includedMemoryIdsInOrder,
}) {
  final expectedIncludedIds = <String>{
    for (final step in state.steps)
      if (step.included) step.memoryId,
  };
  if (includedMemoryIdsInOrder.length != expectedIncludedIds.length ||
      includedMemoryIdsInOrder.toSet().length !=
          includedMemoryIdsInOrder.length ||
      !includedMemoryIdsInOrder.every(expectedIncludedIds.contains)) {
    throw StateError(
      'Cannot complete a memory order with unknown, duplicate, or missing ids.',
    );
  }

  final orderedIncluded = includedMemoryIdsInOrder.iterator;
  return <String>[
    for (final step in state.steps)
      if (step.included)
        (orderedIncluded..moveNext()).current
      else
        step.memoryId,
  ];
}

TravelBookEditorPageContext resolveTravelBookEditorPageContext({
  required TravelBookPage page,
  required TravelBookEditorState state,
  List<TravelBookPage>? bookPages,
}) {
  final spec = TravelBookPageSpec.fromJsonString(page.specJson);
  final memoryId = page.memoryId?.trim();
  TravelBookEditorStepState? step;
  if (memoryId != null && memoryId.isNotEmpty) {
    for (final candidate in state.steps) {
      if (candidate.memoryId == memoryId) {
        step = candidate;
        break;
      }
    }
  }

  TravelBookPhotoPageGroup? group;
  final pagePhotoIds = <String>[
    for (final block in spec.blocks)
      if (block is PhotoBlock) block.photoId,
    for (final block in spec.blocks)
      if (block is PhotoGridBlock)
        for (final photo in block.photos) photo.photoId,
  ];
  if (step != null) {
    for (final candidate in step.pageGroups) {
      if (_sameStringSet(candidate.photoIds, pagePhotoIds)) {
        group = candidate;
        break;
      }
    }
  }
  final renderedMemoryPages = step == null
      ? const <TravelBookPage>[]
      : (bookPages ?? <TravelBookPage>[page])
            .where((candidate) => candidate.memoryId?.trim() == step!.memoryId)
            .toList(growable: false);
  final renderedGroups = <List<String>>[];
  var hasSharedNarrative = false;
  var hasSeparateNarrative = false;
  for (final candidate in renderedMemoryPages) {
    final candidateSpec = TravelBookPageSpec.fromJsonString(candidate.specJson);
    final candidatePhotoIds = _travelBookSpecPhotoIds(candidateSpec).toList();
    final hasNarrative = candidateSpec.blocks.whereType<TextBlock>().any(
      (block) => block.field == 'note' && block.displayValue.trim().isNotEmpty,
    );
    if (hasNarrative) {
      if (candidatePhotoIds.isEmpty) {
        hasSeparateNarrative = true;
      } else {
        hasSharedNarrative = true;
      }
    }
    if (candidatePhotoIds.isNotEmpty) {
      renderedGroups.add(List<String>.unmodifiable(candidatePhotoIds));
    }
  }
  return TravelBookEditorPageContext(
    page: page,
    spec: spec,
    step: step,
    photoGroup: group,
    renderedPhotoIds: List<String>.unmodifiable(pagePhotoIds),
    renderedPagePhotoIds: List<List<String>>.unmodifiable(renderedGroups),
    renderedNarrativePlacement: hasSharedNarrative
        ? TravelBookNarrativePlacement.shareWithFirstPhotoPage
        : hasSeparateNarrative
        ? TravelBookNarrativePlacement.separateTextPage
        : null,
    photosOnlyMode: !state.settings.showStepText,
  );
}

bool _sameStringSet(List<String> first, List<String> second) {
  if (first.length != second.length) return false;
  return first.toSet().containsAll(second);
}

/// Resolves the photo rail in the exact order rendered by the current page.
/// Source-library order is unrelated to authored page/slot order and must not
/// be used for direct-manipulation controls.
List<SourcePhoto> orderedTravelBookPagePhotos({
  required TravelBookPageSpec spec,
  required List<SourcePhoto> photos,
}) {
  final orderedIds = <String>[];
  final seen = <String>{};
  for (final block in spec.blocks) {
    if (block is PhotoBlock && seen.add(block.photoId)) {
      orderedIds.add(block.photoId);
    } else if (block is PhotoGridBlock) {
      for (final photo in block.photos) {
        if (seen.add(photo.photoId)) orderedIds.add(photo.photoId);
      }
    }
  }
  final byId = <String, SourcePhoto>{
    for (final photo in photos) photo.id: photo,
  };
  return List<SourcePhoto>.unmodifiable([
    for (final id in orderedIds)
      if (byId[id] != null) byId[id]!,
  ]);
}

TravelBookThemePack travelBookEditorThemeForProject(
  TravelBookProject project, {
  TravelBookBookSettings? settings,
}) {
  final baseThemeId = TravelBookThemeId.values.byName(project.themeId);
  final formatId = TravelBookFormatId.values.byName(project.formatId);
  final themeColorId = TravelBookThemeColorId.values.byName(
    project.themeColorId,
  );
  final base = resolveTravelBookThemePack(
    baseThemeId: baseThemeId,
    formatId: formatId,
    themeColorId: themeColorId,
  );
  try {
    final effectiveSettings =
        settings ??
        () {
          final source = project.editorStateJson;
          if (source == null || source.trim().isEmpty) return null;
          return TravelBookEditorState.fromJsonString(source).settings;
        }();
    if (effectiveSettings == null) return base;
    return withTravelBookPageColors(
      base,
      pageBackgroundColorHex: effectiveSettings.pageBackgroundColorHex,
      textColorHex: effectiveSettings.textColorHex,
      allowLowContrastText: effectiveSettings.allowLowContrastText,
    );
  } on Object {
    return base;
  }
}

TravelBookBookSettings mergeTravelBookClosingSettings(
  TravelBookBookSettings base,
  TravelBookBookSettings closingDraft,
) {
  return TravelBookBookSettings(
    formatId: base.formatId,
    themeColorId: base.themeColorId,
    pageBackgroundColorHex: base.pageBackgroundColorHex,
    textColorHex: base.textColorHex,
    allowLowContrastText: base.allowLowContrastText,
    showStepText: base.showStepText,
    showWeather: base.showWeather,
    showClosingPage: closingDraft.showClosingPage,
    closingPageTitle: closingDraft.closingPageTitle,
    closingReflectionText: closingDraft.closingReflectionText,
  );
}

BackgroundBlock travelBookEditorContentBackground(
  TravelBookProject project, {
  TravelBookBookSettings? settings,
}) {
  final theme = travelBookEditorThemeForProject(project, settings: settings);
  return BackgroundBlock(
    colorHex: theme.colors.background,
    gradientEndHex: theme.backgroundTreatment == 'alternating'
        ? theme.colors.surface
        : null,
    textureAsset: theme.backgroundTreatment == 'paper_texture'
        ? 'paper_texture'
        : null,
  );
}

TravelBookTemplateId travelBookDefaultManualMemoryTemplate({
  required PhotoOrientation orientation,
  required int noteLength,
}) {
  if (orientation == PhotoOrientation.portrait || noteLength > 220) {
    return TravelBookTemplateId.memoryHeroCaption;
  }
  return TravelBookTemplateId.memoryFullBleed;
}

String formatTravelBookEditorMemoryDate(BuildContext context, DateTime date) {
  return MaterialLocalizations.of(context).formatMediumDate(date);
}

TravelBookPage? resolveTravelBookEditorSelectedPage(
  List<TravelBookPage> pages,
  String? selectedPageId,
) {
  if (pages.isEmpty) return null;
  for (final page in pages) {
    if (page.id == selectedPageId) return page;
  }
  return pages.first;
}

String travelBookEditorPageTitle(
  BuildContext context,
  TravelBookPageSpec spec,
) {
  if (spec.pageKind == TravelBookPageKind.quote) {
    for (final block in spec.blocks) {
      if (block is TextBlock && block.field == 'quote') {
        return block.displayValue.trim().isEmpty
            ? context.l10n.travelBookPageKindName(spec.pageKind)
            : block.displayValue;
      }
    }
  }
  for (final block in spec.blocks) {
    if (block is TextBlock &&
        (block.field == 'title' || block.field == 'quote')) {
      return block.displayValue.trim().isEmpty
          ? context.l10n.travelBookPageKindName(spec.pageKind)
          : block.displayValue;
    }
  }
  return context.l10n.travelBookPageKindName(spec.pageKind);
}

String travelBookEditorPageMetaLabel(
  BuildContext context,
  TravelBookPage page,
  TravelBookPageSpec spec,
) {
  final l10n = context.l10n;
  final segments = <String>[
    l10n.travelBookPageKindName(spec.pageKind),
    l10n.travelBookTemplateName(spec.templateId),
    if (page.isManual) l10n.travelBookManualTag,
  ];
  return segments.join(' • ');
}
