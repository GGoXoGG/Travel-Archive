import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/design/app_design.dart';
import '../../../core/utils/share_sheet_origin.dart';
import '../../../app/providers/critical_operation_provider.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../app/providers/travel_book_providers.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/file_manager.dart';
import '../../../core/services/provider_log_sanitizer.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/travel_book_editor_state.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_types.dart';
import 'editor/travel_book_editor_add_page_flow.dart';
import 'editor/travel_book_editor_data.dart';
import 'editor/travel_book_studio_body.dart';
import 'editor/travel_book_editor_support.dart';
import 'travel_book_export_sheet.dart';

class TravelBookEditorScreen extends ConsumerStatefulWidget {
  final String projectId;

  const TravelBookEditorScreen({super.key, required this.projectId});

  @override
  ConsumerState<TravelBookEditorScreen> createState() =>
      _TravelBookEditorScreenState();
}

class _TravelBookEditorScreenState extends ConsumerState<TravelBookEditorScreen>
    with WidgetsBindingObserver {
  bool _regenerating = false;
  bool _reordering = false;
  bool _addingPage = false;
  bool _exporting = false;
  TravelBookBookSettings? _pendingClosingSettings;
  bool _leaving = false;
  Timer? _regenerationNoticeTimer;
  String? _regenerationNotice;

  void _logEditorFailure(
    String operation,
    Object error,
    StackTrace stackTrace,
  ) {
    debugPrint(
      '[TravelBook][editor.operation.failed] project=${widget.projectId} '
      'operation=$operation type=${error.runtimeType} '
      'detail=${ProviderLogSanitizer.boundedErrorDetail(error)}',
    );
    PrivacyDiagnostics.error(
      'travel_book_editor_operation_failed',
      error,
      stackTrace,
      operationId: widget.projectId,
      lifecyclePhase: operation,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual<AsyncValue<TravelBookProject?>>(
      travelBookEditorProjectProvider(widget.projectId),
      (_, next) {
        if (next.asData?.value == null) return;
        unawaited(
          ref
              .read(openedTravelBookProjectIdsProvider.notifier)
              .markOpened(widget.projectId),
        );
      },
      fireImmediately: true,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      unawaited(_flushEditorSession());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _regenerationNoticeTimer?.cancel();
    super.dispose();
  }

  Future<void> _flushEditorSession() async {
    await _savePendingClosingSettings();
    await ref
        .read(travelBookProjectServiceProvider)
        .flushPendingAutosaves(scheduleRetry: true);
  }

  Future<bool> _savePendingClosingSettings() async {
    final pendingClosingSettings = _pendingClosingSettings;
    if (pendingClosingSettings == null) return false;

    final service = ref.read(travelBookProjectServiceProvider);
    final currentState = await service.getEditorState(widget.projectId);
    await service.updateBookSettings(
      widget.projectId,
      mergeTravelBookClosingSettings(
        currentState.settings,
        pendingClosingSettings,
      ),
    );
    return true;
  }

  Future<void> _leaveEditor() async {
    if (_leaving) return;
    _leaving = true;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final saved = _pendingClosingSettings != null;
      await _flushEditorSession();
      if (!mounted) return;
      if (saved) setState(() => _pendingClosingSettings = null);
    } catch (error, stackTrace) {
      _logEditorFailure('leave-flush', error, stackTrace);
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.travelBookSaveChangesFailed,
      );
      _leaving = false;
      return;
    }

    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/trips');
    }
  }

  Future<void> _refreshEditorDraftAfterGenerate() async {
    ref.invalidate(travelBookEditorProjectProvider(widget.projectId));
    ref.invalidate(travelBookEditorPagesProvider(widget.projectId));
    final refreshedState = await ref.refresh(
      travelBookPolarstepsEditorStateProvider(widget.projectId).future,
    );
    if (refreshedState.version < 0) {
      throw StateError('Travel book editor state refresh failed.');
    }
  }

  Future<void> _undoEditor() async {
    final restored = await ref
        .read(travelBookProjectServiceProvider)
        .undoEditor(widget.projectId);
    if (restored == null || !mounted) return;
    await ref
        .read(travelBookProjectServiceProvider)
        .regenerateProject(widget.projectId);
    await _refreshEditorDraftAfterGenerate();
  }

  Future<void> _redoEditor() async {
    final restored = await ref
        .read(travelBookProjectServiceProvider)
        .redoEditor(widget.projectId);
    if (restored == null || !mounted) return;
    await ref
        .read(travelBookProjectServiceProvider)
        .regenerateProject(widget.projectId);
    await _refreshEditorDraftAfterGenerate();
  }

  Future<void> _duplicatePage(TravelBookPage page) async {
    try {
      await ref.read(travelBookProjectServiceProvider).duplicatePage(page.id);
      if (!mounted) return;
      ref.invalidate(travelBookEditorPagesProvider(widget.projectId));
    } catch (error, stackTrace) {
      _logEditorFailure('duplicate-page', error, stackTrace);
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.travelBookStudioDuplicateFailed,
      );
    }
  }

  Future<bool> _removePage(TravelBookPage page) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.travelBookRemovePageTitle),
        content: Text(context.l10n.travelBookRemovePageSubtitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.l10n.commonRemove),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return false;

    try {
      final service = ref.read(travelBookProjectServiceProvider);
      if (!page.isManual &&
          (page.memoryId == null || page.memoryId!.trim().isEmpty)) {
        final spec = TravelBookPageSpec.fromJsonString(page.specJson);
        switch (spec.templateId) {
          case TravelBookTemplateId.closingReflection:
            final state = await service.getEditorState(widget.projectId);
            await service.updateBookSettings(
              widget.projectId,
              state.settings.copyWith(showClosingPage: false),
            );
          case TravelBookTemplateId.summaryWorldMap:
            await service.updateMapPagesEnabled(widget.projectId, false);
            await service.excludeGeneratedTemplate(
              widget.projectId,
              TravelBookTemplateId.summaryWorldMap,
            );
          default:
            await service.excludeGeneratedTemplate(
              widget.projectId,
              spec.templateId,
            );
        }
        await service.regenerateProject(widget.projectId);
      } else {
        await service.deletePage(page.id);
      }
      if (!mounted) return true;
      ref.invalidate(travelBookEditorPagesProvider(widget.projectId));
      ref.invalidate(travelBookPolarstepsEditorStateProvider(widget.projectId));
      return true;
    } catch (error, stackTrace) {
      _logEditorFailure('remove-page', error, stackTrace);
      if (mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: context.l10n.travelBookSaveChangesFailed,
        );
      }
      return false;
    }
  }

  Future<bool> _regenerate() async {
    while (_regenerating) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!mounted) return false;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _regenerating = true);
    try {
      await _savePendingClosingSettings();
      await ref
          .read(travelBookProjectServiceProvider)
          .regenerateProject(widget.projectId);
      if (!mounted) return true;
      await _refreshEditorDraftAfterGenerate();
      if (!mounted) return true;
      _regenerationNoticeTimer?.cancel();
      setState(() {
        _pendingClosingSettings = null;
        // Technical recovery/adaptation warnings stay in diagnostics. This is
        // reassurance inside the editor hierarchy, not a global snackbar.
        _regenerationNotice = context.l10n.travelBookEditorBookUpdated;
      });
      _regenerationNoticeTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _regenerationNotice = null);
      });
      return true;
    } catch (error, stackTrace) {
      debugPrint(
        '[TravelBook][editor.regenerate.failed] project=${widget.projectId} '
        'type=${error.runtimeType} '
        'detail=${ProviderLogSanitizer.boundedErrorDetail(error)}',
      );
      PrivacyDiagnostics.error(
        'travel_book_editor_regenerate_failed',
        error,
        stackTrace,
        operationId: widget.projectId,
        lifecyclePhase: 'editor-refresh',
      );
      if (!mounted) return false;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.travelBookRegenerateFailed,
      );
      return false;
    } finally {
      if (mounted) setState(() => _regenerating = false);
    }
  }

  Future<void> _reorderPages(
    int oldIndex,
    int newIndex,
    List<TravelBookPage> pages,
  ) async {
    if (_reordering) return;
    final movedPage = pages[oldIndex];
    if (TravelBookPageKind.values.byName(movedPage.pageKind).isStructural) {
      return;
    }

    final reordered = List<TravelBookPage>.from(pages);
    final hasCover = pages.any(
      (page) => page.pageKind == TravelBookPageKind.cover.name,
    );
    final hasEnding = pages.any(
      (page) =>
          page.pageKind == TravelBookPageKind.back.name ||
          page.pageKind == TravelBookPageKind.closingSummary.name,
    );
    final minimum = hasCover ? 1 : 0;
    final maximum = hasEnding ? pages.length - 2 : pages.length - 1;
    newIndex = newIndex.clamp(minimum, maximum);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);

    setState(() => _reordering = true);
    try {
      await ref
          .read(travelBookProjectServiceProvider)
          .reorderProjectPages(
            widget.projectId,
            reordered.map((page) => page.id).toList(growable: false),
          );
    } catch (error, stackTrace) {
      _logEditorFailure('reorder-page', error, stackTrace);
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.travelBookReorderFailed,
      );
    } finally {
      if (mounted) setState(() => _reordering = false);
    }
  }

  Future<void> _exportPdf(TravelBookProject project, int pageCount) async {
    if (_exporting) return;

    var phase = 'action_sheet';
    PrivacyDiagnostics.event('travel_book_pdf_export_started');
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _exporting = true;
    });
    final cancellation = OperationCancellationToken();
    String? tempSharePath;
    AppCriticalOperationLease? criticalOperation;
    try {
      final previewIsStale =
          project.previewState != TravelBookPreviewState.ready.name ||
          project.draftRevision != project.generatedRevision;
      final action = await showTravelBookExportSheet(
        context,
        pageCount: pageCount,
        previewIsStale: previewIsStale,
      );
      if (!mounted || action == null) {
        PrivacyDiagnostics.event('travel_book_pdf_export_abandoned');
        return;
      }
      criticalOperation = ref
          .read(appCriticalOperationProvider.notifier)
          .begin(
            kind: AppCriticalOperationKind.travelBookExport,
            title: context.l10n.travelBookExportPdf,
            detail: context.l10n.travelBookPreparingPdf,
            onCancel: cancellation.cancel,
          );

      if (previewIsStale || _pendingClosingSettings != null) {
        phase = 'regenerate';
        criticalOperation.update(
          detail: context.l10n.travelBookPreparingPdf,
          progress: 0.04,
        );
        PrivacyDiagnostics.event('travel_book_pdf_export_regenerate_started');
        await _savePendingClosingSettings();
        await ref
            .read(travelBookProjectServiceProvider)
            .regenerateProject(widget.projectId);
        if (!mounted) return;
        await _refreshEditorDraftAfterGenerate();
        if (!mounted) return;
        setState(() => _pendingClosingSettings = null);
        criticalOperation.update(progress: 0.2);
        PrivacyDiagnostics.event('travel_book_pdf_export_regenerate_completed');
      }

      final exportService = ref.read(travelBookPdfExportServiceProvider);
      void onProgress(double value) {
        final normalized = value.clamp(0, 1).toDouble();
        criticalOperation?.update(
          detail: context.l10n.travelBookPreparingPdf,
          progress: 0.2 + (normalized * 0.8),
        );
      }

      switch (action) {
        case TravelBookExportAction.save:
          phase = 'save_pdf';
          PrivacyDiagnostics.event('travel_book_pdf_export_save_started');
          await exportService.saveProjectPdf(
            project.id,
            cancellationToken: cancellation,
            onProgress: onProgress,
          );
          if (!mounted) return;
          PrivacyDiagnostics.event('travel_book_pdf_export_save_completed');
          AppFeedback.showStatus(
            context,
            kind: AppFeedbackKind.saved,
            title: context.l10n.travelBookPdfSaved,
          );
        case TravelBookExportAction.share:
          phase = 'share_pdf';
          PrivacyDiagnostics.event('travel_book_pdf_export_share_started');
          final shareFile = await exportService.createTempSharePdf(
            project.id,
            cancellationToken: cancellation,
            onProgress: onProgress,
          );
          tempSharePath = shareFile.path;
          if (!mounted) return;
          phase = 'share_sheet';
          await SharePlus.instance.share(
            ShareParams(
              sharePositionOrigin: shareSheetOrigin(context),
              files: [XFile(shareFile.path, mimeType: 'application/pdf')],
              subject: project.title,
              text: project.title,
            ),
          );
          PrivacyDiagnostics.event('travel_book_pdf_export_share_completed');
      }
    } catch (error, stackTrace) {
      PrivacyDiagnostics.error(
        'travel_book_pdf_export_failed',
        error,
        stackTrace,
        lifecyclePhase: phase,
      );
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: cancellation.isCancelled
            ? AppFeedbackKind.neutral
            : AppFeedbackKind.error,
        title: cancellation.isCancelled
            ? context.l10n.travelBookStudioExportCancelled
            : context.l10n.travelBookPdfFailed,
      );
    } finally {
      if (tempSharePath != null) {
        await FileManager.deleteIfExists(tempSharePath);
      }
      if (mounted) {
        setState(() {
          _exporting = false;
        });
      }
      criticalOperation?.close();
      cancellation.dispose();
    }
  }

  Future<String?> _addManualPage(
    TravelBookProject project,
    TravelBookEditorSourceData sourceData,
  ) async {
    if (_addingPage) return null;
    setState(() => _addingPage = true);
    try {
      final pages = await ref
          .read(travelBookProjectServiceProvider)
          .getPages(project.id);
      if (!mounted) return null;
      final result = await showTravelBookAddPageFlow(
        context: context,
        ref: ref,
        project: project,
        sourceData: sourceData,
        pages: pages,
      );
      if (!mounted || result is! TravelBookAddPageCreated) return null;
      ref.invalidate(travelBookEditorPagesProvider(widget.projectId));
      ref.invalidate(travelBookPolarstepsEditorStateProvider(widget.projectId));
      return result.pageId;
    } catch (error, stackTrace) {
      _logEditorFailure('add-page', error, stackTrace);
      if (!mounted) return null;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.travelBookAddPageFailed,
      );
      return null;
    } finally {
      if (mounted) setState(() => _addingPage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final projectAsync = ref.watch(
      travelBookEditorProjectProvider(widget.projectId),
    );
    final pagesAsync = ref.watch(
      travelBookEditorPagesProvider(widget.projectId),
    );
    final sourceAsync = ref.watch(
      travelBookEditorSourceProvider(widget.projectId),
    );
    final editorService = ref.read(travelBookProjectServiceProvider);

    return Scaffold(
      backgroundColor: AppColorTokens.of(context).appBackground,
      appBar: null,
      body: MotionFadeSwitcher(
        child: projectAsync.when(
          loading: () => AppStateView(
            kind: AppStateKind.loading,
            title: l10n.commonLoading,
            message: l10n.travelBookLoadingSelectedMemories,
          ),
          error: (_, _) => EmptyStateWidget(
            icon: Icons.menu_book_outlined,
            title: l10n.commonSomethingWentWrong,
            subtitle: l10n.commonTryAgainLater,
            buttonLabel: l10n.commonRetry,
            onButtonPressed: () {
              ref.invalidate(travelBookEditorProjectProvider(widget.projectId));
              ref.invalidate(travelBookEditorPagesProvider(widget.projectId));
              ref.invalidate(travelBookEditorSourceProvider(widget.projectId));
            },
          ),
          data: (project) {
            if (project == null) {
              return EmptyStateWidget(
                icon: Icons.menu_book_outlined,
                title: l10n.travelBookProjectNotFoundTitle,
                subtitle: l10n.travelBookProjectNotFoundSubtitle,
                buttonLabel: l10n.travelBookBackToTrips,
                onButtonPressed: () => context.go('/trips'),
              );
            }

            return pagesAsync.when(
              loading: () => AppStateView(
                kind: AppStateKind.loading,
                title: l10n.commonLoading,
                message: l10n.travelBookLoadingSelectedMemories,
              ),
              error: (_, _) => EmptyStateWidget(
                icon: Icons.article_outlined,
                title: l10n.commonSomethingWentWrong,
                subtitle: l10n.commonTryAgainLater,
                buttonLabel: l10n.commonRetry,
                onButtonPressed: () => ref.invalidate(
                  travelBookEditorPagesProvider(widget.projectId),
                ),
              ),
              data: (pages) {
                return TravelBookStudioBody(
                  projectId: widget.projectId,
                  project: project,
                  pages: pages,
                  sourceAsync: sourceAsync,
                  regenerating: _regenerating,
                  exporting: _exporting,
                  addingPage: _addingPage,
                  reordering: _reordering,
                  regenerationNotice: _regenerationNotice,
                  onBack: _leaveEditor,
                  onGenerate: _regenerate,
                  onExport: _exporting
                      ? null
                      : () => _exportPdf(project, pages.length),
                  onAddPage: () async {
                    if (sourceAsync.hasValue) {
                      return _addManualPage(project, sourceAsync.value!);
                    }
                    return null;
                  },
                  onReorder: _reorderPages,
                  onDuplicatePage: _duplicatePage,
                  onRemovePage: _removePage,
                  onUndo: editorService.canUndoEditor(widget.projectId)
                      ? () => unawaited(_undoEditor())
                      : null,
                  onRedo: editorService.canRedoEditor(widget.projectId)
                      ? () => unawaited(_redoEditor())
                      : null,
                );
              },
            );
          },
        ),
      ),
    );
  }
}
