import '../../../../core/widgets/app_aspect_media.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/design/app_design.dart';
import '../../../../app/providers/travel_book_providers.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/widgets/app_modal_sheet.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../core/widgets/editorial_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/travel_book_memory_selection.dart';
import '../../application/travel_book_editor_state_service.dart';
import '../../application/travel_book_memory_composition_options_service.dart';
import '../../application/travel_book_render_service.dart';
import '../../application/travel_book_source_service.dart';
import '../../domain/travel_book_editor_state.dart';
import '../../domain/travel_book_page_spec.dart';
import '../../domain/travel_book_theme.dart';
import '../../domain/travel_book_types.dart';
import '../travel_book_page_preview_card.dart';
import '../travel_book_v2_l10n.dart';
import 'travel_book_book_settings_panel.dart';
import 'travel_book_editor_data.dart';
import 'travel_book_editor_diagnostics.dart';
import 'travel_book_editor_support.dart';
import 'travel_book_memory_pages_sheet.dart';
import 'travel_book_storyboard_sheet.dart';
import 'travel_book_studio_edit_sheets.dart';

enum TravelBookStudioLayoutMode { compact, compactLandscape, wide }

TravelBookStudioLayoutMode resolveTravelBookStudioLayoutMode(Size size) {
  final capabilities = AppAdaptiveCapabilities(
    AppWindowMetrics.fromMediaQuery(MediaQueryData(size: size)),
  );
  if (capabilities.isShortWindow && size.width > size.height) {
    return TravelBookStudioLayoutMode.compactLandscape;
  }
  if (capabilities.supportsGeneralTwoPane) {
    return TravelBookStudioLayoutMode.wide;
  }
  return TravelBookStudioLayoutMode.compact;
}

class TravelBookStudioBody extends ConsumerStatefulWidget {
  final String projectId;
  final TravelBookProject project;
  final List<TravelBookPage> pages;
  final AsyncValue<TravelBookEditorSourceData> sourceAsync;
  final bool regenerating;
  final bool exporting;
  final bool addingPage;
  final bool reordering;
  final String? regenerationNotice;
  final Future<void> Function() onBack;
  final Future<bool> Function() onGenerate;
  final Future<void> Function()? onExport;
  final Future<String?> Function() onAddPage;
  final Future<void> Function(int, int, List<TravelBookPage>) onReorder;
  final Future<void> Function(TravelBookPage page) onDuplicatePage;
  final Future<bool> Function(TravelBookPage page) onRemovePage;
  final VoidCallback? onUndo;
  final VoidCallback? onRedo;

  const TravelBookStudioBody({
    super.key,
    required this.projectId,
    required this.project,
    required this.pages,
    required this.sourceAsync,
    required this.regenerating,
    required this.exporting,
    required this.addingPage,
    required this.reordering,
    required this.regenerationNotice,
    required this.onBack,
    required this.onGenerate,
    required this.onExport,
    required this.onAddPage,
    required this.onReorder,
    required this.onDuplicatePage,
    required this.onRemovePage,
    required this.onUndo,
    required this.onRedo,
  });

  @override
  ConsumerState<TravelBookStudioBody> createState() =>
      _TravelBookStudioBodyState();
}

class _TravelBookStudioBodyState extends ConsumerState<TravelBookStudioBody> {
  static const _renderService = TravelBookRenderService();
  String? _selectedPageId;
  String? _selectedPhotoId;
  late PageController _pageController;
  final Object _photoSelectionTapGroup = Object();
  bool _localBusy = false;
  bool _lastUpdateFailed = false;
  String? _preferredPageId;
  final Set<String> _warmedPreviewMedia = <String>{};

  int get _selectedIndex {
    final index = widget.pages.indexWhere((page) => page.id == _selectedPageId);
    return index < 0 ? 0 : index;
  }

  @override
  void initState() {
    super.initState();
    _selectedPageId = widget.pages.isEmpty ? null : widget.pages.first.id;
    _pageController = PageController(initialPage: _selectedIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_warmPagesAround(_selectedIndex));
    });
  }

  @override
  void didUpdateWidget(covariant TravelBookStudioBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    final anchor = captureTravelBookPageSelection(
      oldWidget.pages,
      _selectedPageId,
      focusedPhotoId: _selectedPhotoId,
    );
    final resolved = resolveTravelBookPageSelection(
      widget.pages,
      anchor,
      preferredPageId: _preferredPageId,
    );
    if (resolved != _selectedPageId) {
      _selectedPageId = resolved;
      final focusedPhotoId = _selectedPhotoId;
      final resolvedPageIndex = widget.pages.indexWhere(
        (page) => page.id == resolved,
      );
      final focusFollowedToResolvedPage =
          focusedPhotoId != null &&
          resolvedPageIndex >= 0 &&
          travelBookPageContainsPhoto(
            widget.pages[resolvedPageIndex],
            focusedPhotoId,
          );
      if (!focusFollowedToResolvedPage) _selectedPhotoId = null;
    }
    if (_preferredPageId != null && resolved == _preferredPageId) {
      _preferredPageId = null;
    }
    if (widget.pages.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pageController.hasClients) return;
        final visible = (_pageController.page ?? 0).round();
        if (visible != _selectedIndex) {
          _pageController.jumpToPage(_selectedIndex);
        }
        unawaited(_warmPagesAround(_selectedIndex));
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _mutate(
    Future<void> Function() action, {
    bool propagateFailure = false,
    String operation = 'editor-mutation',
    String? diagnosticContext,
  }) async {
    if (_localBusy) {
      if (propagateFailure) {
        throw StateError('Travel Book update already in progress.');
      }
      return;
    }
    setState(() {
      _localBusy = true;
      _lastUpdateFailed = false;
    });
    logTravelBookEditorMutation(
      'start',
      projectId: widget.projectId,
      operation: operation,
      context: diagnosticContext,
    );
    try {
      await action();
      logTravelBookEditorMutation(
        'draft_saved',
        projectId: widget.projectId,
        operation: operation,
      );
      final generated = await widget.onGenerate();
      if (!generated) {
        throw StateError('Travel Book regeneration reported a failure.');
      }
      logTravelBookEditorMutation(
        'completed',
        projectId: widget.projectId,
        operation: operation,
        context: diagnosticContext,
      );
      if (!mounted) return;
      ref.invalidate(travelBookPolarstepsEditorStateProvider(widget.projectId));
    } catch (error, stackTrace) {
      logTravelBookEditorFailure(
        code: 'travel_book_editor_mutation_failed',
        marker: 'editor.mutation.failed',
        projectId: widget.projectId,
        operation: operation,
        error: error,
        stackTrace: stackTrace,
        context: diagnosticContext,
      );
      if (!mounted) return;
      setState(() => _lastUpdateFailed = true);
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.travelBookSaveChangesFailed,
      );
      if (propagateFailure) {
        Error.throwWithStackTrace(error, stackTrace);
      }
    } finally {
      if (mounted) setState(() => _localBusy = false);
    }
  }

  void _selectPage(String pageId, {bool animate = true}) {
    final index = widget.pages.indexWhere((page) => page.id == pageId);
    if (index < 0) return;
    setState(() {
      _selectedPageId = pageId;
      _selectedPhotoId = null;
    });
    if (!_pageController.hasClients) return;
    unawaited(_warmPagesAround(index));
    if (!animate || MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(index);
    } else {
      unawaited(
        _pageController.animateToPage(
          index,
          duration: AppMotion.standard,
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  void _handlePageChanged(int index) {
    setState(() {
      _selectedPageId = widget.pages[index].id;
      _selectedPhotoId = null;
    });
    unawaited(_warmPagesAround(index));
  }

  Future<void> _warmPagesAround(int centerIndex) async {
    if (!mounted || widget.pages.isEmpty) return;
    final first = (centerIndex - 1).clamp(0, widget.pages.length - 1);
    final last = (centerIndex + 1).clamp(0, widget.pages.length - 1);
    final futures = <Future<void>>[];
    for (var index = first; index <= last; index++) {
      final spec = TravelBookPageSpec.fromJsonString(
        widget.pages[index].specJson,
      );
      for (final photo in _photosInSpec(spec)) {
        final original = photo.localPath.trim();
        final preview = photo.thumbnailPath?.trim().isNotEmpty == true
            ? photo.thumbnailPath!.trim()
            : original;
        if (preview.isNotEmpty &&
            _warmedPreviewMedia.add('canvas:$preview@1440')) {
          futures.add(
            _renderService
                .warmPreviewPhoto(preview, photoDecodeWidth: 1440)
                .catchError((_) {}),
          );
        }
        if (preview.isNotEmpty &&
            _warmedPreviewMedia.add('widget:$preview@1440')) {
          futures.add(_warmPageImageProvider(preview));
        }
      }
    }
    await Future.wait(futures);
  }

  Iterable<PhotoBlock> _photosInSpec(TravelBookPageSpec spec) sync* {
    for (final block in spec.blocks) {
      if (block is PhotoBlock) {
        yield block;
      } else if (block is PhotoGridBlock) {
        yield* block.photos;
      }
    }
  }

  Future<void> _warmPageImageProvider(String path) async {
    if (!mounted) return;
    try {
      await precacheImage(
        ResizeImage.resizeIfNeeded(1440, null, FileImage(File(path))),
        context,
      );
    } catch (_) {
      // Missing media still follows the renderer's normal error path.
    }
  }

  Future<void> _openOrganizer(
    TravelBookEditorState state,
    TravelBookThemePack theme,
  ) async {
    final selected = await showTravelBookOrganizer(
      context: context,
      pages: widget.pages,
      state: state,
      theme: theme,
      diagnosticProjectId: widget.projectId,
      localeTag: widget.project.localeTag,
      selectedPageId: _selectedPageId,
      onReorderMemories: _reorderMemoriesFromOrganizer,
      onRemoveMemory: (memoryId) => _removeMemoryFromBook(state, memoryId),
      onReloadPages: () =>
          ref.read(travelBookProjectServiceProvider).getPages(widget.projectId),
      onReloadState: () => ref
          .read(travelBookProjectServiceProvider)
          .getEditorState(widget.projectId),
      onReorderPage: widget.onReorder,
      onAddPage: widget.onAddPage,
      onDuplicatePage: widget.onDuplicatePage,
      onRemovePage: widget.onRemovePage,
    );
    if (mounted && selected != null) {
      _preferredPageId = selected;
      _selectPage(selected, animate: false);
    }
  }

  Future<void> _reorderMemoriesFromOrganizer(List<String> ids) async {
    final state = await ref
        .read(travelBookProjectServiceProvider)
        .getEditorState(widget.projectId);
    final completeOrder = completeTravelBookMemoryOrderForPersistence(
      state: state,
      includedMemoryIdsInOrder: ids,
    );
    logTravelBookEditorMutation(
      'start',
      projectId: widget.projectId,
      operation: 'reorder-memories',
      context: 'visibleMemoryCount=${ids.length}',
    );
    try {
      await ref
          .read(travelBookProjectServiceProvider)
          .reorderMemorySteps(widget.projectId, completeOrder);
      logTravelBookEditorMutation(
        'draft_saved',
        projectId: widget.projectId,
        operation: 'reorder-memories',
      );
      final generated = await widget.onGenerate();
      if (!generated) {
        throw StateError('Travel Book regeneration reported a failure.');
      }
      logTravelBookEditorMutation(
        'completed',
        projectId: widget.projectId,
        operation: 'reorder-memories',
        context: 'visibleMemoryCount=${ids.length}',
      );
      if (mounted) {
        ref.invalidate(
          travelBookPolarstepsEditorStateProvider(widget.projectId),
        );
      }
    } catch (error, stackTrace) {
      logTravelBookEditorFailure(
        code: 'travel_book_editor_mutation_failed',
        marker: 'editor.mutation.failed',
        projectId: widget.projectId,
        operation: 'reorder-memories',
        error: error,
        stackTrace: stackTrace,
        context: 'visibleMemoryCount=${ids.length}',
      );
      if (mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: context.l10n.travelBookSaveChangesFailed,
        );
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> _removeMemoryFromBook(
    TravelBookEditorState state,
    String memoryId,
  ) async {
    if (_localBusy) throw StateError('Travel Book update already in progress.');
    final included = state.steps.where((step) => step.included).toList();
    if (included.length <= 1) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.travelBookEditorKeepOneMemory,
      );
      throw StateError('A travel book must keep at least one memory.');
    }
    final service = ref.read(travelBookProjectServiceProvider);
    setState(() {
      _localBusy = true;
      _lastUpdateFailed = false;
    });
    try {
      await service.toggleStepIncluded(
        widget.projectId,
        memoryId: memoryId,
        included: false,
      );
      await service.regenerateProject(widget.projectId);
      ref.invalidate(travelBookPolarstepsEditorStateProvider(widget.projectId));
      ref.invalidate(travelBookEditorPagesProvider(widget.projectId));
    } catch (error, stackTrace) {
      logTravelBookEditorFailure(
        code: 'travel_book_memory_remove_failed',
        marker: 'memory.remove.failed',
        projectId: widget.projectId,
        operation: 'remove-memory',
        error: error,
        stackTrace: stackTrace,
        context: 'memory=$memoryId',
      );
      try {
        await service.toggleStepIncluded(
          widget.projectId,
          memoryId: memoryId,
          included: true,
        );
      } catch (rollbackError, rollbackStackTrace) {
        logTravelBookEditorFailure(
          code: 'travel_book_memory_remove_rollback_failed',
          marker: 'memory.remove.rollback_failed',
          projectId: widget.projectId,
          operation: 'remove-memory-rollback',
          error: rollbackError,
          stackTrace: rollbackStackTrace,
          context: 'memory=$memoryId',
        );
        // Preserve the original failure; the editor remains visibly stale and
        // offers retry instead of claiming the removal succeeded.
      }
      if (mounted) {
        setState(() => _lastUpdateFailed = true);
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: context.l10n.travelBookSaveChangesFailed,
        );
      }
      rethrow;
    } finally {
      if (mounted) setState(() => _localBusy = false);
    }
  }

  Future<void> _chooseLayout(
    TravelBookEditorPageContext pageContext,
    List<SourcePhoto> photos,
  ) async {
    if (!pageContext.canChooseLayout) return;
    final service = ref.read(travelBookProjectServiceProvider);
    try {
      final result = await service.renderedPageLayoutOptions(
        widget.projectId,
        pageId: pageContext.page.id,
        expectedSpecJson: pageContext.page.specJson,
      );
      if (!mounted) return;
      final choice = await showTravelBookLayoutPicker(
        context: context,
        options: result.options,
        photos: photos,
        selectedPlanId: result.selectedPlanId,
      );
      if (!mounted ||
          choice == null ||
          choice.planId == result.selectedPlanId) {
        return;
      }
      await _mutate(
        () => service.setRenderedPageLayoutPlan(
          widget.projectId,
          pageId: pageContext.page.id,
          expectedSpecJson: pageContext.page.specJson,
          expectedRevision: result.revision,
          planId: choice.planId,
        ),
        operation: 'apply-page-layout',
        diagnosticContext: 'page=${pageContext.page.id} plan=${choice.planId}',
      );
    } catch (error, stackTrace) {
      logTravelBookEditorFailure(
        code: 'travel_book_layout_choices_failed',
        marker: 'editor.layout.failed',
        projectId: widget.projectId,
        operation: 'choose-page-layout',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: context.l10n.travelBookSaveChangesFailed,
        );
      }
    }
  }

  Future<void> _chooseComposition(
    TravelBookEditorStepState step,
    List<SourcePhoto> photos,
  ) async {
    final service = ref.read(travelBookProjectServiceProvider);
    final options = await service.compatibleMemoryCompositions(
      widget.projectId,
      memoryId: step.memoryId,
    );
    logTravelBookCompositionOptions(
      projectId: widget.projectId,
      memoryId: step.memoryId,
      selectedPhotoCount: resolveTravelBookSelectedPhotoIds(step).length,
      options: options,
    );
    if (!mounted) return;
    final choice = await showTravelBookCompositionPicker(
      context: context,
      title: step.title,
      options: options,
      photos: photos,
      selectedOptionId: travelBookActiveMemoryCompositionOptionId(
        step: step,
        options: options,
      ),
    );
    if (!mounted || choice == null || choice.matchesRenderedPages) return;
    final diagnostic =
        'memory=${step.memoryId} ${travelBookCompositionDiagnostic(choice)}';
    debugPrint(
      '[TravelBook][composition.apply] project=${widget.projectId} '
      '$diagnostic',
    );
    await _warmMemoryPreviewPhotos(photos);
    if (!mounted) return;
    await _mutate(
      () => service.applyMemoryComposition(
        widget.projectId,
        memoryId: step.memoryId,
        option: choice,
      ),
      operation: 'apply-memory-composition',
      diagnosticContext: diagnostic,
    );
  }

  Future<void> _warmMemoryPreviewPhotos(List<SourcePhoto> photos) async {
    await Future.wait<void>([
      for (final photo in photos.take(6))
        _renderService.warmPreviewPhoto(
          photo.localPath,
          photoDecodeWidth: 1440,
        ),
      for (final photo in photos.take(6)) _warmFilmstripPhoto(photo),
    ]);
  }

  Future<void> _warmFilmstripPhoto(SourcePhoto photo) async {
    if (!mounted) return;
    final path = photo.thumbnailPath?.trim().isNotEmpty == true
        ? photo.thumbnailPath!.trim()
        : photo.localPath;
    try {
      await precacheImage(
        ResizeImage.resizeIfNeeded(384, null, FileImage(File(path))),
        context,
      );
    } catch (_) {
      // Rendering keeps its normal missing-media error path; warming is only
      // a transition optimization and must never block a valid edit.
    }
  }

  Future<void> _editContent(
    TravelBookEditorPageContext pageContext,
    TravelBookEditorState state,
  ) async {
    if (pageContext.isCover) {
      final result = await showTravelBookCoverTextEditor(context, state.cover);
      if (!mounted || result == null) return;
      await _mutate(
        () => ref
            .read(travelBookProjectServiceProvider)
            .updateCoverConfig(widget.projectId, result),
        operation: 'edit-cover-content',
      );
      return;
    }
    if (pageContext.isEnding) {
      final result = await showTravelBookEndingEditor(context, state.settings);
      if (!mounted || result == null) return;
      await _mutate(
        () => ref
            .read(travelBookProjectServiceProvider)
            .updateBookSettings(widget.projectId, result),
        operation: 'edit-ending-content',
      );
      return;
    }
    final step = pageContext.step;
    if (pageContext.page.isManual || step == null) {
      await _editManualPage(pageContext);
      return;
    }
    final result = await showTravelBookMemoryTextEditor(context, step);
    if (!mounted || result == null) return;
    final service = ref.read(travelBookProjectServiceProvider);
    await _mutate(
      () async {
        final group = pageContext.photoGroup;
        if (group != null &&
            group.photoIds.length == 1 &&
            !group.hasLayoutOverride) {
          final currentPlanId =
              pageContext.spec.templateId ==
                  TravelBookTemplateId.memoryStoryOpener
              ? TravelBookCompatiblePhotoLayoutOption.singlePhotoStoryPlanId
              : TravelBookCompatiblePhotoLayoutOption.singlePhotoCardPlanId;
          await service.setPhotoGroupLayoutPlan(
            widget.projectId,
            memoryId: step.memoryId,
            groupId: group.id,
            planId: currentPlanId,
          );
        }
        await service.updateMemoryTitle(
          widget.projectId,
          memoryId: step.memoryId,
          title: result.title,
        );
        await service.updateMemoryDateLabel(
          widget.projectId,
          memoryId: step.memoryId,
          dateLabel: result.date,
        );
        await service.updateMemoryNote(
          widget.projectId,
          memoryId: step.memoryId,
          note: result.note,
        );
      },
      operation: 'edit-memory-content',
      diagnosticContext: 'memory=${step.memoryId}',
    );
  }

  Future<void> _editManualPage(TravelBookEditorPageContext pageContext) async {
    final textBlocks = [
      for (final block in pageContext.spec.blocks)
        if (block is TextBlock &&
            !(pageContext.spec.pageKind == TravelBookPageKind.quote &&
                block.field == 'title'))
          block,
    ];
    if (textBlocks.isEmpty) return;
    final values = await showAppModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColorTokens.of(context).surface,
      builder: (_) => TravelBookFocusedTextSheet(
        title: context.l10n.travelBookEditorContent,
        fields: [
          for (final block in textBlocks)
            TravelBookEditField(
              context.l10n.travelBookFieldName(block.field),
              block.displayValue,
              lines: block.field == 'note' || block.field == 'quote' ? 5 : 1,
            ),
        ],
        buildResult: (values) => values,
      ),
    );
    if (!mounted || values == null) return;
    var textIndex = 0;
    final spec = TravelBookPageSpec(
      pageKind: pageContext.spec.pageKind,
      templateId: pageContext.spec.templateId,
      layoutVariant: pageContext.spec.layoutVariant,
      blocks: [
        for (final block in pageContext.spec.blocks)
          // Editing a legacy text page also removes its invisible
          // "Remembered" title field.
          if (!(pageContext.spec.pageKind == TravelBookPageKind.quote &&
              block is TextBlock &&
              block.field == 'title'))
            block is TextBlock
                ? block.withUserOverride(values[textIndex++].trim())
                : block,
      ],
    );
    await _mutate(
      () => ref
          .read(travelBookProjectServiceProvider)
          .savePageSpec(
            pageId: pageContext.page.id,
            spec: spec,
            memoryId: pageContext.page.memoryId,
          ),
      operation: 'edit-manual-page-content',
      diagnosticContext: 'page=${pageContext.page.id}',
    );
  }

  Future<void> _chooseCoverPhoto(
    TravelBookEditorState state,
    TravelBookEditorSourceData source,
  ) async {
    final photos = source.photosByMemory.values
        .expand((items) => items)
        .toList();
    final id = await showTravelBookPhotoPicker(
      context,
      photos,
      selectedId: state.cover.coverPhotoId,
    );
    if (!mounted || id == null || id == state.cover.coverPhotoId) return;
    await _mutate(
      () => ref
          .read(travelBookProjectServiceProvider)
          .updateCoverConfig(
            widget.projectId,
            state.cover.copyWith(coverPhotoId: id),
          ),
      operation: 'change-cover-photo',
    );
  }

  Future<void> _chooseCoverBackground(TravelBookEditorState state) async {
    final choice = await showTravelBookBackgroundPicker(
      context,
      state.cover.backgroundColorHex,
      useBlurredPhoto: !state.cover.backgroundColorIsManual,
      pageBackgroundColorHex: state.settings.pageBackgroundColorHex,
    );
    if (!mounted ||
        choice == null ||
        (choice.hex == state.cover.backgroundColorHex &&
            choice.useBlurredPhoto == !state.cover.backgroundColorIsManual)) {
      return;
    }
    await _mutate(
      () => ref
          .read(travelBookProjectServiceProvider)
          .updateCoverConfig(
            widget.projectId,
            state.cover.copyWith(
              backgroundColorHex: choice.hex,
              backgroundColorIsManual: !choice.useBlurredPhoto,
            ),
          ),
      operation: 'change-cover-background',
    );
  }

  Future<void> _openAppearance(TravelBookEditorState state) async {
    await showAppModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColorTokens.of(context).surface,
      builder: (_) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .78,
        child: TravelBookBookSettingsPanel(
          project: widget.project,
          state: state,
          onSettingsChanged: (settings) {
            Navigator.of(context).pop();
            unawaited(
              _mutate(
                () => ref
                    .read(travelBookProjectServiceProvider)
                    .updateBookSettings(widget.projectId, settings),
                operation: 'change-book-settings',
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _movePhoto(
    TravelBookEditorPageContext pageContext,
    String photoId,
    TravelBookPhotoMove move,
  ) async {
    final step = pageContext.step;
    if (step == null) return;
    final plan = planTravelBookPhotoMove(
      step,
      photoId,
      move,
      renderedPhotoIds: pageContext.renderedPhotoIds,
      renderedPagePhotoIds: pageContext.renderedPagePhotoIds,
      renderedNarrativePlacement: pageContext.renderedNarrativePlacement,
      singlePhotoSharesNarrative: pageContext.singlePhotoSharesNarrative,
    );
    if (plan == null) return;
    await _mutate(
      () => ref
          .read(travelBookProjectServiceProvider)
          .replaceStepPhotoPlan(
            widget.projectId,
            memoryId: step.memoryId,
            pagePhotoIds: plan.pagePhotoIds,
            excludedPhotoIds: step.excludedPhotoIds,
            narrativePlacement: plan.narrativePlacement,
            clearHeroOverrides:
                move == TravelBookPhotoMove.earlier ||
                move == TravelBookPhotoMove.later,
          ),
      operation: 'move-photo',
      diagnosticContext:
          'memory=${step.memoryId} move=${move.name} groups=${plan.pagePhotoIds.map((g) => g.length).join('+')} narrative=${plan.narrativePlacement.name}',
    );
  }

  Future<void> _makePhotoHero(
    TravelBookEditorStepState step,
    TravelBookPhotoPageGroup group,
    String photoId,
  ) => _mutate(
    () => ref
        .read(travelBookProjectServiceProvider)
        .setPhotoGroupHero(
          widget.projectId,
          memoryId: step.memoryId,
          groupId: group.id,
          photoId: photoId,
        ),
    operation: 'set-photo-hero',
    diagnosticContext: 'memory=${step.memoryId} group=${group.id}',
  );

  Future<void> _excludePhoto(
    TravelBookEditorStepState step,
    String photoId,
  ) async {
    final groups = [
      for (final group in step.pageGroups)
        [
          for (final id in group.photoIds)
            if (id != photoId) id,
        ],
    ]..removeWhere((group) => group.isEmpty);
    await _mutate(
      () => ref
          .read(travelBookProjectServiceProvider)
          .replaceStepPhotoPlan(
            widget.projectId,
            memoryId: step.memoryId,
            pagePhotoIds: groups,
            excludedPhotoIds: {...step.excludedPhotoIds, photoId}.toList(),
          ),
      operation: 'exclude-photo',
      diagnosticContext: 'memory=${step.memoryId}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final stateAsync = ref.watch(
      travelBookPolarstepsEditorStateProvider(widget.projectId),
    );
    return stateAsync.when(
      loading: () => AppStateView(
        kind: AppStateKind.loading,
        title: context.l10n.commonLoading,
        message: context.l10n.travelBookLoadingSelectedMemories,
      ),
      error: (_, _) => AppStateView(
        kind: AppStateKind.error,
        title: context.l10n.commonSomethingWentWrong,
        message: context.l10n.commonTryAgainLater,
      ),
      data: (state) {
        final theme = travelBookEditorThemeForProject(
          widget.project,
          settings: state.settings,
        );
        final selectedPage = resolveTravelBookEditorSelectedPage(
          widget.pages,
          _selectedPageId,
        );
        final pageContext = selectedPage == null
            ? null
            : resolveTravelBookEditorPageContext(
                page: selectedPage,
                state: state,
                bookPages: widget.pages,
              );
        final source = widget.sourceAsync.asData?.value;
        final photos = pageContext?.step == null
            ? const <SourcePhoto>[]
            : source?.photosByMemory[pageContext!.step!.memoryId] ??
                  const <SourcePhoto>[];
        final busy = _localBusy || widget.regenerating;
        final photoActions = travelBookPhotoActionAvailability(
          pageContext?.step,
          _selectedPhotoId,
          heroAvailable: canTravelBookPhotoBecomeHero(
            pageContext,
            _selectedPhotoId,
          ),
          renderedPhotoIds: pageContext?.renderedPhotoIds,
          renderedPagePhotoIds: pageContext?.renderedPagePhotoIds,
          renderedNarrativePlacement: pageContext?.renderedNarrativePlacement,
          singlePhotoSharesNarrative:
              pageContext?.singlePhotoSharesNarrative ?? false,
        );
        return PopScope<void>(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(widget.onBack());
          },
          child: Scaffold(
            backgroundColor: colors.appBackground,
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final layoutMode = resolveTravelBookStudioLayoutMode(
                    constraints.biggest,
                  );
                  final wide = layoutMode == TravelBookStudioLayoutMode.wide;
                  final compactLandscape =
                      layoutMode == TravelBookStudioLayoutMode.compactLandscape;
                  final header = _StudioHeader(
                    title: state.cover.title,
                    busy: busy,
                    failed: _lastUpdateFailed,
                    stale:
                        widget.project.previewState !=
                            TravelBookPreviewState.ready.name ||
                        widget.project.draftRevision !=
                            widget.project.generatedRevision,
                    exporting: widget.exporting,
                    onBack: widget.onBack,
                    onUndo: widget.onUndo,
                    onRedo: widget.onRedo,
                    onShare: widget.pages.isEmpty ? null : widget.onExport,
                  );
                  final stage = _EditorStage(
                    pages: widget.pages,
                    selectedIndex: _selectedIndex,
                    controller: _pageController,
                    theme: theme,
                    localeTag: widget.project.localeTag,
                    photos: photos,
                    selectedPhotoId: _selectedPhotoId,
                    photoSelectionTapGroup: _photoSelectionTapGroup,
                    onPageChanged: _handlePageChanged,
                    onPhotoSelected: (id) => setState(
                      () =>
                          _selectedPhotoId = _selectedPhotoId == id ? null : id,
                    ),
                    compact: compactLandscape,
                  );
                  final filmstrip = _PageFilmstrip(
                    pages: widget.pages,
                    selectedPageId: _selectedPageId,
                    theme: theme,
                    localeTag: widget.project.localeTag,
                    vertical: wide || compactLandscape,
                    onSelected: _selectPage,
                    onOrganizer: () => _openOrganizer(state, theme),
                  );
                  final tools = TapRegion(
                    groupId: _photoSelectionTapGroup,
                    onTapOutside: (_) {
                      if (_selectedPhotoId != null) {
                        setState(() => _selectedPhotoId = null);
                      }
                    },
                    child: _ContextTools(
                      pageContext: pageContext,
                      selectedPhotoId: _selectedPhotoId,
                      busy: busy,
                      onContent: pageContext?.canEditContent != true
                          ? null
                          : () => _editContent(pageContext!, state),
                      onLayout: pageContext?.canChooseLayout == true
                          ? () => _chooseLayout(pageContext!, photos)
                          : null,
                      onArrange: pageContext?.canChoosePageDistribution != true
                          ? null
                          : () =>
                                _chooseComposition(pageContext!.step!, photos),
                      onCoverPhoto:
                          pageContext?.isCover == true && source != null
                          ? () => _chooseCoverPhoto(state, source)
                          : null,
                      onBackground: pageContext?.isCover == true
                          ? () => _chooseCoverBackground(state)
                          : null,
                      onAppearance: () => _openAppearance(state),
                      onEarlier: photoActions.earlier
                          ? () => _movePhoto(
                              pageContext!,
                              _selectedPhotoId!,
                              TravelBookPhotoMove.earlier,
                            )
                          : null,
                      onLater: photoActions.later
                          ? () => _movePhoto(
                              pageContext!,
                              _selectedPhotoId!,
                              TravelBookPhotoMove.later,
                            )
                          : null,
                      onPreviousPage: photoActions.previousPage
                          ? () => _movePhoto(
                              pageContext!,
                              _selectedPhotoId!,
                              TravelBookPhotoMove.previousPage,
                            )
                          : null,
                      onNextPage: photoActions.nextPage
                          ? () => _movePhoto(
                              pageContext!,
                              _selectedPhotoId!,
                              TravelBookPhotoMove.nextPage,
                            )
                          : null,
                      onNewPage: photoActions.newPage
                          ? () => _movePhoto(
                              pageContext!,
                              _selectedPhotoId!,
                              TravelBookPhotoMove.newPage,
                            )
                          : null,
                      onHero: photoActions.hero
                          ? () => _makePhotoHero(
                              pageContext!.step!,
                              pageContext.photoGroup!,
                              _selectedPhotoId!,
                            )
                          : null,
                      onExclude: photoActions.exclude
                          ? () => _excludePhoto(
                              pageContext!.step!,
                              _selectedPhotoId!,
                            )
                          : null,
                      onDuplicate: pageContext?.page.isManual == true
                          ? () => widget.onDuplicatePage(pageContext!.page)
                          : null,
                      onDelete: pageContext?.canDelete == true
                          ? () => widget.onRemovePage(pageContext!.page)
                          : null,
                      onRemoveEnding: pageContext?.isEnding == true
                          ? () => widget.onRemovePage(pageContext!.page)
                          : null,
                    ),
                  );
                  if (wide) {
                    return Column(
                      children: [
                        header,
                        _StudioUpdateNotice(message: widget.regenerationNotice),
                        Expanded(
                          child: Row(
                            children: [
                              SizedBox(
                                width: (constraints.maxWidth * .12).clamp(
                                  132.0,
                                  176.0,
                                ),
                                child: filmstrip,
                              ),
                              Expanded(child: stage),
                              SizedBox(
                                width: (constraints.maxWidth * .24).clamp(
                                  280.0,
                                  360.0,
                                ),
                                child: tools,
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                  if (compactLandscape) {
                    return Column(
                      children: [
                        header,
                        if (widget.regenerationNotice != null)
                          _StudioUpdateNotice(
                            message: widget.regenerationNotice,
                          ),
                        Expanded(
                          child: Row(
                            children: [
                              SizedBox(width: 112, child: filmstrip),
                              Expanded(child: stage),
                              SizedBox(width: 96, child: tools),
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      header,
                      _StudioUpdateNotice(message: widget.regenerationNotice),
                      Expanded(child: stage),
                      SizedBox(height: 104, child: filmstrip),
                      SizedBox(height: 76, child: tools),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StudioHeader extends StatelessWidget {
  final String title;
  final bool busy;
  final bool failed;
  final bool stale;
  final bool exporting;
  final Future<void> Function() onBack;
  final VoidCallback? onUndo;
  final VoidCallback? onRedo;
  final Future<void> Function()? onShare;

  const _StudioHeader({
    required this.title,
    required this.busy,
    required this.failed,
    required this.stale,
    required this.exporting,
    required this.onBack,
    required this.onUndo,
    required this.onRedo,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final status = failed
        ? context.l10n.travelBookEditorUpdateFailed
        : busy || stale
        ? context.l10n.travelBookEditorUpdating
        : context.l10n.travelBookEditorSaved;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 8, 6),
      child: Row(
        children: [
          EditorialIconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => unawaited(onBack()),
            icon: Icons.arrow_back_rounded,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : AppMotion.fast,
                  child: Text(
                    status,
                    key: ValueKey(status),
                    style: TextStyle(
                      color: failed ? colors.error : colors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: context.l10n.commonUndo,
            onPressed: busy ? null : onUndo,
            icon: const Icon(Icons.undo_rounded),
          ),
          IconButton(
            tooltip: context.l10n.commonRedo,
            onPressed: busy ? null : onRedo,
            icon: const Icon(Icons.redo_rounded),
          ),
          const SizedBox(width: 2),
          IconButton.filledTonal(
            tooltip: context.l10n.travelBookExportSharePdf,
            onPressed: busy || exporting || onShare == null
                ? null
                : () => unawaited(onShare!()),
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
    );
  }
}

class _StudioUpdateNotice extends StatelessWidget {
  final String? message;

  const _StudioUpdateNotice({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return SizedBox(
      height: 26,
      child: Center(
        child: AnimatedOpacity(
          opacity: message == null ? 0 : 1,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AppMotion.fast,
          child: Text(
            message ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: .1,
            ),
          ),
        ),
      ),
    );
  }
}

class _EditorStage extends StatelessWidget {
  final List<TravelBookPage> pages;
  final int selectedIndex;
  final PageController controller;
  final TravelBookThemePack theme;
  final String? localeTag;
  final List<SourcePhoto> photos;
  final String? selectedPhotoId;
  final Object photoSelectionTapGroup;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<String> onPhotoSelected;
  final bool compact;

  const _EditorStage({
    required this.pages,
    required this.selectedIndex,
    required this.controller,
    required this.theme,
    required this.localeTag,
    required this.photos,
    required this.selectedPhotoId,
    required this.photoSelectionTapGroup,
    required this.onPageChanged,
    required this.onPhotoSelected,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (pages.isEmpty) {
      return Center(child: Text(context.l10n.travelBookNoPagesGenerated));
    }
    final page = pages[selectedIndex];
    final spec = TravelBookPageSpec.fromJsonString(page.specJson);
    final visiblePhotos = orderedTravelBookPagePhotos(
      spec: spec,
      photos: photos,
    );
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: controller,
            physics: const PageScrollPhysics(),
            itemCount: pages.length,
            onPageChanged: onPageChanged,
            itemBuilder: (context, index) => Center(
              key: ValueKey('page-stage-${pages[index].id}'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                child: AppAspectMedia(
                  aspectRatio: 297 / 210,
                  maxWidth: double.infinity,
                  maxHeight: double.infinity,
                  child: TravelBookPagePreviewCard(
                    spec: TravelBookPageSpec.fromJsonString(
                      pages[index].specJson,
                    ),
                    theme: theme,
                    localeTag: localeTag,
                    bookStyle: true,
                    aspectRatio: 297 / 210,
                  ),
                ),
              ),
            ),
          ),
        ),
        // Keep the canvas height stable while paging. The photo tray used to
        // appear only on photo pages, which took space from the PageView and
        // made the book jump upward during a horizontal swipe.
        SizedBox(
          height: compact ? 44 : 58,
          child: visiblePhotos.isEmpty
              ? const SizedBox.shrink()
              : TapRegion(
                  groupId: photoSelectionTapGroup,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 5,
                    ),
                    scrollDirection: Axis.horizontal,
                    itemCount: visiblePhotos.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final photo = visiblePhotos[index];
                      return Semantics(
                        button: true,
                        selected: photo.id == selectedPhotoId,
                        label:
                            '${context.l10n.travelBookEditorSelectPhoto} ${index + 1}',
                        child: InkWell(
                          onTap: () => onPhotoSelected(photo.id),
                          borderRadius: BorderRadius.circular(12),
                          child: AnimatedContainer(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : AppMotion.fast,
                            width: compact ? 36 : 48,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: photo.id == selectedPhotoId
                                    ? AppColorTokens.of(context).accentWarm
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                            child: TravelBookStudioPhotoThumb(photo: photo),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _PageFilmstrip extends StatefulWidget {
  final List<TravelBookPage> pages;
  final String? selectedPageId;
  final TravelBookThemePack theme;
  final String? localeTag;
  final bool vertical;
  final ValueChanged<String> onSelected;
  final VoidCallback onOrganizer;

  const _PageFilmstrip({
    required this.pages,
    required this.selectedPageId,
    required this.theme,
    required this.localeTag,
    required this.vertical,
    required this.onSelected,
    required this.onOrganizer,
  });

  @override
  State<_PageFilmstrip> createState() => _PageFilmstripState();
}

class _PageFilmstripState extends State<_PageFilmstrip> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scheduleSelectedPageReveal(animate: false);
  }

  @override
  void didUpdateWidget(covariant _PageFilmstrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedPageId != widget.selectedPageId ||
        oldWidget.vertical != widget.vertical ||
        oldWidget.pages.length != widget.pages.length) {
      _scheduleSelectedPageReveal(animate: true);
    }
  }

  void _scheduleSelectedPageReveal({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final selectedIndex = widget.pages.indexWhere(
        (page) => page.id == widget.selectedPageId,
      );
      if (selectedIndex < 0) return;

      const padding = 8.0;
      const gap = 8.0;
      final pageExtent = widget.vertical ? 76.0 : 96.0;
      final itemStart = padding + selectedIndex * (pageExtent + gap);
      final itemEnd = itemStart + pageExtent;
      final position = _scrollController.position;
      final visibleStart = position.pixels;
      final visibleEnd = visibleStart + position.viewportDimension;
      double? target;
      if (itemStart < visibleStart + padding) {
        target = itemStart - padding;
      } else if (itemEnd > visibleEnd - padding) {
        target = itemEnd - position.viewportDimension + padding;
      }
      if (target == null) return;
      final resolved = target.clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if (!animate || MediaQuery.disableAnimationsOf(context)) {
        _scrollController.jumpTo(resolved);
      } else {
        unawaited(
          _scrollController.animateTo(
            resolved,
            duration: AppMotion.fast,
            curve: Curves.easeOutCubic,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final organizer = Semantics(
      button: true,
      label: context.l10n.travelBookStudioPageStructure,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onOrganizer,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: widget.vertical ? double.infinity : 56,
            height: widget.vertical ? 56 : double.infinity,
            child: const Icon(Icons.grid_view_rounded, size: 22),
          ),
        ),
      ),
    );
    final list = ListView.separated(
      controller: _scrollController,
      scrollDirection: widget.vertical ? Axis.vertical : Axis.horizontal,
      padding: const EdgeInsets.all(8),
      itemCount: widget.pages.length,
      separatorBuilder: (_, _) => SizedBox(
        width: widget.vertical ? 0 : 8,
        height: widget.vertical ? 8 : 0,
      ),
      itemBuilder: (context, index) {
        final page = widget.pages[index];
        final selected = page.id == widget.selectedPageId;
        return Semantics(
          key: ValueKey('filmstrip-${page.id}'),
          button: true,
          selected: selected,
          label: context.l10n.travelBookPageLabel(
            index + 1,
            widget.pages.length,
          ),
          child: InkWell(
            onTap: () => widget.onSelected(page.id),
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: widget.vertical ? double.infinity : 96,
              height: widget.vertical ? 76 : double.infinity,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  TravelBookPageThumbnailWell(
                    child: TravelBookPagePreviewCard(
                      spec: TravelBookPageSpec.fromJsonString(page.specJson),
                      theme: widget.theme,
                      localeTag: widget.localeTag,
                      compact: true,
                      bookStyle: true,
                      photoDecodeWidth: 384,
                      aspectRatio: 297 / 210,
                    ),
                  ),
                  Positioned(
                    right: 3,
                    top: 3,
                    child: AnimatedScale(
                      scale: selected ? 1 : 0,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : AppMotion.fast,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColorTokens.of(context).accentWarm,
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox.square(
                          dimension: 18,
                          child: Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    final content = widget.vertical
        ? Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: organizer,
              ),
              Expanded(child: list),
            ],
          )
        : Row(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 0, 8),
                child: organizer,
              ),
              Expanded(child: list),
            ],
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColorTokens.of(context).surfaceSoft,
        border: Border(
          top: widget.vertical
              ? BorderSide.none
              : BorderSide(color: AppColorTokens.of(context).outlineSoft),
          right: widget.vertical
              ? BorderSide(color: AppColorTokens.of(context).outlineSoft)
              : BorderSide.none,
        ),
      ),
      child: content,
    );
  }
}

class _ContextTools extends StatelessWidget {
  final TravelBookEditorPageContext? pageContext;
  final String? selectedPhotoId;
  final bool busy;
  final Future<void> Function()? onContent;
  final Future<void> Function()? onLayout;
  final Future<void> Function()? onArrange;
  final Future<void> Function()? onCoverPhoto;
  final Future<void> Function()? onBackground;
  final Future<void> Function()? onAppearance;
  final Future<void> Function()? onEarlier;
  final Future<void> Function()? onLater;
  final Future<void> Function()? onPreviousPage;
  final Future<void> Function()? onNextPage;
  final Future<void> Function()? onNewPage;
  final Future<void> Function()? onHero;
  final Future<void> Function()? onExclude;
  final Future<void> Function()? onDuplicate;
  final Future<void> Function()? onDelete;
  final Future<void> Function()? onRemoveEnding;

  const _ContextTools({
    required this.pageContext,
    required this.selectedPhotoId,
    required this.busy,
    this.onContent,
    this.onLayout,
    this.onArrange,
    this.onCoverPhoto,
    this.onBackground,
    this.onAppearance,
    this.onEarlier,
    this.onLater,
    this.onPreviousPage,
    this.onNextPage,
    this.onNewPage,
    this.onHero,
    this.onExclude,
    this.onDuplicate,
    this.onDelete,
    this.onRemoveEnding,
  });

  @override
  Widget build(BuildContext context) {
    final photoSelected = selectedPhotoId != null;
    final actions = photoSelected
        ? <_ToolAction>[
            if (onEarlier != null)
              _ToolAction(
                Icons.arrow_back_rounded,
                context.l10n.travelBookMoveEarlier,
                onEarlier,
              ),
            if (onLater != null)
              _ToolAction(
                Icons.arrow_forward_rounded,
                context.l10n.travelBookMoveLater,
                onLater,
              ),
            if (onPreviousPage != null)
              _ToolAction(
                Icons.skip_previous_rounded,
                context.l10n.travelBookMoveToPreviousPage,
                onPreviousPage,
              ),
            if (onNextPage != null)
              _ToolAction(
                Icons.skip_next_rounded,
                context.l10n.travelBookMoveToNextPage,
                onNextPage,
              ),
            if (onNewPage != null)
              _ToolAction(
                Icons.note_add_outlined,
                context.l10n.travelBookMoveToNewPage,
                onNewPage,
              ),
            if (onHero != null)
              _ToolAction(
                Icons.star_outline_rounded,
                context.l10n.travelBookEditorPhotoHero,
                onHero,
              ),
            if (onExclude != null)
              _ToolAction(
                Icons.remove_circle_outline_rounded,
                context.l10n.travelBookEditorPhotoExclude,
                onExclude,
              ),
          ]
        : <_ToolAction>[
            if (onContent != null)
              _ToolAction(
                Icons.edit_outlined,
                context.l10n.travelBookEditorContent,
                onContent,
              ),
            if (onLayout != null)
              _ToolAction(
                Icons.dashboard_customize_outlined,
                context.l10n.travelBookEditorLayout,
                onLayout,
              ),
            if (onArrange != null)
              _ToolAction(
                Icons.auto_awesome_mosaic_outlined,
                context.l10n.travelBookStudioPageDistribution,
                onArrange,
              ),
            if (onCoverPhoto != null)
              _ToolAction(
                Icons.photo_outlined,
                context.l10n.travelBookEditorCoverPhoto,
                onCoverPhoto,
              ),
            if (onBackground != null)
              _ToolAction(
                Icons.format_color_fill_outlined,
                context.l10n.travelBookEditorBackground,
                onBackground,
              ),
            if (onAppearance != null)
              _ToolAction(
                Icons.palette_outlined,
                context.l10n.travelBookEditorAppearance,
                onAppearance,
              ),
            if (onDuplicate != null)
              _ToolAction(
                Icons.copy_rounded,
                context.l10n.travelBookStudioDuplicatePage,
                onDuplicate,
              ),
            if (onDelete != null)
              _ToolAction(
                Icons.delete_outline_rounded,
                context.l10n.commonRemove,
                onDelete,
              ),
            if (onRemoveEnding != null)
              _ToolAction(
                Icons.delete_outline_rounded,
                context.l10n.travelBookEditorRemoveEnding,
                onRemoveEnding,
              ),
          ];
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: LayoutBuilder(
        builder: (context, constraints) =>
            constraints.maxWidth < 160 && constraints.maxHeight > 100
            ? ListView(
                padding: const EdgeInsets.symmetric(vertical: 4),
                children: [
                  for (final action in actions)
                    Center(
                      child: _ToolButton(action: action, enabled: !busy),
                    ),
                ],
              )
            : constraints.maxWidth >= 280 && constraints.maxHeight > 220
            ? ListView(
                padding: const EdgeInsets.all(8),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                    child: Text(
                      photoSelected
                          ? context.l10n.travelBookEditorSelectPhoto
                          : context.l10n.travelBookEditorPageTools,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  for (final action in actions)
                    ListTile(
                      minTileHeight: 48,
                      leading: Icon(action.icon),
                      title: Text(action.label),
                      enabled: !busy && action.callback != null,
                      onTap: busy || action.callback == null
                          ? null
                          : () => unawaited(action.callback!()),
                    ),
                ],
              )
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final action in actions)
                      _ToolButton(action: action, enabled: !busy),
                  ],
                ),
              ),
      ),
    );
  }
}

class _ToolAction {
  final IconData icon;
  final String label;
  final Future<void> Function()? callback;
  const _ToolAction(this.icon, this.label, this.callback);
}

class _ToolButton extends StatelessWidget {
  final _ToolAction action;
  final bool enabled;
  const _ToolButton({required this.action, required this.enabled});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: action.label,
    child: InkWell(
      onTap: enabled && action.callback != null
          ? () => unawaited(action.callback!())
          : null,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 82,
        height: 64,
        child: Column(
          children: [
            const SizedBox(height: 7),
            Icon(action.icon, size: 21),
            const SizedBox(height: 4),
            SizedBox(
              height: 30,
              child: Center(
                child: Text(
                  action.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
