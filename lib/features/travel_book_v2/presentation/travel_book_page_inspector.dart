import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/travel_book_providers.dart';
import '../../../app/design/app_design.dart';
import '../../../core/database/app_database.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../application/travel_book_source_service.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_page_spec_editing.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_page_preview_card.dart';
import 'travel_book_v2_l10n.dart';
import '../../../core/widgets/app_dialog.dart';

Future<void> showTravelBookPageInspector({
  required BuildContext context,
  required WidgetRef ref,
  required String projectId,
  required TravelBookPage page,
  required TravelBookPageSpec spec,
  required TravelBookThemeId themeId,
  required String localeTag,
  required List<SourceMemory> memories,
  required Map<String, List<SourcePhoto>> photosByMemory,
}) {
  return showAppModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColorTokens.of(context).surface,
    builder: (_) => TravelBookPageInspectorSheet(
      projectId: projectId,
      page: page,
      initialSpec: spec,
      themeId: themeId,
      localeTag: localeTag,
      memories: memories,
      photosByMemory: photosByMemory,
    ),
  );
}

class TravelBookPageInspectorSheet extends ConsumerStatefulWidget {
  final String projectId;
  final TravelBookPage page;
  final TravelBookPageSpec initialSpec;
  final TravelBookThemeId themeId;
  final String localeTag;
  final List<SourceMemory> memories;
  final Map<String, List<SourcePhoto>> photosByMemory;

  const TravelBookPageInspectorSheet({
    super.key,
    required this.projectId,
    required this.page,
    required this.initialSpec,
    required this.themeId,
    required this.localeTag,
    required this.memories,
    required this.photosByMemory,
  });

  @override
  ConsumerState<TravelBookPageInspectorSheet> createState() =>
      _TravelBookPageInspectorSheetState();
}

class _TravelBookPageInspectorSheetState
    extends ConsumerState<TravelBookPageInspectorSheet> {
  late TravelBookPageSpec _spec;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _spec = widget.initialSpec;
  }

  TravelBookThemePack get _theme => getThemePack(widget.themeId);

  List<_PhotoChoice> get _photoChoices {
    final result = <_PhotoChoice>[];
    final memoryId = widget.page.memoryId;
    for (final memory in widget.memories) {
      // Adaptive Memory pages own photos from exactly one Memory. Allowing a
      // generic page inspector to inject media from another Memory bypassed
      // the composition/editor ownership contract and could make regeneration
      // duplicate or misattribute photos. Structural/manual pages keep the
      // broader picker behavior.
      if (memoryId != null && memory.id != memoryId) continue;
      final photos = widget.photosByMemory[memory.id] ?? const <SourcePhoto>[];
      for (final photo in photos) {
        result.add(_PhotoChoice(memory: memory, photo: photo));
      }
    }
    return result;
  }

  Future<void> _persistSpec(TravelBookPageSpec nextSpec) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(travelBookProjectServiceProvider)
          .savePageSpec(
            pageId: widget.page.id,
            spec: nextSpec,
            memoryId: widget.page.memoryId,
          );
      if (!mounted) return;
      setState(() => _spec = nextSpec);
    } catch (error) {
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.travelBookSaveChangesFailed,
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _editText(TextBlock block) async {
    final controller = TextEditingController(text: block.displayValue);
    try {
      final result = await showAppDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColorTokens.of(context).surface,
          title: Text(
            context.l10n.travelBookEditFieldTitle(
              context.l10n.travelBookFieldName(block.field),
            ),
            style: TextStyle(color: AppColorTokens.of(context).textPrimary),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLines: block.field == 'note' || block.field == 'quote' ? 6 : 2,
            style: TextStyle(color: AppColorTokens.of(context).textPrimary),
            decoration: InputDecoration(hintText: block.generatedValue),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop(controller.text.trim()),
              child: Text(context.l10n.commonSave),
            ),
          ],
        ),
      );
      if (!mounted || result == null) return;
      await _persistSpec(
        withTravelBookTextOverride(_spec, field: block.field, value: result),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _resetText(TextBlock block) async {
    await _persistSpec(resetTravelBookTextOverride(_spec, field: block.field));
  }

  Future<void> _pickPhoto(int slot) async {
    final currentPhotos = travelBookPhotoBlocks(_spec);
    String? currentAtSlot;
    for (final photo in currentPhotos) {
      if (photo.slot == slot) {
        currentAtSlot = photo.photoId;
        break;
      }
    }
    final usedElsewhere = <String>{
      for (final photo in currentPhotos)
        if (photo.slot != slot) photo.photoId,
    };
    final choices = <_PhotoChoice>[
      for (final choice in _photoChoices)
        if (!usedElsewhere.contains(choice.photo.id) ||
            choice.photo.id == currentAtSlot)
          choice,
    ];
    final choice = await showAppModalBottomSheet<_PhotoChoice>(
      context: context,
      backgroundColor: AppColorTokens.of(context).surface,
      builder: (context) => _PhotoPickerSheet(choices: choices),
    );
    if (!mounted || choice == null) return;

    final metrics = await ref
        .read(travelBookPhotoMetricsServiceProvider)
        .ensureMetrics([
          (
            photoId: choice.photo.id,
            localPath: choice.photo.localPath,
            thumbnailPath: choice.photo.thumbnailPath,
          ),
        ]);
    final resolved = metrics[choice.photo.id];
    if (resolved == null) return;

    await _persistSpec(
      withTravelBookPhotoOverride(
        _spec,
        slot: slot,
        photo: TravelBookReplacementPhoto(
          photoId: choice.photo.id,
          localPath: choice.photo.localPath,
          thumbnailPath: choice.photo.thumbnailPath,
          width: resolved.width,
          height: resolved.height,
        ),
      ),
    );
  }

  Future<void> _deletePage() async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColorTokens.of(context).surface,
        title: Text(
          context.l10n.travelBookRemovePageTitle,
          style: TextStyle(color: AppColorTokens.of(context).textPrimary),
        ),
        content: Text(
          context.l10n.travelBookRemovePageSubtitle,
          style: TextStyle(color: AppColorTokens.of(context).textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColorTokens.of(context).error,
            ),
            child: Text(context.l10n.commonRemove),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref
          .read(travelBookProjectServiceProvider)
          .deletePage(widget.page.id);
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.saved,
        title: context.l10n.travelBookPageRemoved,
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.commonSomethingWentWrong,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Brand marks are generated book furniture, not page content. Exposing
    // their schema keys (brandPrimary/brandSecondary/branding) made the
    // inspector look like a database editor and allowed accidental damage to
    // the book identity.
    final textBlocks = travelBookTextBlocks(_spec)
        .where((block) => !_generatedBrandFields.contains(block.field))
        .toList(growable: false);
    final currentPhotos = travelBookPhotoBlocks(_spec);
    final preferredSlots = travelBookPreferredPhotoSlots(
      _spec.templateId,
      currentPhotoCount: currentPhotos.length,
    );
    final slotCount = preferredSlots == 0
        ? currentPhotos.length
        : preferredSlots > currentPhotos.length
        ? preferredSlots
        : currentPhotos.length;
    final currentBySlot = {
      for (final photo in currentPhotos) photo.slot: photo,
    };
    // Generated pages are projections of EditorState and would return on the
    // next regeneration. Only independent manual pages can be deleted here.
    final canDelete = widget.page.isManual && !_spec.pageKind.isStructural;

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.92,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.travelBookPageInspectorTitle,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: AppColorTokens.of(context).textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                      if (_busy)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AnimatedSectionReveal(
                    child: TravelBookPagePreviewCard(
                      spec: _spec,
                      theme: _theme,
                      localeTag: widget.localeTag,
                      bookStyle: true,
                      aspectRatio: 297 / 210,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (slotCount > 0) ...[
                    _SectionHeader(title: l10n.travelBookPhotosSectionTitle),
                    for (var slot = 0; slot < slotCount; slot++) ...[
                      _PhotoSlotTile(
                        slot: slot,
                        photo: currentBySlot[slot],
                        onTap: _busy ? null : () => _pickPhoto(slot),
                      ),
                      if (slot < slotCount - 1) const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 20),
                  ],
                  if (textBlocks.isNotEmpty) ...[
                    _SectionHeader(title: l10n.travelBookTextSectionTitle),
                    for (var index = 0; index < textBlocks.length; index++) ...[
                      _TextBlockTile(
                        block: textBlocks[index],
                        onEdit: _busy
                            ? null
                            : () => _editText(textBlocks[index]),
                        onReset: _busy || textBlocks[index].userOverride == null
                            ? null
                            : () => _resetText(textBlocks[index]),
                      ),
                      if (index < textBlocks.length - 1)
                        const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 20),
                  ],
                  if (canDelete)
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _deletePage,
                      icon: const Icon(Icons.delete_outline),
                      label: Text(l10n.travelBookRemovePage),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColorTokens.of(context).error,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _generatedBrandFields = <String>{
  'brandPrimary',
  'brandSecondary',
  'branding',
};

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: TextStyle(
          color: AppColorTokens.of(context).textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PhotoSlotTile extends StatelessWidget {
  final int slot;
  final PhotoBlock? photo;
  final VoidCallback? onTap;

  const _PhotoSlotTile({
    required this.slot,
    required this.photo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final path = photo?.thumbnailPath ?? photo?.localPath;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColorTokens.of(context).surfaceSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColorTokens.of(context).outlineStrong),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 64,
                height: 64,
                child: path != null && path.trim().isNotEmpty
                    ? Image.file(
                        File(path),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            ColoredBox(
                              color: AppColorTokens.of(context).surface,
                              child: Icon(Icons.broken_image_outlined),
                            ),
                      )
                    : ColoredBox(
                        color: AppColorTokens.of(context).surface,
                        child: Icon(Icons.add_photo_alternate_outlined),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.travelBookPhotoSlotLabel(slot + 1),
                    style: TextStyle(
                      color: AppColorTokens.of(context).textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    photo == null
                        ? l10n.travelBookTapChoosePhoto
                        : photo!.source == 'user'
                        ? l10n.travelBookUserSelectedPhoto
                        : l10n.travelBookGeneratedPhoto,
                    style: TextStyle(
                      color: AppColorTokens.of(context).textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColorTokens.of(context).textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _TextBlockTile extends StatelessWidget {
  final TextBlock block;
  final VoidCallback? onEdit;
  final VoidCallback? onReset;

  const _TextBlockTile({
    required this.block,
    required this.onEdit,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColorTokens.of(context).surfaceSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColorTokens.of(context).outlineStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.travelBookFieldName(block.field),
                  style: TextStyle(
                    color: AppColorTokens.of(context).textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (block.userOverride != null)
                TextButton(
                  onPressed: onReset,
                  child: Text(l10n.travelBookReset),
                ),
              FilledButton.tonal(
                onPressed: onEdit,
                child: Text(l10n.commonEdit),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            block.displayValue,
            style: TextStyle(
              color: AppColorTokens.of(context).textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoChoice {
  final SourceMemory memory;
  final SourcePhoto photo;

  const _PhotoChoice({required this.memory, required this.photo});
}

class _PhotoPickerSheet extends StatelessWidget {
  final List<_PhotoChoice> choices;

  const _PhotoPickerSheet({required this.choices});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.travelBookChoosePhoto,
                      style: TextStyle(
                        color: AppColorTokens.of(context).textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: choices.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final choice = choices[index];
                  final path =
                      choice.photo.thumbnailPath ?? choice.photo.localPath;
                  return InkWell(
                    onTap: () => Navigator.of(context).pop(choice),
                    borderRadius: BorderRadius.circular(18),
                    child: Ink(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColorTokens.of(context).surfaceSoft,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColorTokens.of(context).outlineStrong,
                        ),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 72,
                              height: 72,
                              child: Image.file(
                                File(path),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    ColoredBox(
                                      color: AppColorTokens.of(context).surface,
                                      child: Icon(Icons.broken_image_outlined),
                                    ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  choice.memory.displayTitle,
                                  style: TextStyle(
                                    color: AppColorTokens.of(
                                      context,
                                    ).textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  choice.memory.locationLabel.isEmpty
                                      ? choice.photo.id
                                      : choice.memory.locationLabel,
                                  style: TextStyle(
                                    color: AppColorTokens.of(
                                      context,
                                    ).textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
