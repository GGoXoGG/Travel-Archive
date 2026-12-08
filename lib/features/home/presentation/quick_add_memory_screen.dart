import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/design/app_design.dart';
import '../../../app/providers/operations_providers.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../core/models/memory_photo_input.dart';
import '../../../core/services/memory_creation_service.dart';
import '../../../core/utils/status_propagation_l10n.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../memory/application/memory_create_title_resolver.dart';
import '../../memory/presentation/add_memory_screen.dart';
import '../../memory/presentation/create_flow_ui.dart';

/// Capture-first memory composer.
///
/// Location and time are already known when this route opens. Note, photos and
/// supporting metadata are optional; an untouched form can still record that
/// place as a memory.
class QuickAddMemoryScreen extends ConsumerStatefulWidget {
  final String? poiId;
  final MemoryGeoContext? geoContext;
  final String? poiName;
  final String? placeName;
  final DateTime? initialDate;

  const QuickAddMemoryScreen({
    super.key,
    this.poiId,
    this.geoContext,
    this.poiName,
    this.placeName,
    this.initialDate,
  });

  @override
  ConsumerState<QuickAddMemoryScreen> createState() =>
      _QuickAddMemoryScreenState();
}

class _QuickAddMemoryScreenState extends ConsumerState<QuickAddMemoryScreen> {
  final _noteController = TextEditingController();
  final _noteFocusNode = FocusNode(debugLabel: 'quick-memory-note');
  final _selectedPhotos = <File>[];
  late final DateTime _entryDate;
  Timer? _draftSaveDebounce;
  Future<void> _draftWriteQueue = Future<void>.value();
  int _draftWriteGeneration = 0;
  bool _saving = false;
  bool _allowPop = false;
  bool _exitPromptOpen = false;

  @override
  void initState() {
    super.initState();
    _entryDate = widget.initialDate ?? DateTime.now();
    _noteController.addListener(_handleContentChanged);
  }

  @override
  void dispose() {
    _draftSaveDebounce?.cancel();
    _noteController.removeListener(_handleContentChanged);
    _noteController.dispose();
    _noteFocusNode.dispose();
    super.dispose();
  }

  String get _autoTitle {
    return resolveMemoryCreateTitle(
      poiName: widget.poiName,
      placeName: widget.placeName,
      snapshotName: widget.geoContext?.snapshotName,
      fallbackTitle: context.l10n.quickAddDefaultTitle,
    );
  }

  bool get _hasContent =>
      _noteController.text.trim().isNotEmpty || _selectedPhotos.isNotEmpty;

  List<MemoryPhotoInput> get _photoInputs => _selectedPhotos
      .map(
        (photo) => MemoryPhotoInput.file(
          photo.path,
          takenAt: _entryDate.millisecondsSinceEpoch,
        ),
      )
      .toList(growable: false);

  void _handleContentChanged() {
    if (mounted) setState(() {});
    _scheduleDraftSave();
  }

  Future<void> _pickPhotos() async {
    final images = await ImagePicker().pickMultiImage(imageQuality: 85);
    if (images.isEmpty || !mounted) return;
    setState(() {
      final existingPaths = _selectedPhotos.map((photo) => photo.path).toSet();
      for (final image in images) {
        if (existingPaths.add(image.path)) {
          _selectedPhotos.add(File(image.path));
        }
      }
    });
    _scheduleDraftSave();
  }

  Future<void> _takePhoto() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (image == null || !mounted) return;
    setState(() => _selectedPhotos.add(File(image.path)));
    _scheduleDraftSave();
  }

  void _removePhoto(int index) {
    setState(() => _selectedPhotos.removeAt(index));
    _scheduleDraftSave();
  }

  void _scheduleDraftSave() {
    if (_saving) return;
    _draftSaveDebounce?.cancel();
    final generation = ++_draftWriteGeneration;
    _draftSaveDebounce = Timer(const Duration(milliseconds: 450), () {
      _draftWriteQueue = _draftWriteQueue
          .then((_) async {
            if (!mounted || generation != _draftWriteGeneration) return;
            await _persistDraft();
          })
          .catchError((Object error, StackTrace stack) {
            debugPrint('QuickAddMemory draft error: $error\n$stack');
          });
    });
  }

  Future<void> _cancelAndDrainDraftWrites() async {
    _draftSaveDebounce?.cancel();
    _draftWriteGeneration++;
    await _draftWriteQueue;
  }

  Future<bool> _persistDraft() async {
    if (!_hasContent) {
      await ref.read(memoryDraftServiceProvider).clearDraft();
      await ref.read(sessionServiceProvider).updateDraftMemoryFlag(false);
      return true;
    }
    final geoContext = widget.geoContext;
    final saved = await ref
        .read(memoryDraftServiceProvider)
        .saveDraft(
          poiId: widget.poiId,
          placeId: geoContext?.destinationStableId,
          countryId: geoContext?.countryIso2,
          title: _autoTitle,
          note: _noteController.text.trim().isEmpty
              ? null
              : _noteController.text.trim(),
          entryDateTime: _entryDate.millisecondsSinceEpoch,
          photoInputs: _photoInputs,
        );
    if (saved) {
      await ref.read(sessionServiceProvider).updateDraftMemoryFlag(true);
    }
    return saved;
  }

  Future<void> _requestExit() async {
    if (_saving || _exitPromptOpen) return;
    _noteFocusNode.unfocus();
    if (!_hasContent) {
      _finishPop(false);
      return;
    }

    _exitPromptOpen = true;
    var completingExit = false;
    try {
      final action = await showAppModalBottomSheet<_QuickExitAction>(
        context: context,
        useSafeArea: true,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (sheetContext) {
          final colors = AppColorTokens.of(sheetContext);
          final l10n = sheetContext.l10n;
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.addMemoryUnsavedTitle,
                  style: AppTypography.sectionTitle(colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.addMemoryUnsavedBody,
                  style: AppTypography.body(colors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.md),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.edit_note_rounded, color: colors.planned),
                  title: Text(l10n.addMemoryKeepDraft),
                  onTap: () => Navigator.of(
                    sheetContext,
                  ).pop(_QuickExitAction.keepDraft),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: colors.error,
                  ),
                  title: Text(
                    l10n.addMemoryDiscardChanges,
                    style: TextStyle(color: colors.error),
                  ),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(_QuickExitAction.discard),
                ),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(l10n.commonCancel),
                  ),
                ),
              ],
            ),
          );
        },
      );
      if (!mounted || action == null) return;
      await _cancelAndDrainDraftWrites();
      if (!mounted) return;
      if (action == _QuickExitAction.keepDraft) {
        final saved = await _persistDraft();
        if (!saved) throw StateError('Quick memory draft could not be saved.');
      } else {
        await ref.read(memoryDraftServiceProvider).clearDraft();
        await ref.read(sessionServiceProvider).updateDraftMemoryFlag(false);
      }
      if (!mounted) return;
      completingExit = true;
      _finishPop(false);
    } catch (error, stack) {
      debugPrint('QuickAddMemory exit error: $error\n$stack');
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.commonSomethingWentWrong,
      );
    } finally {
      if (mounted && !completingExit) _exitPromptOpen = false;
    }
  }

  Future<void> _openDetails() async {
    if (_saving) return;
    _noteFocusNode.unfocus();
    await _cancelAndDrainDraftWrites();
    if (_hasContent) await _persistDraft();
    if (!mounted) return;

    final args = AddMemoryScreenArgs(
      initialPhotos: _photoInputs,
      prefillDate: _entryDate,
      prefillNote: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      prefillPoiName: widget.poiName,
      prefillPlaceName: widget.placeName ?? widget.geoContext?.snapshotName,
      geoContext: widget.geoContext,
    );
    final poiId = widget.poiId?.trim() ?? '';
    final destinationId = widget.geoContext?.destinationStableId.trim() ?? '';
    if (poiId.isEmpty && destinationId.isEmpty) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.blocked,
        title: context.l10n.quickMemorySheetSelectLocationFirst,
      );
      return;
    }
    final route = poiId.isNotEmpty
        ? '/poi/${Uri.encodeComponent(poiId)}/memory/new'
        : '/destination/${Uri.encodeComponent(destinationId)}/memory/new';
    final result = await context.push<bool>(route, extra: args);
    if (!mounted) return;
    _finishPop(result == true);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _cancelAndDrainDraftWrites();
      if (!mounted) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      final creation = await ref
          .read(memoryCreationServiceProvider)
          .createMemory(
            MemoryCreationRequest(
              poiId: widget.poiId,
              geoContext: widget.geoContext,
              title: _autoTitle,
              note: _noteController.text.trim().isEmpty
                  ? null
                  : _noteController.text.trim(),
              entryDateTime: _entryDate.millisecondsSinceEpoch,
              photos: _selectedPhotos
                  .map(
                    (photo) => MemoryCreationPhotoInput(
                      sourcePath: photo.path,
                      createdAt: now,
                    ),
                  )
                  .toList(growable: false),
              clearDraftOnSuccess: true,
            ),
          );
      await ref.read(sessionServiceProvider).updateDraftMemoryFlag(false);
      if (!mounted) return;
      final duplicateCount = creation.skippedDuplicatePhotoCount;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.memoryAdded,
        title:
            creation.propagationResult.localizedMessage(context.l10n) ??
            context.l10n.quickAddSaved,
        detail: duplicateCount == 0
            ? null
            : context.l10n.addMemoryDuplicatePhotosSkipped(duplicateCount),
      );
      _finishPop(true);
    } catch (error, stack) {
      debugPrint('QuickAddMemory save error: $error\n$stack');
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.commonSomethingWentWrong,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _finishPop([Object? result]) {
    if (!mounted) return;
    setState(() {
      _allowPop = true;
      _exitPromptOpen = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pop(result);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final keyboardBottom = MediaQuery.viewInsetsOf(context).bottom;

    return PopScope(
      canPop: _allowPop || (!_hasContent && !_saving),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestExit());
      },
      child: Scaffold(
        backgroundColor: colors.appBackground,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Column(
            children: [
              CreateFlowHeader(
                title: l10n.addMemoryTitle,
                leading: EditorialIconButton(
                  icon: Icons.close_rounded,
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: _requestExit,
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.xxl,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppSpacing.maxContentWidth,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _QuickContextCard(
                            title: widget.poiName ?? _autoTitle,
                            placeName:
                                widget.placeName ??
                                widget.geoContext?.snapshotName,
                            date: _entryDate,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _QuickComposer(
                            controller: _noteController,
                            focusNode: _noteFocusNode,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _CaptureDock(
                            onCamera: _takePhoto,
                            onPhotos: _pickPhotos,
                          ),
                          if (_selectedPhotos.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.sm),
                            _PhotoStrip(
                              photos: _selectedPhotos,
                              onRemove: _removePhoto,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: AnimatedPadding(
          duration: AppMotion.medium,
          curve: AppMotion.componentCurve,
          padding: EdgeInsets.only(bottom: keyboardBottom),
          child: CreateFlowStickyActionBar(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final details = EditorialSecondaryButton(
                  key: const ValueKey('quick-memory-add-details'),
                  label: l10n.quickAddAddDetails,
                  icon: Icons.tune_rounded,
                  onPressed: _saving ? null : _openDetails,
                  expand: true,
                );
                final save = EditorialPrimaryButton(
                  key: const ValueKey('quick-memory-save'),
                  label: _saving ? l10n.quickAddSaving : l10n.commonSave,
                  icon: Icons.check_rounded,
                  onPressed: _saving ? null : _save,
                  isLoading: _saving,
                  expand: true,
                );
                if (constraints.maxWidth < 340) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      save,
                      const SizedBox(height: AppSpacing.xs),
                      details,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(flex: 5, child: details),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(flex: 6, child: save),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

enum _QuickExitAction { keepDraft, discard }

class _QuickContextCard extends StatelessWidget {
  final String title;
  final String? placeName;
  final DateTime date;

  const _QuickContextCard({
    required this.title,
    required this.placeName,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final dateLabel = MaterialLocalizations.of(context).formatMediumDate(date);
    final secondary = [
      if (placeName?.trim().isNotEmpty == true && placeName != title)
        placeName!.trim(),
      dateLabel,
    ].join(' · ');

    return Semantics(
      container: true,
      label: '$title, $secondary',
      child: Container(
        key: const ValueKey('quick-memory-context'),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: AppRadius.borderCard,
          border: Border.all(color: colors.outlineSoft),
        ),
        child: Row(
          children: [
            CreateFlowIconBadge(
              icon: Icons.place_rounded,
              color: colors.visited,
              size: 42,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardTitle(colors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    secondary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall(colors.textSecondary),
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

class _QuickComposer extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;

  const _QuickComposer({required this.controller, required this.focusNode});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      key: const ValueKey('quick-memory-composer'),
      constraints: const BoxConstraints(minHeight: 176),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceSoft.withValues(alpha: 0.58),
        borderRadius: AppRadius.borderHero,
        border: Border.all(color: colors.outlineSoft),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        minLines: 5,
        maxLines: 9,
        textCapitalization: TextCapitalization.sentences,
        style: AppTypography.body(colors.textPrimary),
        decoration: InputDecoration.collapsed(
          hintText: context.l10n.quickAddNoteHint,
          hintStyle: AppTypography.body(colors.textMuted),
        ),
      ),
    );
  }
}

class _CaptureDock extends StatelessWidget {
  final VoidCallback onCamera;
  final VoidCallback onPhotos;

  const _CaptureDock({required this.onCamera, required this.onPhotos});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      key: const ValueKey('quick-memory-capture-dock'),
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: AppRadius.borderCard,
        border: Border.all(color: colors.outlineSoft),
      ),
      child: Row(
        children: [
          Expanded(
            child: _CaptureAction(
              icon: Icons.photo_camera_rounded,
              label: context.l10n.quickAddTakePhoto,
              color: colors.accentWarm,
              onTap: onCamera,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _CaptureAction(
              icon: Icons.photo_library_rounded,
              label: context.l10n.addMemoryPhotos,
              color: colors.planned,
              onTap: onPhotos,
            ),
          ),
        ],
      ),
    );
  }
}

class _CaptureAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _CaptureAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return PressableScale(
      pressedScale: 0.98,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.borderCompactSurface,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTypography.buttonLabel(colors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  final List<File> photos;
  final ValueChanged<int> onRemove;

  const _PhotoStrip({required this.photos, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return SizedBox(
      height: 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (context, index) {
          return Stack(
            key: ValueKey('quick-memory-photo-$index'),
            children: [
              ClipRRect(
                borderRadius: AppRadius.borderLg,
                child: Image.file(
                  photos[index],
                  width: 108,
                  height: 108,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 108,
                    height: 108,
                    color: colors.surfaceSoft,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.broken_image_rounded,
                      color: colors.error,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: Semantics(
                  button: true,
                  label: context.l10n.quickAddRemovePhoto,
                  excludeSemantics: true,
                  child: SizedBox.square(
                    dimension: 48,
                    child: IconButton(
                      tooltip: context.l10n.quickAddRemovePhoto,
                      onPressed: () => onRemove(index),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.72),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
