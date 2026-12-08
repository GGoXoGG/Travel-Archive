import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../app/design/app_design.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/services/provider_log_sanitizer.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_fullscreen_route.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/editorial_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/travel_book_page_spec.dart';
import '../../domain/travel_book_editor_state.dart';
import '../../domain/travel_book_theme.dart';
import '../../domain/travel_book_types.dart';
import '../travel_book_page_preview_card.dart';
import '../travel_book_v2_l10n.dart';
import 'travel_book_editor_support.dart';

Future<String?> showTravelBookStoryboard({
  required BuildContext context,
  required List<TravelBookPage> pages,
  required TravelBookThemePack theme,
  String? localeTag,
  required String? selectedPageId,
  required Future<void> Function(
    int oldIndex,
    int newIndex,
    List<TravelBookPage> pages,
  )
  onReorder,
  required Future<void> Function() onAddPage,
  required Future<void> Function(TravelBookPage page) onDuplicatePage,
  required Future<bool> Function(TravelBookPage page) onRemovePage,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _TravelBookStoryboardSheet(
      pages: pages,
      theme: theme,
      localeTag: localeTag,
      selectedPageId: selectedPageId,
      onReorder: onReorder,
      onAddPage: onAddPage,
      onDuplicatePage: onDuplicatePage,
      onRemovePage: onRemovePage,
    ),
  );
}

class _TravelBookStoryboardSheet extends StatefulWidget {
  final List<TravelBookPage> pages;
  final TravelBookThemePack theme;
  final String? localeTag;
  final String? selectedPageId;
  final Future<void> Function(
    int oldIndex,
    int newIndex,
    List<TravelBookPage> pages,
  )
  onReorder;
  final Future<void> Function() onAddPage;
  final Future<void> Function(TravelBookPage page) onDuplicatePage;
  final Future<bool> Function(TravelBookPage page) onRemovePage;

  const _TravelBookStoryboardSheet({
    required this.pages,
    required this.theme,
    this.localeTag,
    required this.selectedPageId,
    required this.onReorder,
    required this.onAddPage,
    required this.onDuplicatePage,
    required this.onRemovePage,
  });

  @override
  State<_TravelBookStoryboardSheet> createState() =>
      _TravelBookStoryboardSheetState();
}

class _TravelBookStoryboardSheetState
    extends State<_TravelBookStoryboardSheet> {
  late List<TravelBookPage> _pages;
  bool _mutating = false;

  @override
  void initState() {
    super.initState();
    _pages = List<TravelBookPage>.from(widget.pages);
  }

  bool _canMove(int index, int destination) {
    if (_mutating || destination < 0 || destination >= _pages.length) {
      return false;
    }
    final page = _pages[index];
    if (TravelBookPageKind.values.byName(page.pageKind).isStructural) {
      return false;
    }
    return destination > 0 && destination < _pages.length - 1;
  }

  Future<void> _move(int oldIndex, int newIndex) async {
    if (!_canMove(oldIndex, newIndex)) return;
    final before = List<TravelBookPage>.from(_pages);
    setState(() {
      final page = _pages.removeAt(oldIndex);
      _pages.insert(newIndex, page);
      _mutating = true;
    });
    try {
      await widget.onReorder(oldIndex, newIndex, before);
    } catch (_) {
      if (mounted) setState(() => _pages = before);
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  Future<void> _pageAction(
    TravelBookPage page,
    Future<void> Function(TravelBookPage page) action,
  ) async {
    if (_mutating) return;
    setState(() => _mutating = true);
    try {
      await action(page);
      if (mounted) Navigator.of(context).pop(page.id);
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  Future<void> _removePageAction(TravelBookPage page) async {
    if (_mutating) return;
    setState(() => _mutating = true);
    try {
      final removed = await widget.onRemovePage(page);
      if (removed && mounted) Navigator.of(context).pop(page.id);
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    return FractionallySizedBox(
      heightFactor: .94,
      child: Material(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: colors.textMuted.withValues(alpha: .5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.travelBookStudioPageStructure,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l10n.travelBookPageCountChip(_pages.length),
                          style: TextStyle(color: colors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _pages.isEmpty
                  ? Center(child: Text(l10n.travelBookNoPagesGenerated))
                  : ReorderableListView.builder(
                      buildDefaultDragHandles: false,
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
                      itemCount: _pages.length,
                      onReorderItem: _move,
                      itemBuilder: (context, index) {
                        final page = _pages[index];
                        final kind = TravelBookPageKind.values.byName(
                          page.pageKind,
                        );
                        final structural = kind.isStructural;
                        return _StoryboardPageRow(
                          key: ValueKey(page.id),
                          page: page,
                          index: index,
                          total: _pages.length,
                          theme: widget.theme,
                          localeTag: widget.localeTag,
                          selected: page.id == widget.selectedPageId,
                          canMoveUp: _canMove(index, index - 1),
                          canMoveDown: _canMove(index, index + 1),
                          canDuplicate: !structural && !_mutating,
                          canRemove: !structural && !_mutating,
                          onOpen: () => Navigator.of(context).pop(page.id),
                          onMoveUp: () => _move(index, index - 1),
                          onMoveDown: () => _move(index, index + 1),
                          onDuplicate: () =>
                              _pageAction(page, widget.onDuplicatePage),
                          onRemove: () => _removePageAction(page),
                        );
                      },
                    ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.outlineSoft)),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _mutating
                        ? null
                        : () async {
                            await widget.onAddPage();
                            if (context.mounted) Navigator.of(context).pop();
                          },
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.travelBookAddPageTitle),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoryboardPageRow extends StatelessWidget {
  final TravelBookPage page;
  final int index;
  final int total;
  final TravelBookThemePack theme;
  final String? localeTag;
  final bool selected;
  final bool canMoveUp;
  final bool canMoveDown;
  final bool canDuplicate;
  final bool canRemove;
  final VoidCallback onOpen;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onDuplicate;
  final VoidCallback onRemove;

  const _StoryboardPageRow({
    super.key,
    required this.page,
    required this.index,
    required this.total,
    required this.theme,
    this.localeTag,
    required this.selected,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.canDuplicate,
    required this.canRemove,
    required this.onOpen,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onDuplicate,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final kind = TravelBookPageKind.values.byName(page.pageKind);
    return Semantics(
      selected: selected,
      label: l10n.travelBookPageLabel(index + 1, total),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? colors.accentWarm.withValues(alpha: .10) : null,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? colors.accentWarm : colors.outlineSoft,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 92,
              child: InkWell(
                onTap: onOpen,
                borderRadius: BorderRadius.circular(12),
                child: TravelBookPageThumbnailWell(
                  child: TravelBookPagePreviewCard(
                    spec: TravelBookPageSpec.fromJsonString(page.specJson),
                    theme: theme,
                    localeTag: localeTag,
                    compact: true,
                    bookStyle: true,
                    photoDecodeWidth: 384,
                    aspectRatio: 297 / 210,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: onOpen,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.travelBookPageLabel(index + 1, total),
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.travelBookPageKindName(kind),
                      style: TextStyle(color: colors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
            PopupMenuButton<_StoryboardAction>(
              tooltip: l10n.travelBookStudioPageActions,
              onSelected: (action) {
                switch (action) {
                  case _StoryboardAction.up:
                    onMoveUp();
                  case _StoryboardAction.down:
                    onMoveDown();
                  case _StoryboardAction.duplicate:
                    onDuplicate();
                  case _StoryboardAction.remove:
                    onRemove();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _StoryboardAction.up,
                  enabled: canMoveUp,
                  child: Text(l10n.a11yMoveUp),
                ),
                PopupMenuItem(
                  value: _StoryboardAction.down,
                  enabled: canMoveDown,
                  child: Text(l10n.a11yMoveDown),
                ),
                PopupMenuItem(
                  value: _StoryboardAction.duplicate,
                  enabled: canDuplicate,
                  child: Text(l10n.travelBookStudioDuplicatePage),
                ),
                PopupMenuItem(
                  value: _StoryboardAction.remove,
                  enabled: canRemove,
                  child: Text(l10n.travelBookRemovePage),
                ),
              ],
            ),
            if (!kind.isStructural)
              ReorderableDragStartListener(
                index: index,
                child: Semantics(
                  label: l10n.travelBookSavingOrder,
                  child: const Padding(
                    padding: EdgeInsets.all(10),
                    child: Icon(Icons.drag_handle_rounded),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _StoryboardAction { up, down, duplicate, remove }

/// Full-book organizer used by the rebuilt editor. Generated memory pages are
/// presented and moved as one canonical chapter; manual pages retain their
/// independent page-level operations.
Future<String?> showTravelBookOrganizer({
  required BuildContext context,
  required List<TravelBookPage> pages,
  required TravelBookEditorState state,
  required TravelBookThemePack theme,
  String? diagnosticProjectId,
  String? localeTag,
  required String? selectedPageId,
  required Future<void> Function(List<String> memoryIds) onReorderMemories,
  required Future<void> Function(String memoryId) onRemoveMemory,
  required Future<List<TravelBookPage>> Function() onReloadPages,
  required Future<TravelBookEditorState> Function() onReloadState,
  required Future<void> Function(
    int oldIndex,
    int newIndex,
    List<TravelBookPage> pages,
  )
  onReorderPage,
  required Future<String?> Function() onAddPage,
  required Future<void> Function(TravelBookPage page) onDuplicatePage,
  required Future<bool> Function(TravelBookPage page) onRemovePage,
}) {
  return showAppFullscreenRoute<String>(
    context: context,
    builder: (_) => _TravelBookOrganizerScreen(
      pages: pages,
      state: state,
      theme: theme,
      diagnosticProjectId: diagnosticProjectId,
      localeTag: localeTag,
      selectedPageId: selectedPageId,
      onReorderMemories: onReorderMemories,
      onRemoveMemory: onRemoveMemory,
      onReloadPages: onReloadPages,
      onReloadState: onReloadState,
      onReorderPage: onReorderPage,
      onAddPage: onAddPage,
      onDuplicatePage: onDuplicatePage,
      onRemovePage: onRemovePage,
    ),
  );
}

class _TravelBookOrganizerScreen extends StatefulWidget {
  final List<TravelBookPage> pages;
  final TravelBookEditorState state;
  final TravelBookThemePack theme;
  final String? diagnosticProjectId;
  final String? localeTag;
  final String? selectedPageId;
  final Future<void> Function(List<String> memoryIds) onReorderMemories;
  final Future<void> Function(String memoryId) onRemoveMemory;
  final Future<List<TravelBookPage>> Function() onReloadPages;
  final Future<TravelBookEditorState> Function() onReloadState;
  final Future<void> Function(
    int oldIndex,
    int newIndex,
    List<TravelBookPage> pages,
  )
  onReorderPage;
  final Future<String?> Function() onAddPage;
  final Future<void> Function(TravelBookPage page) onDuplicatePage;
  final Future<bool> Function(TravelBookPage page) onRemovePage;

  const _TravelBookOrganizerScreen({
    required this.pages,
    required this.state,
    required this.theme,
    this.diagnosticProjectId,
    this.localeTag,
    required this.selectedPageId,
    required this.onReorderMemories,
    required this.onRemoveMemory,
    required this.onReloadPages,
    required this.onReloadState,
    required this.onReorderPage,
    required this.onAddPage,
    required this.onDuplicatePage,
    required this.onRemovePage,
  });

  @override
  State<_TravelBookOrganizerScreen> createState() =>
      _TravelBookOrganizerScreenState();
}

class _OrganizerContentItem {
  const _OrganizerContentItem.chapter(this.step) : manualPage = null;

  const _OrganizerContentItem.manual(this.manualPage) : step = null;

  final TravelBookEditorStepState? step;
  final TravelBookPage? manualPage;

  bool get isManual => manualPage != null;
  String get key =>
      isManual ? 'manual-${manualPage!.id}' : 'chapter-${step!.memoryId}';
}

class _TravelBookOrganizerScreenState
    extends State<_TravelBookOrganizerScreen> {
  late List<TravelBookEditorStepState> _steps = [
    for (final step in widget.state.steps)
      if (step.included) step,
  ];
  late List<TravelBookPage> _pages = List<TravelBookPage>.from(widget.pages);
  late List<_OrganizerContentItem> _contentItems;
  bool _busy = false;
  bool _reordering = false;
  List<String>? _queuedMemoryOrder;
  Future<void> _manualReorderTail = Future<void>.value();
  int? _activeDragIndex;

  @override
  void initState() {
    super.initState();
    _contentItems = _deriveContentItems(_pages, _steps);
  }

  Map<String, List<TravelBookPage>> get _pagesByMemory {
    final result = <String, List<TravelBookPage>>{};
    for (final page in _pages) {
      final id = page.memoryId?.trim();
      if (id != null && id.isNotEmpty && !page.isManual) {
        result.putIfAbsent(id, () => []).add(page);
      }
    }
    return result;
  }

  List<_OrganizerContentItem> _deriveContentItems(
    List<TravelBookPage> pages,
    List<TravelBookEditorStepState> steps,
  ) {
    final stepById = <String, TravelBookEditorStepState>{
      for (final step in steps) step.memoryId: step,
    };
    final seenMemories = <String>{};
    final items = <_OrganizerContentItem>[];
    for (final page in pages) {
      if (page.isManual) {
        items.add(_OrganizerContentItem.manual(page));
        continue;
      }
      final memoryId = page.memoryId?.trim();
      if (memoryId == null || memoryId.isEmpty || !seenMemories.add(memoryId)) {
        continue;
      }
      final step = stepById[memoryId];
      if (step != null) items.add(_OrganizerContentItem.chapter(step));
    }
    for (final step in steps) {
      if (seenMemories.add(step.memoryId)) {
        items.add(_OrganizerContentItem.chapter(step));
      }
    }
    return items;
  }

  List<TravelBookPage> get _fixedPages => [
    for (final page in _pages)
      if (!page.isManual &&
          (page.memoryId == null || page.memoryId!.trim().isEmpty))
        page,
  ];

  List<TravelBookPage> get _leadingFixedPages => [
    for (final page in _fixedPages)
      if (TravelBookPageKind.values.byName(page.pageKind) !=
              TravelBookPageKind.back &&
          TravelBookPageKind.values.byName(page.pageKind) !=
              TravelBookPageKind.closingSummary)
        page,
  ];

  List<TravelBookPage> get _trailingFixedPages => [
    for (final page in _fixedPages)
      if (TravelBookPageKind.values.byName(page.pageKind) ==
              TravelBookPageKind.back ||
          TravelBookPageKind.values.byName(page.pageKind) ==
              TravelBookPageKind.closingSummary)
        page,
  ];

  void _reorderChapter(int oldIndex, int newIndex) {
    debugPrint(
      '[TravelBook][organizer.reorder.callback] '
      'project=${widget.diagnosticProjectId ?? 'unknown'} '
      'oldIndex=$oldIndex newIndex=$newIndex busy=$_reordering count=${_steps.length}',
    );
    // SliverReorderableList.onReorderItem supplies the post-removal insertion
    // index. Adjusting it a second time turns a downward move into a no-op.
    if (newIndex == oldIndex) {
      debugPrint(
        '[TravelBook][organizer.reorder.noop] '
        'project=${widget.diagnosticProjectId ?? 'unknown'} '
        'oldIndex=$oldIndex newIndex=$newIndex',
      );
      return;
    }
    final before = List<TravelBookEditorStepState>.from(_steps);
    setState(() {
      final moved = _steps.removeAt(oldIndex);
      _steps.insert(newIndex, moved);
    });
    final requestedOrder = <String>[for (final step in _steps) step.memoryId];
    if (_reordering) {
      _queuedMemoryOrder = requestedOrder;
      debugPrint(
        '[TravelBook][organizer.reorder.queued] '
        'project=${widget.diagnosticProjectId ?? 'unknown'} '
        'oldIndex=$oldIndex newIndex=$newIndex count=${_steps.length}',
      );
      return;
    }
    setState(() => _reordering = true);
    unawaited(
      _persistChapterOrder(
        requestedOrder: requestedOrder,
        rollbackSteps: before,
        oldIndex: oldIndex,
        newIndex: newIndex,
      ),
    );
  }

  Future<void> _persistChapterOrder({
    required List<String> requestedOrder,
    required List<TravelBookEditorStepState> rollbackSteps,
    required int oldIndex,
    required int newIndex,
  }) async {
    var order = requestedOrder;
    var committedSteps = rollbackSteps;
    try {
      while (true) {
        debugPrint(
          '[TravelBook][organizer.reorder.start] '
          'project=${widget.diagnosticProjectId ?? 'unknown'} '
          'oldIndex=$oldIndex newIndex=$newIndex count=${_steps.length}',
        );
        await widget.onReorderMemories(order);
        committedSteps = _stepsInMemoryOrder(order);
        final freshPages = await widget.onReloadPages();
        final hasQueuedOrder = _queuedMemoryOrder != null;
        if (mounted) {
          setState(() {
            _pages = freshPages;
            if (!hasQueuedOrder) {
              _contentItems = _deriveContentItems(freshPages, _steps);
            }
          });
        }
        debugPrint(
          '[TravelBook][organizer.reorder.completed] '
          'project=${widget.diagnosticProjectId ?? 'unknown'} '
          'oldIndex=$oldIndex newIndex=$newIndex count=${_steps.length}',
        );
        final queued = _queuedMemoryOrder;
        _queuedMemoryOrder = null;
        if (queued == null || _sameMemoryOrder(queued, order)) break;
        order = queued;
      }
    } catch (error, stackTrace) {
      debugPrint(
        '[TravelBook][organizer.reorder.failed] '
        'project=${widget.diagnosticProjectId ?? 'unknown'} '
        'oldIndex=$oldIndex newIndex=$newIndex '
        'type=${error.runtimeType} '
        'detail=${ProviderLogSanitizer.boundedErrorDetail(error)}',
      );
      PrivacyDiagnostics.error(
        'travel_book_organizer_reorder_failed',
        error,
        stackTrace,
        operationId: widget.diagnosticProjectId,
        lifecyclePhase: 'reorder-memory-chapters',
        context: <String, Object?>{
          'oldIndex': oldIndex,
          'newIndex': newIndex,
          'count': _steps.length,
        },
      );
      _queuedMemoryOrder = null;
      if (mounted) {
        setState(() {
          _steps = _currentStepsInRollbackOrder(committedSteps);
          _contentItems = _deriveContentItems(_pages, _steps);
        });
      }
    } finally {
      if (mounted) setState(() => _reordering = false);
    }
  }

  List<TravelBookEditorStepState> _stepsInMemoryOrder(List<String> order) {
    final byId = <String, TravelBookEditorStepState>{
      for (final step in _steps) step.memoryId: step,
    };
    return <TravelBookEditorStepState>[
      for (final id in order)
        if (byId[id] != null) byId[id]!,
    ];
  }

  bool _sameMemoryOrder(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }

  List<TravelBookEditorStepState> _currentStepsInRollbackOrder(
    List<TravelBookEditorStepState> rollbackSteps,
  ) {
    final currentById = <String, TravelBookEditorStepState>{
      for (final step in _steps) step.memoryId: step,
    };
    final result = <TravelBookEditorStepState>[];
    for (final previous in rollbackSteps) {
      final current = currentById.remove(previous.memoryId);
      if (current != null) result.add(current);
    }
    result.addAll(currentById.values);
    return result;
  }

  Future<void> _moveManualToIndex(
    TravelBookPage page,
    int requestedIndex,
  ) async {
    if (_busy) return;
    final oldIndex = _pages.indexWhere((item) => item.id == page.id);
    if (oldIndex < 0) return;
    final hasCover = _pages.any(
      (item) => item.pageKind == TravelBookPageKind.cover.name,
    );
    final hasEnding = _pages.any(
      (item) =>
          item.pageKind == TravelBookPageKind.back.name ||
          item.pageKind == TravelBookPageKind.closingSummary.name,
    );
    final minimum = hasCover ? 1 : 0;
    final maximum = hasEnding ? _pages.length - 2 : _pages.length - 1;
    final newIndex = requestedIndex.clamp(minimum, maximum);
    if (oldIndex == newIndex) return;
    final before = List<TravelBookPage>.from(_pages);
    setState(() {
      final moved = _pages.removeAt(oldIndex);
      _pages.insert(newIndex, moved);
    });
    setState(() => _busy = true);
    try {
      await widget.onReorderPage(oldIndex, newIndex, before);
    } catch (_) {
      if (mounted) {
        setState(() {
          _pages = before;
          _contentItems = _deriveContentItems(before, _steps);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reorderContentItem(int oldIndex, int newIndex) async {
    if (_busy) return;
    if (oldIndex < 0 ||
        oldIndex >= _contentItems.length ||
        newIndex < 0 ||
        newIndex >= _contentItems.length ||
        oldIndex == newIndex) {
      return;
    }
    final movedItem = _contentItems[oldIndex];
    setState(() {
      final moved = _contentItems.removeAt(oldIndex);
      _contentItems.insert(newIndex, moved);
    });

    if (!movedItem.isManual) {
      final requestedMemoryOrder = <String>[
        for (final item in _contentItems)
          if (!item.isManual) item.step!.memoryId,
      ];
      final chapterOldIndex = _steps.indexWhere(
        (step) => step.memoryId == movedItem.step!.memoryId,
      );
      final chapterNewIndex = requestedMemoryOrder.indexOf(
        movedItem.step!.memoryId,
      );
      if (chapterOldIndex >= 0 && chapterNewIndex >= 0) {
        _reorderChapter(chapterOldIndex, chapterNewIndex);
      }
      return;
    }

    final desiredContentOrder = <String>[
      for (final item in _contentItems) item.key,
    ];
    await _enqueueManualReorder(
      page: movedItem.manualPage!,
      desiredContentOrder: desiredContentOrder,
      oldContentIndex: oldIndex,
      newContentIndex: newIndex,
    );
  }

  Future<void> _enqueueManualReorder({
    required TravelBookPage page,
    required List<String> desiredContentOrder,
    required int oldContentIndex,
    required int newContentIndex,
  }) {
    final queued = _manualReorderTail.then(
      (_) => _persistManualReorder(
        page: page,
        desiredContentOrder: desiredContentOrder,
        oldContentIndex: oldContentIndex,
        newContentIndex: newContentIndex,
      ),
    );
    _manualReorderTail = queued.then<void>((_) {}, onError: (_, _) {});
    return queued;
  }

  Future<void> _persistManualReorder({
    required TravelBookPage page,
    required List<String> desiredContentOrder,
    required int oldContentIndex,
    required int newContentIndex,
  }) async {
    while (_reordering || _busy) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!mounted) return;
    }

    final currentByKey = <String, _OrganizerContentItem>{
      for (final item in _contentItems) item.key: item,
    };
    final desiredItems = <_OrganizerContentItem>[];
    for (final key in desiredContentOrder) {
      final item = currentByKey.remove(key);
      if (item != null) desiredItems.add(item);
    }
    desiredItems.addAll(currentByKey.values);
    setState(() => _contentItems = desiredItems);

    final oldPageIndex = _pages.indexWhere((item) => item.id == page.id);
    if (oldPageIndex < 0) return;
    final movedContentIndex = _contentItems.indexWhere(
      (item) => item.key == 'manual-${page.id}',
    );
    if (movedContentIndex < 0) return;
    var targetPageIndex = _pages.length;
    if (movedContentIndex + 1 < _contentItems.length) {
      final next = _contentItems[movedContentIndex + 1];
      targetPageIndex = next.isManual
          ? _pages.indexWhere((page) => page.id == next.manualPage!.id)
          : _pages.indexWhere(
              (page) => !page.isManual && page.memoryId == next.step!.memoryId,
            );
    } else if (_trailingFixedPages.isNotEmpty) {
      targetPageIndex = _pages.indexWhere(
        (page) => page.id == _trailingFixedPages.first.id,
      );
    }
    if (targetPageIndex < 0) targetPageIndex = _pages.length;
    if (oldPageIndex < targetPageIndex) targetPageIndex -= 1;
    debugPrint(
      '[TravelBook][organizer.manual.reorder] '
      'project=${widget.diagnosticProjectId ?? 'unknown'} '
      'oldContentIndex=$oldContentIndex newContentIndex=$newContentIndex '
      'oldPageIndex=$oldPageIndex newPageIndex=$targetPageIndex',
    );
    await _moveManualToIndex(page, targetPageIndex);
  }

  Future<void> _addPage() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final pageId = await widget.onAddPage();
      if (pageId == null) return;
      final results = await Future.wait<Object>([
        widget.onReloadPages(),
        widget.onReloadState(),
      ]);
      if (!mounted) return;
      final freshPages = results[0] as List<TravelBookPage>;
      final freshState = results[1] as TravelBookEditorState;
      setState(() {
        _pages = freshPages;
        _steps = [
          for (final step in freshState.steps)
            if (step.included) step,
        ];
        _contentItems = _deriveContentItems(_pages, _steps);
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final pagesByMemory = _pagesByMemory;
    return Scaffold(
      backgroundColor: colors.appBackground,
      body: SafeArea(
        child: Column(
          children: [
            AppScreenHeader(
              family: AppScreenHeaderFamily.child,
              title: context.l10n.travelBookStudioPageStructure,
              leading: EditorialIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              trailing: EditorialIconButton(
                tooltip: context.l10n.travelBookAddPageTitle,
                onPressed: _busy ? null : _addPage,
                icon: Icons.add_rounded,
                variant: EditorialIconButtonVariant.strong,
              ),
            ),
            if (_busy) const LinearProgressIndicator(minHeight: 3),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        context.l10n.travelBookEditorBookOrganizerHint,
                        style: TextStyle(
                          color: colors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                  if (_leadingFixedPages.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      sliver: SliverToBoxAdapter(
                        child: _OrganizerFixedPages(
                          pages: _leadingFixedPages,
                          theme: widget.theme,
                          localeTag: widget.localeTag,
                          selectedPageId: widget.selectedPageId,
                          onOpen: (page) => Navigator.of(context).pop(page.id),
                          onRemove: _removeFixedPage,
                          enabled: !_busy,
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    sliver: SliverReorderableList(
                      itemCount: _contentItems.length,
                      onReorderItem: _reorderContentItem,
                      onReorderStart: (index) {
                        _activeDragIndex = index;
                        debugPrint(
                          '[TravelBook][organizer.drag.start] '
                          'project=${widget.diagnosticProjectId ?? 'unknown'} '
                          'index=$index count=${_contentItems.length} busy=$_busy',
                        );
                      },
                      onReorderEnd: (index) {
                        debugPrint(
                          '[TravelBook][organizer.drag.end] '
                          'project=${widget.diagnosticProjectId ?? 'unknown'} '
                          'startIndex=${_activeDragIndex ?? -1} endIndex=$index '
                          'busy=$_busy',
                        );
                        _activeDragIndex = null;
                      },
                      itemBuilder: (context, index) {
                        final item = _contentItems[index];
                        final manualPage = item.manualPage;
                        if (manualPage != null) {
                          return _OrganizerManualRow(
                            key: ValueKey(item.key),
                            index: index,
                            page: manualPage,
                            theme: widget.theme,
                            localeTag: widget.localeTag,
                            selected: manualPage.id == widget.selectedPageId,
                            enabled: !_busy,
                            onOpen: () =>
                                Navigator.of(context).pop(manualPage.id),
                            onRemove: () => _removeFixedPage(manualPage),
                          );
                        }
                        final step = item.step!;
                        return _OrganizerChapterRow(
                          key: ValueKey(item.key),
                          index: index,
                          step: step,
                          pages: pagesByMemory[step.memoryId] ?? const [],
                          theme: widget.theme,
                          localeTag: widget.localeTag,
                          enabled: !_busy,
                          onOpen: (page) => Navigator.of(context).pop(page.id),
                          onRemove: _busy
                              ? null
                              : () => _removeMemory(step.memoryId),
                        );
                      },
                    ),
                  ),
                  if (_trailingFixedPages.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 100),
                      sliver: SliverToBoxAdapter(
                        child: _OrganizerFixedPages(
                          pages: _trailingFixedPages,
                          theme: widget.theme,
                          localeTag: widget.localeTag,
                          selectedPageId: widget.selectedPageId,
                          onOpen: (page) => Navigator.of(context).pop(page.id),
                          onRemove: _removeFixedPage,
                          enabled: !_busy,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _addPage,
        icon: const Icon(Icons.add_rounded),
        label: Text(context.l10n.travelBookAddPageTitle),
      ),
    );
  }

  Future<void> _removeMemory(String memoryId) async {
    if (_busy) return;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.travelBookEditorRemoveMemoryTitle),
        content: Text(context.l10n.travelBookEditorRemoveMemorySubtitle),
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
    if (!mounted || confirmed != true) return;
    setState(() => _busy = true);
    try {
      await widget.onRemoveMemory(memoryId);
      final freshPages = await widget.onReloadPages();
      if (mounted) {
        setState(() {
          _steps.removeWhere((step) => step.memoryId == memoryId);
          _queuedMemoryOrder?.remove(memoryId);
          _pages = freshPages;
          _contentItems = _deriveContentItems(_pages, _steps);
        });
      }
    } catch (_) {
      // The parent reports the persistence failure. Keep the chapter visible.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removeFixedPage(TravelBookPage page) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final removed = await widget.onRemovePage(page);
      if (removed && mounted) {
        final freshPages = await widget.onReloadPages();
        if (mounted) {
          setState(() {
            _pages = freshPages;
            _contentItems = _deriveContentItems(_pages, _steps);
          });
        }
      }
    } catch (_) {
      // The parent reports the persistence failure. Keep the organizer open.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _OrganizerFixedPages extends StatelessWidget {
  final List<TravelBookPage> pages;
  final TravelBookThemePack theme;
  final String? localeTag;
  final String? selectedPageId;
  final ValueChanged<TravelBookPage> onOpen;
  final ValueChanged<TravelBookPage> onRemove;
  final bool enabled;

  const _OrganizerFixedPages({
    required this.pages,
    required this.theme,
    this.localeTag,
    required this.selectedPageId,
    required this.onOpen,
    required this.onRemove,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final page in pages)
          _OrganizerPageSectionRow(
            page: page,
            theme: theme,
            localeTag: localeTag,
            selected: page.id == selectedPageId,
            title: context.l10n.travelBookPageKindName(
              TravelBookPageKind.values.byName(page.pageKind),
            ),
            subtitle: null,
            leading: const Icon(Icons.lock_outline_rounded),
            onOpen: () => onOpen(page),
            trailing: IconButton(
              tooltip: context.l10n.travelBookEditorPhotoExclude,
              onPressed: enabled ? () => onRemove(page) : null,
              icon: const Icon(Icons.remove_circle_outline_rounded),
            ),
          ),
      ],
    );
  }
}

class _OrganizerPageSectionRow extends StatelessWidget {
  final TravelBookPage page;
  final TravelBookThemePack theme;
  final String? localeTag;
  final bool selected;
  final String title;
  final String? subtitle;
  final Widget leading;
  final VoidCallback onOpen;
  final Widget? trailing;

  const _OrganizerPageSectionRow({
    required this.page,
    required this.theme,
    this.localeTag,
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.leading,
    required this.onOpen,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final row = Material(
      type: MaterialType.transparency,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? colors.accentWarm.withValues(alpha: .10)
              : colors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? colors.accentWarm : colors.outlineSoft,
          ),
        ),
        child: Row(
          children: [
            SizedBox(width: 48, height: 48, child: Center(child: leading)),
            Expanded(
              child: InkWell(
                onTap: onOpen,
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    SizedBox(
                      width: 108,
                      height: 76,
                      child: TravelBookPageThumbnailWell(
                        child: TravelBookPagePreviewCard(
                          spec: TravelBookPageSpec.fromJsonString(
                            page.specJson,
                          ),
                          theme: theme,
                          localeTag: localeTag,
                          compact: true,
                          bookStyle: true,
                          photoDecodeWidth: 384,
                          aspectRatio: 297 / 210,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
    return row;
  }
}

class _OrganizerChapterRow extends StatelessWidget {
  final int index;
  final TravelBookEditorStepState step;
  final List<TravelBookPage> pages;
  final TravelBookThemePack theme;
  final String? localeTag;
  final bool enabled;
  final ValueChanged<TravelBookPage> onOpen;
  final VoidCallback? onRemove;

  const _OrganizerChapterRow({
    super.key,
    required this.index,
    required this.step,
    required this.pages,
    required this.theme,
    this.localeTag,
    required this.enabled,
    required this.onOpen,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        label: step.title,
        customSemanticsActions: {
          if (index > 0)
            CustomSemanticsAction(label: context.l10n.a11yMoveUp): () {},
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.outlineSoft),
          ),
          child: Row(
            children: [
              if (enabled)
                ReorderableDragStartListener(
                  index: index,
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(Icons.drag_indicator_rounded),
                  ),
                )
              else
                const ExcludeSemantics(
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(
                      Icons.drag_indicator_rounded,
                      color: Colors.black26,
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 76,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: pages.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, pageIndex) => SizedBox(
                          width: 108,
                          child: InkWell(
                            onTap: () => onOpen(pages[pageIndex]),
                            child: TravelBookPageThumbnailWell(
                              child: TravelBookPagePreviewCard(
                                spec: TravelBookPageSpec.fromJsonString(
                                  pages[pageIndex].specJson,
                                ),
                                theme: theme,
                                localeTag: localeTag,
                                compact: true,
                                bookStyle: true,
                                photoDecodeWidth: 384,
                                aspectRatio: 297 / 210,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.l10n.travelBookEditorPhotoExclude,
                onPressed: onRemove,
                icon: const Icon(Icons.remove_circle_outline_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrganizerManualRow extends StatelessWidget {
  final int index;
  final TravelBookPage page;
  final TravelBookThemePack theme;
  final String? localeTag;
  final bool selected;
  final bool enabled;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  const _OrganizerManualRow({
    super.key,
    required this.index,
    required this.page,
    required this.theme,
    this.localeTag,
    required this.selected,
    required this.enabled,
    required this.onOpen,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return _OrganizerPageSectionRow(
      page: page,
      theme: theme,
      localeTag: localeTag,
      selected: selected,
      title: context.l10n.travelBookPageKindName(
        TravelBookPageKind.values.byName(page.pageKind),
      ),
      subtitle: null,
      leading: enabled
          ? ReorderableDragStartListener(
              index: index,
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Icon(Icons.drag_indicator_rounded),
              ),
            )
          : const ExcludeSemantics(
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  Icons.drag_indicator_rounded,
                  color: Colors.black26,
                ),
              ),
            ),
      onOpen: onOpen,
      trailing: IconButton(
        tooltip: context.l10n.travelBookEditorPhotoExclude,
        onPressed: onRemove,
        icon: const Icon(Icons.remove_circle_outline_rounded),
      ),
    );
  }
}
