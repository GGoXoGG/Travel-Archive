import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/travel_book_source_service.dart';
import '../../application/travel_book_memory_selection.dart';
import '../../domain/travel_book_editor_state.dart';
import '../travel_book_v2_l10n.dart';

class TravelBookStepPhotoSelectorStrip extends StatelessWidget {
  final TravelBookEditorStepState step;
  final List<SourcePhoto> photos;
  final void Function(String photoId, bool selected) onPhotoToggled;

  const TravelBookStepPhotoSelectorStrip({
    super.key,
    required this.step,
    required this.photos,
    required this.onPhotoToggled,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selectedPhotoIds = resolveTravelBookSelectedPhotoIds(step);
    final selectedPhotoIdSet = selectedPhotoIds.toSet();
    final byId = {for (final photo in photos) photo.id: photo};
    final ordered = [
      for (final photoId in step.allPhotoIds) byId[photoId],
    ].whereType<SourcePhoto>().toList(growable: false);
    final missingPhotoIds = [
      for (final photoId in step.allPhotoIds)
        if (!byId.containsKey(photoId)) photoId,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.travelBookEditorPhotosTitle,
                style: TextStyle(
                  color: AppColorTokens.of(context).textSecondary,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            Text(
              l10n.travelBookEditorPhotosSelectedCount(
                selectedPhotoIds.length,
                step.allPhotoIds.length,
              ),
              style: TextStyle(
                color: AppColorTokens.of(context).textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (ordered.isEmpty && missingPhotoIds.isEmpty)
          Text(
            l10n.travelBookEditorNoPhotosForStep,
            style: TextStyle(color: AppColorTokens.of(context).textSecondary),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                for (var index = 0; index < ordered.length; index++) ...[
                  _PhotoToggleTile(
                    photo: ordered[index],
                    index: index,
                    selected: selectedPhotoIdSet.contains(ordered[index].id),
                    onChanged: (selected) =>
                        onPhotoToggled(ordered[index].id, selected),
                  ),
                  const SizedBox(width: 10),
                ],
                for (
                  var index = 0;
                  index < missingPhotoIds.length;
                  index++
                ) ...[
                  _MissingPhotoToggleTile(
                    photoId: missingPhotoIds[index],
                    index: ordered.length + index,
                    selected: selectedPhotoIdSet.contains(
                      missingPhotoIds[index],
                    ),
                    onChanged: (selected) =>
                        onPhotoToggled(missingPhotoIds[index], selected),
                  ),
                  if (index != missingPhotoIds.length - 1)
                    const SizedBox(width: 10),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _PhotoToggleTile extends StatelessWidget {
  final SourcePhoto photo;
  final int index;
  final bool selected;
  final ValueChanged<bool> onChanged;

  const _PhotoToggleTile({
    required this.photo,
    required this.index,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final imagePath = (photo.thumbnailPath?.trim().isNotEmpty == true)
        ? photo.thumbnailPath!.trim()
        : photo.localPath;

    return Semantics(
      button: true,
      selected: selected,
      label: context.l10n.travelBookEditorPhotoSemanticLabel(index + 1),
      child: InkWell(
        onTap: () => onChanged(!selected),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.standardEnterCurve,
          width: 76,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: selected
                ? AppColorTokens.of(context).visited.withValues(alpha: 0.12)
                : AppColorTokens.of(context).appBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? AppColorTokens.of(context).visited
                  : AppColorTokens.of(context).outlineStrong,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Image.file(
                        File(imagePath),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const _PhotoThumbFallback(
                              icon: Icons.image_not_supported_outlined,
                            ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: _SelectionDot(selected: selected),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                context.l10n.travelBookEditorPhotoShortLabel(index + 1),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected
                      ? AppColorTokens.of(context).visited
                      : AppColorTokens.of(context).textSecondary,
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

class _MissingPhotoToggleTile extends StatelessWidget {
  final String photoId;
  final int index;
  final bool selected;
  final ValueChanged<bool> onChanged;

  const _MissingPhotoToggleTile({
    required this.photoId,
    required this.index,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!selected),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.standardEnterCurve,
        width: 76,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: selected
              ? AppColorTokens.of(context).visited.withValues(alpha: 0.12)
              : AppColorTokens.of(context).appBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppColorTokens.of(context).visited
                : AppColorTokens.of(context).outlineStrong,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                const AspectRatio(
                  aspectRatio: 1,
                  child: _PhotoThumbFallback(icon: Icons.image_outlined),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: _SelectionDot(selected: selected),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              context.l10n.travelBookEditorPhotoShortLabel(index + 1),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected
                    ? AppColorTokens.of(context).visited
                    : AppColorTokens.of(context).textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoThumbFallback extends StatelessWidget {
  final IconData icon;

  const _PhotoThumbFallback({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColorTokens.of(context).surfaceSoft,
      alignment: Alignment.center,
      child: Icon(icon, color: AppColorTokens.of(context).textMuted, size: 22),
    );
  }
}

class _SelectionDot extends StatelessWidget {
  final bool selected;

  const _SelectionDot({required this.selected});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.standardEnterCurve,
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: selected
            ? AppColorTokens.of(context).visited
            : Colors.black.withValues(alpha: 0.42),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.4),
      ),
      child: Icon(
        selected ? Icons.check_rounded : Icons.add_rounded,
        color: Colors.white,
        size: 14,
      ),
    );
  }
}

class TravelBookStepPageGroupStrip extends StatelessWidget {
  final List<TravelBookPhotoPageGroup> groups;
  final List<SourcePhoto> photos;
  final VoidCallback onCreateGroup;
  final ValueChanged<String> onDeleteEmptyGroup;
  final VoidCallback onResetGrouping;
  final ValueChanged<TravelBookPhotoGroupingPreset> onApplyPreset;
  final void Function(String photoId, String targetGroupId, int targetIndex)
  onPhotoMoved;

  const TravelBookStepPageGroupStrip({
    super.key,
    required this.groups,
    required this.photos,
    required this.onCreateGroup,
    required this.onDeleteEmptyGroup,
    required this.onResetGrouping,
    required this.onApplyPreset,
    required this.onPhotoMoved,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final photosById = {for (final photo in photos) photo.id: photo};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.travelBookEditorPageGroupsTitle,
                style: TextStyle(
                  color: AppColorTokens.of(context).textSecondary,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
            IconButton(
              tooltip: l10n.travelBookEditorAddEmptyPage,
              onPressed: onCreateGroup,
              icon: const Icon(Icons.add_to_photos_outlined),
              color: AppColorTokens.of(context).textSecondary,
            ),
            IconButton(
              tooltip: l10n.travelBookEditorResetGrouping,
              onPressed: onResetGrouping,
              icon: const Icon(Icons.replay_outlined),
              color: AppColorTokens.of(context).textSecondary,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in TravelBookPhotoGroupingPreset.values)
              ActionChip(
                avatar: Icon(_presetIcon(preset), size: 16),
                label: Text(_presetLabel(l10n, preset)),
                onPressed: () => onApplyPreset(preset),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (groups.isEmpty)
          Text(
            l10n.travelBookEditorNoPageGroups,
            style: TextStyle(color: AppColorTokens.of(context).textSecondary),
          )
        else
          Column(
            children: [
              for (var index = 0; index < groups.length; index++)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: index == groups.length - 1 ? 0 : 8,
                  ),
                  child: DragTarget<String>(
                    onWillAcceptWithDetails: (details) {
                      final target = groups[index];
                      return !target.isFull ||
                          target.photoIds.contains(details.data);
                    },
                    onAcceptWithDetails: (details) => onPhotoMoved(
                      details.data,
                      groups[index].id,
                      groups[index].photoIds.length,
                    ),
                    builder: (context, candidateData, rejectedData) {
                      return _PhotoGroupCard(
                        group: groups[index],
                        index: index,
                        photosById: photosById,
                        highlighted: candidateData.isNotEmpty,
                        onDeleteEmptyGroup: onDeleteEmptyGroup,
                        onPhotoMoved: onPhotoMoved,
                      );
                    },
                  ),
                ),
            ],
          ),
      ],
    );
  }

  IconData _presetIcon(TravelBookPhotoGroupingPreset preset) {
    switch (preset) {
      case TravelBookPhotoGroupingPreset.automatic:
        return Icons.auto_awesome_outlined;
      case TravelBookPhotoGroupingPreset.singlePage:
        return Icons.filter_1_outlined;
      case TravelBookPhotoGroupingPreset.leadOne:
        return Icons.looks_one_outlined;
      case TravelBookPhotoGroupingPreset.splitEven:
        return Icons.grid_view_outlined;
      case TravelBookPhotoGroupingPreset.leadThree:
        return Icons.looks_3_outlined;
    }
  }

  String _presetLabel(
    AppLocalizations l10n,
    TravelBookPhotoGroupingPreset preset,
  ) {
    switch (preset) {
      case TravelBookPhotoGroupingPreset.automatic:
        return l10n.travelBookEditorPresetAutomatic;
      case TravelBookPhotoGroupingPreset.singlePage:
        return l10n.travelBookEditorPresetSinglePage;
      case TravelBookPhotoGroupingPreset.leadOne:
        return l10n.travelBookEditorPresetLeadOne;
      case TravelBookPhotoGroupingPreset.splitEven:
        return l10n.travelBookEditorPresetSplitEven;
      case TravelBookPhotoGroupingPreset.leadThree:
        return l10n.travelBookEditorPresetLeadThree;
    }
  }
}

class _PhotoGroupCard extends StatelessWidget {
  final TravelBookPhotoPageGroup group;
  final int index;
  final Map<String, SourcePhoto> photosById;
  final bool highlighted;
  final ValueChanged<String> onDeleteEmptyGroup;
  final void Function(String photoId, String targetGroupId, int targetIndex)
  onPhotoMoved;

  const _PhotoGroupCard({
    required this.group,
    required this.index,
    required this.photosById,
    required this.highlighted,
    required this.onDeleteEmptyGroup,
    required this.onPhotoMoved,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.standardEnterCurve,
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColorTokens.of(context).visited.withValues(alpha: 0.08)
            : AppColorTokens.of(context).surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlighted
              ? AppColorTokens.of(context).visited
              : AppColorTokens.of(context).outlineStrong,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                group.isEmpty
                    ? Icons.add_photo_alternate_outlined
                    : Icons.photo_library_outlined,
                size: 18,
                color: group.isEmpty
                    ? AppColorTokens.of(context).textMuted
                    : AppColorTokens.of(context).visited,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  group.isEmpty
                      ? l10n.travelBookEditorEmptyPageGroupLabel(index + 1)
                      : l10n.travelBookEditorPhotoPageGroupLabel(
                          index + 1,
                          group.photoIds.length,
                        ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColorTokens.of(context).textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              if (group.isEmpty)
                IconButton(
                  tooltip: MaterialLocalizations.of(
                    context,
                  ).deleteButtonTooltip,
                  onPressed: () => onDeleteEmptyGroup(group.id),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  color: AppColorTokens.of(context).textMuted,
                  constraints: const BoxConstraints.tightFor(
                    width: 48,
                    height: 48,
                  ),
                  padding: EdgeInsets.zero,
                ),
            ],
          ),
          if (!group.isEmpty) ...[
            const SizedBox(height: 2),
            Text(
              l10n.travelBookEditorGroupCapacityLabel(
                group.photoIds.length,
                TravelBookPhotoPageGroup.maxPhotosPerPage,
              ),
              style: TextStyle(
                color: group.isFull
                    ? AppColorTokens.of(context).textMuted
                    : AppColorTokens.of(context).textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 8),
          if (group.photoIds.isEmpty)
            SizedBox(
              height: 48,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Icon(
                  Icons.add_photo_alternate_outlined,
                  color: AppColorTokens.of(
                    context,
                  ).textMuted.withValues(alpha: 0.65),
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (
                  var photoIndex = 0;
                  photoIndex < group.photoIds.length;
                  photoIndex++
                )
                  DragTarget<String>(
                    onWillAcceptWithDetails: (details) =>
                        details.data != group.photoIds[photoIndex] &&
                        (!group.isFull ||
                            group.photoIds.contains(details.data)),
                    onAcceptWithDetails: (details) =>
                        onPhotoMoved(details.data, group.id, photoIndex),
                    builder: (context, candidateData, rejectedData) =>
                        DecoratedBox(
                          decoration: BoxDecoration(
                            border: candidateData.isEmpty
                                ? null
                                : Border.all(
                                    color: AppColorTokens.of(context).visited,
                                    width: 2,
                                  ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: _DraggableGroupPhotoTile(
                            photoId: group.photoIds[photoIndex],
                            photo: photosById[group.photoIds[photoIndex]],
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

class _DraggableGroupPhotoTile extends StatelessWidget {
  final String photoId;
  final SourcePhoto? photo;

  const _DraggableGroupPhotoTile({required this.photoId, required this.photo});

  @override
  Widget build(BuildContext context) {
    final tile = _GroupPhotoThumbnail(photoId: photoId, photo: photo);
    return LongPressDraggable<String>(
      data: photoId,
      feedback: Material(
        color: Colors.transparent,
        child: Transform.scale(scale: 1.05, child: tile),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: tile),
      child: tile,
    );
  }
}

class _GroupPhotoThumbnail extends StatelessWidget {
  final String photoId;
  final SourcePhoto? photo;

  const _GroupPhotoThumbnail({required this.photoId, required this.photo});

  @override
  Widget build(BuildContext context) {
    final path = photo?.thumbnailPath ?? photo?.localPath;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 58,
        height: 58,
        color: AppColorTokens.of(context).appBackground,
        child: path == null || path.isEmpty
            ? _fallback(context)
            : Image.file(
                File(path),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _fallback(context),
              ),
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    return Center(
      child: Text(
        photoId.length <= 2 ? photoId : photoId.substring(photoId.length - 2),
        style: TextStyle(
          color: AppColorTokens.of(context).textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
