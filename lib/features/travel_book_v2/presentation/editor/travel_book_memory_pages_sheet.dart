import 'dart:io';
import '../../application/travel_book_render_service.dart';
import '../../application/travel_book_color_utils.dart';

import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../../core/widgets/app_fullscreen_route.dart';
import '../../../../core/widgets/app_modal_sheet.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/editorial_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/travel_book_source_service.dart';
import '../../application/travel_book_editor_state_service.dart';
import '../../application/travel_book_memory_composition_options_service.dart';
import '../../application/travel_book_memory_layout_solver.dart';
import '../../domain/travel_book_editor_state.dart';
import '../../domain/travel_book_types.dart';
import '../travel_book_v2_l10n.dart';

class TravelBookMemoryPagePlan {
  final List<List<String>> pagePhotoIds;
  final List<String> excludedPhotoIds;

  const TravelBookMemoryPagePlan({
    required this.pagePhotoIds,
    required this.excludedPhotoIds,
  });
}

Future<TravelBookMemoryPagePlan?> showTravelBookMemoryPagesSheet({
  required BuildContext context,
  required TravelBookEditorStepState step,
  required List<SourcePhoto> photos,
}) {
  return showAppModalBottomSheet<TravelBookMemoryPagePlan>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColorTokens.of(context).surface,
    builder: (_) => _MemoryPagesSheet(step: step, photos: photos),
  );
}

class _MemoryPagesSheet extends StatefulWidget {
  final TravelBookEditorStepState step;
  final List<SourcePhoto> photos;

  const _MemoryPagesSheet({required this.step, required this.photos});

  @override
  State<_MemoryPagesSheet> createState() => _MemoryPagesSheetState();
}

class _MemoryPagesSheetState extends State<_MemoryPagesSheet> {
  late List<List<String>> _groups;
  late Set<String> _excluded;
  String? _selectedPhotoId;
  bool _changed = false;

  Map<String, SourcePhoto> get _photosById => {
    for (final photo in widget.photos) photo.id: photo,
  };

  List<String> get _included => [for (final group in _groups) ...group];

  @override
  void initState() {
    super.initState();
    _groups = [
      for (final group in widget.step.pageGroups)
        if (group.photoIds.isNotEmpty) List<String>.from(group.photoIds),
    ];
    _excluded = widget.step.excludedPhotoIds.toSet();
    final assigned = {..._included, ..._excluded};
    for (final photoId in widget.step.allPhotoIds) {
      if (!assigned.contains(photoId)) _excluded.add(photoId);
    }
  }

  void _markChanged(VoidCallback mutation) {
    setState(() {
      mutation();
      _groups.removeWhere((group) => group.isEmpty);
      _changed = true;
    });
  }

  void _togglePhoto(String photoId) {
    if (_included.contains(photoId)) {
      _markChanged(() {
        for (final group in _groups) {
          group.remove(photoId);
        }
        _excluded.add(photoId);
        if (_selectedPhotoId == photoId) _selectedPhotoId = null;
      });
      return;
    }
    _markChanged(() {
      _excluded.remove(photoId);
      if (_groups.isEmpty ||
          _groups.last.length >= TravelBookPhotoPageGroup.maxPhotosPerPage) {
        _groups.add([photoId]);
      } else {
        _groups.last.add(photoId);
      }
    });
  }

  void _applyDistribution(List<int> sizes) {
    final ordered = _included;
    if (sizes.fold<int>(0, (sum, size) => sum + size) != ordered.length) {
      return;
    }
    _markChanged(() {
      var cursor = 0;
      _groups = [
        for (final size in sizes)
          ordered.sublist(cursor, cursor += size).toList(growable: true),
      ];
      _selectedPhotoId = null;
    });
  }

  List<List<int>> _distributionOptions(int count) {
    if (count == 0) return const [];
    if (count == 1) {
      return const [
        [1],
      ];
    }
    if (count == 2) {
      return const [
        [2],
        [1, 1],
      ];
    }
    if (count == 3) {
      return const [
        [3],
        [2, 1],
        [1, 2],
        [1, 1, 1],
      ];
    }
    if (count == 4) {
      return const [
        [4],
        [3, 1],
        [2, 2],
        [1, 3],
      ];
    }
    if (count == 5) {
      return const [
        [3, 2],
        [2, 3],
        [1, 4],
        [4, 1],
      ];
    }
    if (count == 6) {
      return const [
        [6],
        [3, 3],
        [2, 4],
        [4, 2],
      ];
    }
    final balanced = <int>[];
    var remaining = count;
    while (remaining > 0) {
      final pagesLeft = (remaining / 4).ceil();
      final size = (remaining / pagesLeft).ceil().clamp(
        1,
        TravelBookPhotoPageGroup.maxPhotosPerPage,
      );
      balanced.add(size);
      remaining -= size;
    }
    final packed = <int>[];
    remaining = count;
    while (remaining > 0) {
      final size = remaining.clamp(
        1,
        TravelBookPhotoPageGroup.maxPhotosPerPage,
      );
      packed.add(size);
      remaining -= size;
    }
    return [balanced, if (!_sameSizes(balanced, packed)) packed];
  }

  bool _sameSizes(List<int> first, List<int> second) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) return false;
    }
    return true;
  }

  (int, int)? _selectedPosition() {
    final selected = _selectedPhotoId;
    if (selected == null) return null;
    for (var groupIndex = 0; groupIndex < _groups.length; groupIndex++) {
      final photoIndex = _groups[groupIndex].indexOf(selected);
      if (photoIndex >= 0) return (groupIndex, photoIndex);
    }
    return null;
  }

  void _moveWithin(int delta) {
    final position = _selectedPosition();
    if (position == null) return;
    final group = _groups[position.$1];
    final target = (position.$2 + delta).clamp(0, group.length - 1);
    if (target == position.$2) return;
    _markChanged(() {
      final moved = group.removeAt(position.$2);
      group.insert(target, moved);
    });
  }

  void _moveToPage(int targetPage) {
    final position = _selectedPosition();
    if (position == null || targetPage < 0 || targetPage >= _groups.length) {
      return;
    }
    if (targetPage == position.$1 ||
        _groups[targetPage].length >=
            TravelBookPhotoPageGroup.maxPhotosPerPage) {
      return;
    }
    _markChanged(() {
      final photoId = _groups[position.$1].removeAt(position.$2);
      _groups[targetPage].add(photoId);
    });
  }

  void _moveToNewPage() {
    final position = _selectedPosition();
    if (position == null) return;
    _markChanged(() {
      final photoId = _groups[position.$1].removeAt(position.$2);
      _groups.add([photoId]);
    });
  }

  void _save() {
    Navigator.of(context).pop(
      TravelBookMemoryPagePlan(
        pagePhotoIds: [
          for (final group in _groups) List<String>.unmodifiable(group),
        ],
        excludedPhotoIds: [
          for (final photoId in widget.step.allPhotoIds)
            if (_excluded.contains(photoId)) photoId,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final options = _distributionOptions(_included.length);
    final selectedPosition = _selectedPosition();
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .92,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.travelBookStudioPageDistribution,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  EditorialIconButton(
                    tooltip: l10n.commonClose,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icons.close_rounded,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                children: [
                  Text(
                    l10n.travelBookEditorPhotosTitle,
                    style: _sectionTitle(colors),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.travelBookStudioPhotoSelectionHint,
                    style: TextStyle(color: colors.textSecondary, height: 1.35),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (
                          var index = 0;
                          index < widget.step.allPhotoIds.length;
                          index++
                        ) ...[
                          _SelectablePhoto(
                            photoId: widget.step.allPhotoIds[index],
                            photo: _photosById[widget.step.allPhotoIds[index]],
                            index: index,
                            included: _included.contains(
                              widget.step.allPhotoIds[index],
                            ),
                            onTap: () =>
                                _togglePhoto(widget.step.allPhotoIds[index]),
                          ),
                          if (index < widget.step.allPhotoIds.length - 1)
                            const SizedBox(width: 10),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.travelBookStudioPageDistribution,
                    style: _sectionTitle(colors),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.travelBookStudioPageDistributionHint,
                    style: TextStyle(color: colors.textSecondary, height: 1.35),
                  ),
                  if (options.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final sizes in options)
                          ChoiceChip(
                            label: Text(sizes.join(' + ')),
                            selected: _sameSizes(sizes, [
                              for (final group in _groups) group.length,
                            ]),
                            onSelected: (_) => _applyDistribution(sizes),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  for (
                    var pageIndex = 0;
                    pageIndex < _groups.length;
                    pageIndex++
                  )
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _PageGroupCard(
                        pageIndex: pageIndex,
                        photoIds: _groups[pageIndex],
                        photosById: _photosById,
                        selectedPhotoId: _selectedPhotoId,
                        onPhotoSelected: (photoId) => setState(
                          () => _selectedPhotoId = _selectedPhotoId == photoId
                              ? null
                              : photoId,
                        ),
                        onMoveHere:
                            selectedPosition != null &&
                                selectedPosition.$1 != pageIndex &&
                                _groups[pageIndex].length <
                                    TravelBookPhotoPageGroup.maxPhotosPerPage
                            ? () => _moveToPage(pageIndex)
                            : null,
                      ),
                    ),
                  if (selectedPosition != null)
                    _SelectedPhotoControls(
                      canMoveEarlier: selectedPosition.$2 > 0,
                      canMoveLater:
                          selectedPosition.$2 <
                          _groups[selectedPosition.$1].length - 1,
                      canMovePreviousPage: selectedPosition.$1 > 0,
                      canMoveNextPage: selectedPosition.$1 < _groups.length - 1,
                      onMoveEarlier: () => _moveWithin(-1),
                      onMoveLater: () => _moveWithin(1),
                      onMovePreviousPage: () =>
                          _moveToPage(selectedPosition.$1 - 1),
                      onMoveNextPage: () =>
                          _moveToPage(selectedPosition.$1 + 1),
                      onMoveToNewPage: _moveToNewPage,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _changed ? _save : null,
                  icon: const Icon(Icons.auto_stories_rounded),
                  label: Text(l10n.travelBookStudioApplyPagePlan),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle _sectionTitle(AppColorTokens colors) => TextStyle(
    color: colors.textPrimary,
    fontWeight: FontWeight.w900,
    fontSize: 16,
  );
}

class _SelectablePhoto extends StatelessWidget {
  final String photoId;
  final SourcePhoto? photo;
  final int index;
  final bool included;
  final VoidCallback onTap;

  const _SelectablePhoto({
    required this.photoId,
    required this.photo,
    required this.index,
    required this.included,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      button: true,
      selected: included,
      label: context.l10n.travelBookEditorPhotoSemanticLabel(index + 1),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          width: 82,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: included ? colors.selectedSurface : colors.surfaceRaised,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: included ? colors.success : colors.outlineSoft,
              width: included ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  _PhotoImage(photoId: photoId, photo: photo, size: 72),
                  Positioned(
                    right: 3,
                    top: 3,
                    child: CircleAvatar(
                      radius: 10,
                      backgroundColor: included
                          ? colors.success
                          : Colors.black54,
                      child: Icon(
                        included ? Icons.check_rounded : Icons.add_rounded,
                        size: 14,
                        color: included
                            ? AppContentContrastColors.foregroundOn(
                                colors.success,
                              )
                            : AppContentContrastColors.mapChromeForeground,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n.travelBookEditorPhotoShortLabel(index + 1),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: included ? colors.success : colors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageGroupCard extends StatelessWidget {
  final int pageIndex;
  final List<String> photoIds;
  final Map<String, SourcePhoto> photosById;
  final String? selectedPhotoId;
  final ValueChanged<String> onPhotoSelected;
  final VoidCallback? onMoveHere;

  const _PageGroupCard({
    required this.pageIndex,
    required this.photoIds,
    required this.photosById,
    required this.selectedPhotoId,
    required this.onPhotoSelected,
    required this.onMoveHere,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.travelBookEditorPhotoPageGroupLabel(
                    pageIndex + 1,
                    photoIds.length,
                  ),
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (onMoveHere != null)
                TextButton(
                  onPressed: onMoveHere,
                  child: Text(l10n.travelBookStudioMovePhotoHere),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final photoId in photoIds)
                Semantics(
                  button: true,
                  selected: selectedPhotoId == photoId,
                  child: InkWell(
                    onTap: () => onPhotoSelected(photoId),
                    borderRadius: BorderRadius.circular(10),
                    child: AnimatedContainer(
                      duration: AppMotion.fast,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: selectedPhotoId == photoId
                            ? colors.selectedSurface
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selectedPhotoId == photoId
                              ? colors.accentWarm
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: _PhotoImage(
                        photoId: photoId,
                        photo: photosById[photoId],
                        size: 66,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SelectedPhotoControls extends StatelessWidget {
  final bool canMoveEarlier;
  final bool canMoveLater;
  final bool canMovePreviousPage;
  final bool canMoveNextPage;
  final VoidCallback onMoveEarlier;
  final VoidCallback onMoveLater;
  final VoidCallback onMovePreviousPage;
  final VoidCallback onMoveNextPage;
  final VoidCallback onMoveToNewPage;

  const _SelectedPhotoControls({
    required this.canMoveEarlier,
    required this.canMoveLater,
    required this.canMovePreviousPage,
    required this.canMoveNextPage,
    required this.onMoveEarlier,
    required this.onMoveLater,
    required this.onMovePreviousPage,
    required this.onMoveNextPage,
    required this.onMoveToNewPage,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.selectedSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.travelBookStudioSelectedPhotoActions,
            style: TextStyle(
              color: colors.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: canMoveEarlier ? onMoveEarlier : null,
                icon: const Icon(Icons.arrow_back_rounded),
                label: Text(l10n.travelBookStudioEarlier),
              ),
              OutlinedButton.icon(
                onPressed: canMoveLater ? onMoveLater : null,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(l10n.travelBookStudioLater),
              ),
              OutlinedButton.icon(
                onPressed: canMovePreviousPage ? onMovePreviousPage : null,
                icon: const Icon(Icons.skip_previous_rounded),
                label: Text(l10n.travelBookStudioPreviousPage),
              ),
              OutlinedButton.icon(
                onPressed: canMoveNextPage ? onMoveNextPage : null,
                icon: const Icon(Icons.skip_next_rounded),
                label: Text(l10n.travelBookStudioNextPage),
              ),
              TextButton.icon(
                onPressed: onMoveToNewPage,
                icon: const Icon(Icons.note_add_outlined),
                label: Text(l10n.travelBookStudioMoveToNewPage),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PhotoImage extends StatelessWidget {
  final String photoId;
  final SourcePhoto? photo;
  final double size;

  const _PhotoImage({
    required this.photoId,
    required this.photo,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final path = photo?.thumbnailPath?.trim().isNotEmpty == true
        ? photo!.thumbnailPath!.trim()
        : photo?.localPath.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox.square(
        dimension: size,
        child: path == null || path.isEmpty
            ? _fallback(context)
            : Image.file(
                File(path),
                fit: BoxFit.cover,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                errorBuilder: (_, _, _) => _fallback(context),
              ),
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    return ColoredBox(
      color: AppColorTokens.of(context).surfaceSoft,
      child: Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: AppColorTokens.of(context).textMuted,
        ),
      ),
    );
  }
}

Future<TravelBookCompatiblePhotoLayoutOption?> showTravelBookLayoutPicker({
  required BuildContext context,
  required List<TravelBookCompatiblePhotoLayoutOption> options,
  required List<SourcePhoto> photos,
  required String? selectedPlanId,
}) {
  return showAppModalBottomSheet<TravelBookCompatiblePhotoLayoutOption>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColorTokens.of(context).surface,
    builder: (_) => _LayoutPickerSheet(
      options: options,
      photos: photos,
      selectedPlanId: selectedPlanId,
    ),
  );
}

class _LayoutPickerSheet extends StatefulWidget {
  final List<TravelBookCompatiblePhotoLayoutOption> options;
  final List<SourcePhoto> photos;
  final String? selectedPlanId;

  const _LayoutPickerSheet({
    required this.options,
    required this.photos,
    required this.selectedPlanId,
  });

  @override
  State<_LayoutPickerSheet> createState() => _LayoutPickerSheetState();
}

class _LayoutPickerSheetState extends State<_LayoutPickerSheet> {
  late String? _selectedPlanId =
      widget.selectedPlanId ??
      (widget.options.isEmpty ? null : widget.options.first.planId);

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final photosById = {for (final photo in widget.photos) photo.id: photo};
    TravelBookCompatiblePhotoLayoutOption? selected;
    for (final option in widget.options) {
      if (option.planId == _selectedPlanId) selected = option;
    }
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .72,
        child: Column(
          children: [
            _FocusedSheetHeader(
              title: context.l10n.travelBookEditorCompatibleLayouts,
              onClose: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: widget.options.length <= 1
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 36,
                              color: colors.accentWarm,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              context.l10n.travelBookEditorNoAlternateLayouts,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: colors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 1.12,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                      itemCount: widget.options.length,
                      itemBuilder: (context, index) {
                        final option = widget.options[index];
                        final isSelected = option.planId == _selectedPlanId;
                        return Semantics(
                          button: true,
                          selected: isSelected,
                          label: index == 0
                              ? context.l10n.travelBookEditorRecommended
                              : '${context.l10n.travelBookEditorLayout} ${index + 1}',
                          child: InkWell(
                            onTap: () =>
                                setState(() => _selectedPlanId = option.planId),
                            borderRadius: BorderRadius.circular(18),
                            child: AnimatedContainer(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : AppMotion.fast,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? colors.selectedSurface
                                    : colors.surfaceRaised,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isSelected
                                      ? colors.accentWarm
                                      : colors.outlineSoft,
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Expanded(
                                    child:
                                        option.previewSpec != null &&
                                            option.previewTheme != null
                                        ? ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            child: FittedBox(
                                              fit: BoxFit.contain,
                                              child: SizedBox(
                                                width: 842,
                                                height: 595,
                                                child: ColoredBox(
                                                  color: travelBookColorFromHex(
                                                    option
                                                        .previewTheme!
                                                        .colors
                                                        .background,
                                                  ),
                                                  child: const TravelBookRenderService()
                                                      .buildPreviewBody(
                                                        spec:
                                                            option.previewSpec!,
                                                        theme: option
                                                            .previewTheme!,
                                                        localeTag:
                                                            Localizations.localeOf(
                                                              context,
                                                            ).toLanguageTag(),
                                                        photoDecodeWidth: 420,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          )
                                        : _VisualPhotoPlan(
                                            photoIds: option.slotPhotoIds,
                                            rects: option.rects,
                                            photosById: photosById,
                                            stageAspectRatio:
                                                option.stageAspectRatio,
                                            layoutVariant: option.variant,
                                          ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    index == 0
                                        ? context
                                              .l10n
                                              .travelBookEditorRecommended
                                        : '${context.l10n.travelBookEditorLayout} ${index + 1}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (widget.options.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: selected == null
                        ? null
                        : () => Navigator.of(context).pop(selected),
                    child: Text(context.l10n.travelBookEditorApplyLayout),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Future<TravelBookMemoryCompositionOption?> showTravelBookCompositionPicker({
  required BuildContext context,
  required String title,
  required List<TravelBookMemoryCompositionOption> options,
  required List<SourcePhoto> photos,
  String? selectedOptionId,
}) {
  return showAppFullscreenRoute<TravelBookMemoryCompositionOption>(
    context: context,
    builder: (_) => _CompositionPickerScreen(
      title: title,
      options: options,
      photos: photos,
      selectedOptionId: selectedOptionId,
    ),
  );
}

class _CompositionPickerScreen extends StatefulWidget {
  final String title;
  final List<TravelBookMemoryCompositionOption> options;
  final List<SourcePhoto> photos;
  final String? selectedOptionId;

  const _CompositionPickerScreen({
    required this.title,
    required this.options,
    required this.photos,
    this.selectedOptionId,
  });

  @override
  State<_CompositionPickerScreen> createState() =>
      _CompositionPickerScreenState();
}

class _CompositionPickerScreenState extends State<_CompositionPickerScreen> {
  late String? _selectedId =
      widget.options.any((option) => option.id == widget.selectedOptionId)
      ? widget.selectedOptionId
      : null;

  final _pageScrollControllers = <String, ScrollController>{};

  @override
  void dispose() {
    for (final controller in _pageScrollControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _pageArrows(
    ScrollController controller,
    double pageStride,
  ) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final back = controller.hasClients && controller.offset > 1;
      final forward =
          !controller.hasClients ||
          !controller.position.hasContentDimensions ||
          controller.offset < controller.position.maxScrollExtent - 1;
      void move(bool next) {
        if (!controller.hasClients ||
            !controller.position.hasContentDimensions) {
          return;
        }
        final target = (controller.offset + (next ? 1 : -1) * pageStride * 2)
            .clamp(0.0, controller.position.maxScrollExtent)
            .toDouble();
        if (MediaQuery.disableAnimationsOf(context)) {
          controller.jumpTo(target);
        } else {
          controller.animateTo(
            target,
            duration: AppMotion.fast,
            curve: Curves.easeOut,
          );
        }
      }

      Widget arrow(bool next) => SizedBox.square(
        dimension: 44,
        child: IconButton(
          style: IconButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size.square(44),
            maximumSize: const Size.square(44),
            visualDensity: VisualDensity.standard,
          ),
          tooltip: next
              ? MaterialLocalizations.of(context).nextPageTooltip
              : MaterialLocalizations.of(context).previousPageTooltip,
          onPressed: () => move(next),
          icon: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColorTokens.of(context).surfaceRaised,
              shape: BoxShape.circle,
              border: Border.all(color: AppColorTokens.of(context).outlineSoft),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x26000000),
                  blurRadius: 5,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Icon(
              next ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
              size: 22,
              color: AppColorTokens.of(context).textPrimary,
            ),
          ),
        ),
      );
      return Stack(
        children: [
          if (back) Align(alignment: Alignment.centerLeft, child: arrow(false)),
          if (forward)
            Align(alignment: Alignment.centerRight, child: arrow(true)),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final photosById = {for (final photo in widget.photos) photo.id: photo};
    final recommendedId = widget.options.isEmpty
        ? null
        : widget.options.first.id;
    final displayedOptions = <TravelBookMemoryCompositionOption>[];
    final displayedIds = <String>{};
    void addById(String? id) {
      if (id == null || !displayedIds.add(id)) return;
      for (final option in widget.options) {
        if (option.id == id) {
          displayedOptions.add(option);
          return;
        }
      }
      displayedIds.remove(id);
    }

    addById(widget.selectedOptionId);
    addById(recommendedId);
    for (final option in widget.options) {
      if (displayedIds.add(option.id)) displayedOptions.add(option);
    }

    String optionTitle(TravelBookMemoryCompositionOption option) {
      if (option.id == widget.selectedOptionId) {
        return context.l10n.travelBookEditorCurrentlyUsed;
      }
      if (option.id == recommendedId) {
        return context.l10n.travelBookEditorRecommended;
      }
      return context.l10n.travelBookPageCountChip(option.pageCount);
    }

    TravelBookMemoryCompositionOption? selected;
    for (final option in widget.options) {
      if (option.id == _selectedId) selected = option;
    }
    return Scaffold(
      backgroundColor: colors.appBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppScreenHeader(
              family: AppScreenHeaderFamily.child,
              title: widget.title,
              subtitle: context.l10n.travelBookStudioPageDistribution,
              leading: EditorialIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
            Expanded(
              child: widget.options.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          context.l10n.travelBookEditorNoAlternateLayouts,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                      itemCount: displayedOptions.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final option = displayedOptions[index];
                        final isSelected = option.id == _selectedId;
                        final title = optionTitle(option);
                        final pageController = _pageScrollControllers
                            .putIfAbsent(option.id, () => ScrollController());
                        return Semantics(
                          button: true,
                          selected: isSelected,
                          label: title,
                          child: InkWell(
                            onTap: () =>
                                setState(() => _selectedId = option.id),
                            borderRadius: BorderRadius.circular(20),
                            child: AnimatedContainer(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : AppMotion.fast,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? colors.selectedSurface
                                    : colors.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? colors.accentWarm
                                      : colors.outlineSoft,
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          title,
                                          style: TextStyle(
                                            color: colors.textPrimary,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                      if (isSelected)
                                        Icon(
                                          Icons.check_circle,
                                          color: colors.accentWarm,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      // Keep two complete landscape pages visible,
                                      // including shadow padding and the gutter.
                                      final pageWidth =
                                          ((constraints.maxWidth - 18) / 2)
                                              .clamp(1.0, 181.0)
                                              .toDouble();
                                      return SizedBox(
                                        height: pageWidth * 595 / 842 + 12,
                                        child: Stack(
                                          children: [
                                            Positioned.fill(
                                              child: ListView.separated(
                                                controller: pageController,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 3,
                                                      vertical: 6,
                                                    ),
                                                scrollDirection:
                                                    Axis.horizontal,
                                                itemCount: option.pageCount,
                                                separatorBuilder: (_, _) =>
                                                    const SizedBox(width: 12),
                                                itemBuilder: (context, pageIndex) {
                                                  if (option.previewSpecs !=
                                                          null &&
                                                      option.previewTheme !=
                                                          null) {
                                                    return Container(
                                                      width: pageWidth,
                                                      decoration: BoxDecoration(
                                                        color:
                                                            travelBookColorFromHex(
                                                              option
                                                                  .previewTheme!
                                                                  .colors
                                                                  .background,
                                                            ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              3,
                                                            ),
                                                        boxShadow: const [
                                                          BoxShadow(
                                                            color: Color(
                                                              0x18000000,
                                                            ),
                                                            blurRadius: 5,
                                                            offset: Offset(
                                                              0,
                                                              2,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                      foregroundDecoration:
                                                          BoxDecoration(
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  3,
                                                                ),
                                                            border: Border.all(
                                                              color:
                                                                  const Color(
                                                                    0x30000000,
                                                                  ),
                                                              width: 0.7,
                                                            ),
                                                          ),
                                                      child: ClipRRect(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              3,
                                                            ),
                                                        child: FittedBox(
                                                          fit: BoxFit.contain,
                                                          child: SizedBox(
                                                            width: 842,
                                                            height: 595,
                                                            child: TravelBookRenderService().buildPreviewBody(
                                                              spec: option
                                                                  .previewSpecs![pageIndex],
                                                              theme: option
                                                                  .previewTheme!,
                                                              localeTag:
                                                                  Localizations.localeOf(
                                                                    context,
                                                                  ).toLanguageTag(),
                                                              photoDecodeWidth:
                                                                  420,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                  final page =
                                                      option.pages[pageIndex];
                                                  return SizedBox(
                                                    width: pageWidth,
                                                    child: page.hasPhotos
                                                        ? _VisualPhotoPlan(
                                                            photoIds:
                                                                page
                                                                    .slotPhotoIds
                                                                    .isEmpty
                                                                ? page.photoIds
                                                                : page.slotPhotoIds,
                                                            rects: page
                                                                .layoutRects,
                                                            photosById:
                                                                photosById,
                                                            stageAspectRatio:
                                                                page.stageAspectRatio ??
                                                                1.46,
                                                          )
                                                        : _TextPageMiniature(
                                                            role: page.role,
                                                          ),
                                                  );
                                                },
                                              ),
                                            ),
                                            if (option.pageCount > 2)
                                              Positioned.fill(
                                                child: _pageArrows(
                                                  pageController,
                                                  pageWidth + 12,
                                                ),
                                              ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          onPressed: selected == null
              ? null
              : () => Navigator.of(context).pop(selected),
          icon: const Icon(Icons.auto_stories_rounded),
          label: Text(context.l10n.travelBookStudioApplyPagePlan),
        ),
      ),
    );
  }
}

class _VisualPhotoPlan extends StatelessWidget {
  final List<String> photoIds;
  final List<TravelBookNormalizedRect> rects;
  final Map<String, SourcePhoto> photosById;
  final double stageAspectRatio;
  final TravelBookLayoutVariant? layoutVariant;

  const _VisualPhotoPlan({
    required this.photoIds,
    required this.rects,
    required this.photosById,
    required this.stageAspectRatio,
    this.layoutVariant,
  });

  @override
  Widget build(BuildContext context) {
    final safeRects = rects.length == photoIds.length && rects.isNotEmpty
        ? rects
        : _fallbackRects(photoIds.length);
    return Center(
      child: AspectRatio(
        aspectRatio: stageAspectRatio.isFinite && stageAspectRatio > 0
            ? stageAspectRatio
            : 1.46,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ColoredBox(
            color: AppColorTokens.of(context).surfaceSoft,
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                children: [
                  if (layoutVariant ==
                          TravelBookLayoutVariant.singlePhotoCard ||
                      layoutVariant ==
                          TravelBookLayoutVariant.singlePhotoStoryReversed)
                    const Positioned(
                      left: 92,
                      right: 8,
                      top: 28,
                      child: _SinglePhotoTextHint(compactCard: true),
                    ),
                  if (layoutVariant == TravelBookLayoutVariant.singlePhotoStory)
                    const Positioned(
                      left: 8,
                      right: 94,
                      top: 12,
                      child: _SinglePhotoTextHint(compactCard: false),
                    ),
                  for (var index = 0; index < photoIds.length; index++)
                    Positioned(
                      left: safeRects[index].left * constraints.maxWidth,
                      top: safeRects[index].top * constraints.maxHeight,
                      width: safeRects[index].width * constraints.maxWidth,
                      height: safeRects[index].height * constraints.maxHeight,
                      child: Padding(
                        padding: const EdgeInsets.all(1.5),
                        child: _PlanPhoto(
                          photoId: photoIds[index],
                          photo: photosById[photoIds[index]],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<TravelBookNormalizedRect> _fallbackRects(int count) {
    if (count <= 0) return const [];
    final width = 1 / count;
    return [
      for (var index = 0; index < count; index++)
        TravelBookNormalizedRect(
          left: index * width,
          top: 0,
          width: width,
          height: 1,
        ),
    ];
  }
}

class _SinglePhotoTextHint extends StatelessWidget {
  final bool compactCard;

  const _SinglePhotoTextHint({required this.compactCard});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      padding: EdgeInsets.all(compactCard ? 7 : 2),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(compactCard ? 7 : 2),
        border: compactCard ? Border.all(color: colors.outlineSoft) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 4, width: 32, color: colors.textPrimary),
          const SizedBox(height: 5),
          Container(
            height: 3,
            color: colors.textSecondary.withValues(alpha: .7),
          ),
          const SizedBox(height: 3),
          FractionallySizedBox(
            widthFactor: .72,
            child: Container(
              height: 3,
              color: colors.textSecondary.withValues(alpha: .45),
            ),
          ),
          if (!compactCard) ...[
            const SizedBox(height: 10),
            for (var index = 0; index < 3; index++) ...[
              Container(
                height: 2.5,
                color: colors.textSecondary.withValues(alpha: .38),
              ),
              const SizedBox(height: 3),
            ],
          ],
        ],
      ),
    );
  }
}

class _PlanPhoto extends StatelessWidget {
  final String photoId;
  final SourcePhoto? photo;

  const _PlanPhoto({required this.photoId, required this.photo});

  @override
  Widget build(BuildContext context) {
    final path = photo?.thumbnailPath?.trim().isNotEmpty == true
        ? photo!.thumbnailPath!.trim()
        : photo?.localPath.trim();
    if (path == null || path.isEmpty) {
      return ColoredBox(
        color: AppColorTokens.of(context).surfaceSoft,
        child: Icon(Icons.broken_image_outlined),
      );
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      cacheWidth: 420,
      errorBuilder: (_, _, _) => ColoredBox(
        color: AppColorTokens.of(context).surfaceSoft,
        child: Icon(Icons.broken_image_outlined),
      ),
    );
  }
}

class _TextPageMiniature extends StatelessWidget {
  final TravelBookMemoryCompositionPageRole role;

  const _TextPageMiniature({required this.role});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColorTokens.of(context).outlineStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 74,
            height: 8,
            color: AppColorTokens.of(context).textPrimary,
          ),
          const SizedBox(height: 12),
          for (var index = 0; index < 4; index++) ...[
            Container(
              height: 4,
              color: AppColorTokens.of(
                context,
              ).textMuted.withValues(alpha: .34),
            ),
            const SizedBox(height: 5),
          ],
        ],
      ),
    );
  }
}

class _FocusedSheetHeader extends StatelessWidget {
  final String title;
  final VoidCallback onClose;

  const _FocusedSheetHeader({required this.title, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 8, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
            ),
          ),
          EditorialIconButton(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: onClose,
            icon: Icons.close_rounded,
          ),
        ],
      ),
    );
  }
}
