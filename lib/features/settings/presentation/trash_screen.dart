import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../app/providers/trash_providers.dart';
import '../../../core/trash/trash_service.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';

class TrashScreen extends ConsumerStatefulWidget {
  const TrashScreen({super.key});

  @override
  ConsumerState<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends ConsumerState<TrashScreen> {
  final Set<String> _selectedIds = <String>{};
  bool _selecting = false;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final items = ref.watch(trashItemsProvider);
    final visibleItems = items.maybeWhen(
      data: (value) => value,
      orElse: () => const <TrashItem>[],
    );
    final selectedItems = visibleItems
        .where((item) => _selectedIds.contains(item.id))
        .toList(growable: false);

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selecting) _leaveSelection();
      },
      child: Scaffold(
        backgroundColor: colors.appBackground,
        bottomNavigationBar: _selecting
            ? _SelectionBar(
                selectedCount: selectedItems.length,
                restorableCount: selectedItems
                    .where((item) => item.isRestorable)
                    .length,
                busy: _busy,
                onRestore: () => _restoreSelected(selectedItems),
                onDelete: () => _deleteSelected(selectedItems),
              )
            : null,
        body: AppContentFrame(
          role: AppContentRole.explorer,
          child: SafeArea(
            child: Column(
              children: [
                AppScreenHeader(
                  family: AppScreenHeaderFamily.child,
                  title: _selecting
                      ? l10n.trashSelectedCount(selectedItems.length)
                      : l10n.trashTitle,
                  leading: _selecting
                      ? EditorialIconButton(
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).closeButtonTooltip,
                          icon: Icons.close_rounded,
                          onPressed: _busy ? null : _leaveSelection,
                        )
                      : const AppRouteLeadingButton(
                          fallbackLocation: '/settings',
                        ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: _toolbarActions(context, visibleItems),
                  ),
                ),
                Expanded(
                  child: items.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) =>
                        Center(child: Text(l10n.commonTryAgainLater)),
                    data: (value) => value.isEmpty
                        ? const _EmptyTrash()
                        : RefreshIndicator(
                            onRefresh: () async =>
                                ref.invalidate(trashItemsProvider),
                            child: ListView.separated(
                              physics: appAdaptiveScrollPhysics(
                                context,
                                parent: const AlwaysScrollableScrollPhysics(),
                              ),
                              padding: EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                AppSpacing.md,
                                AppSpacing.lg,
                                _selecting ? 128 : AppSpacing.xxxl,
                              ),
                              itemCount: value.length + 1,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: AppSpacing.sm),
                              itemBuilder: (context, index) {
                                if (index == 0) {
                                  return _TrashIntro(itemCount: value.length);
                                }
                                final item = value[index - 1];
                                return _TrashCard(
                                  item: item,
                                  selected: _selectedIds.contains(item.id),
                                  selecting: _selecting,
                                  onPressed: () => _toggle(item.id),
                                  onLongPress: () => _toggle(item.id),
                                );
                              },
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _toolbarActions(
    BuildContext context,
    List<TrashItem> visibleItems,
  ) {
    if (visibleItems.isEmpty) return const <Widget>[];
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    if (_selecting) {
      final allSelected = _selectedIds.length == visibleItems.length;
      return [
        TextButton(
          onPressed: _busy
              ? null
              : () => setState(() {
                  if (allSelected) {
                    _selectedIds.clear();
                  } else {
                    _selectedIds
                      ..clear()
                      ..addAll(visibleItems.map((item) => item.id));
                  }
                }),
          child: Text(
            allSelected ? l10n.trashDeselectAll : l10n.trashSelectAll,
          ),
        ),
        const SizedBox(width: AppSpacing.xxs),
      ];
    }
    return [
      TextButton(
        onPressed: _busy
            ? null
            : () => setState(() {
                _selecting = true;
                _selectedIds.clear();
              }),
        child: Text(l10n.trashSelect),
      ),
      PopupMenuButton<_TrashToolbarAction>(
        tooltip: l10n.trashMoreOptions,
        icon: const Icon(Icons.more_horiz_rounded),
        onSelected: (_) => _empty(visibleItems),
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _TrashToolbarAction.empty,
            child: Row(
              children: [
                Icon(Icons.delete_forever_outlined, color: colors.error),
                const SizedBox(width: AppSpacing.sm),
                Text(l10n.trashEmpty, style: TextStyle(color: colors.error)),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(width: AppSpacing.xxs),
    ];
  }

  void _toggle(String id) {
    if (_busy) return;
    setState(() {
      _selecting = true;
      if (!_selectedIds.add(id)) _selectedIds.remove(id);
    });
  }

  void _leaveSelection() {
    setState(() {
      _selecting = false;
      _selectedIds.clear();
    });
  }

  Future<void> _restoreSelected(List<TrashItem> selected) async {
    final restorable = selected
        .where((item) => item.isRestorable)
        .toList(growable: false);
    if (_busy || restorable.isEmpty) return;
    setState(() => _busy = true);
    final result = await ref
        .read(trashServiceProvider)
        .restoreSelected(restorable);
    ref.invalidate(trashItemsProvider);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _selecting = false;
      _selectedIds.clear();
    });
    AppFeedback.showStatus(
      context,
      kind: result.hasFailures
          ? AppFeedbackKind.blocked
          : AppFeedbackKind.saved,
      title: result.hasFailures
          ? context.l10n.trashRestorePartial(result.restored, result.failed)
          : context.l10n.trashRestoredCount(result.restored),
    );
  }

  Future<void> _deleteSelected(List<TrashItem> selected) async {
    if (_busy || selected.isEmpty) return;
    final l10n = context.l10n;
    final confirmed = await _confirmDelete(
      title: l10n.trashDeleteSelectedTitle(selected.length),
      message: l10n.trashDeleteSelectedMessage,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final result = await ref
        .read(trashServiceProvider)
        .deleteSelected(selected);
    ref.invalidate(trashItemsProvider);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _selecting = false;
      _selectedIds.clear();
    });
    _showDeleteResult(result, selected.length);
  }

  Future<void> _empty(List<TrashItem> items) async {
    if (_busy) return;
    final l10n = context.l10n;
    final confirmed = await _confirmDelete(
      title: l10n.trashEmptyConfirmTitle(items.length),
      message: l10n.trashEmptyConfirmMessage,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final result = await ref.read(trashServiceProvider).empty(items);
    ref.invalidate(trashItemsProvider);
    if (!mounted) return;
    setState(() => _busy = false);
    _showDeleteResult(result, items.length);
  }

  Future<bool?> _confirmDelete({
    required String title,
    required String message,
  }) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    return showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(Icons.delete_forever_outlined, color: colors.error),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: colors.error),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.trashDeletePermanently),
          ),
        ],
      ),
    );
  }

  void _showDeleteResult(TrashBatchResult result, int requested) {
    final l10n = context.l10n;
    if (!result.hasFailures && result.deleted == requested) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.saved,
        title: l10n.trashDeletedCount(result.deleted),
      );
      return;
    }
    AppFeedback.showStatus(
      context,
      kind: result.deleted > 0
          ? AppFeedbackKind.blocked
          : AppFeedbackKind.error,
      title: l10n.trashDeletePartial(result.deleted, result.remaining),
    );
  }
}

class _TrashIntro extends StatelessWidget {
  const _TrashIntro({required this.itemCount});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.planned.withValues(alpha: 0.09),
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: colors.planned.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TrashIconBadge(
            icon: Icons.history_rounded,
            tone: colors.planned,
            size: 40,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.trashItemCount(itemCount),
                  style: AppTypography.cardTitle(colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  context.l10n.trashRetentionSummary,
                  style: AppTypography.bodySmall(colors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTrash extends StatelessWidget {
  const _EmptyTrash();

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TrashIconBadge(
              icon: Icons.delete_outline_rounded,
              tone: colors.visited,
              size: 64,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              context.l10n.trashEmptyTitle,
              style: AppTypography.sectionTitle(colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.l10n.trashEmptyBody,
              textAlign: TextAlign.center,
              style: AppTypography.body(colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrashCard extends StatelessWidget {
  const _TrashCard({
    required this.item,
    required this.selected,
    required this.selecting,
    required this.onPressed,
    required this.onLongPress,
  });

  final TrashItem item;
  final bool selected;
  final bool selecting;
  final VoidCallback onPressed;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final tone = _toneFor(context, item.kind);
    return Semantics(
      selected: selected,
      button: true,
      label: '${_titleFor(context, item)}, ${_kindLabel(context, item.kind)}',
      child: Material(
        color: selected ? tone.withValues(alpha: 0.09) : colors.surfaceRaised,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderLg,
          side: BorderSide(
            color: selected ? tone.withValues(alpha: 0.38) : colors.outlineSoft,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _TrashIconBadge(
                      icon: _iconFor(item.kind),
                      tone: tone,
                      size: 46,
                    ),
                    if (selecting)
                      PositionedDirectional(
                        end: -5,
                        bottom: -5,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: selected ? tone : colors.surfaceRaised,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected ? tone : colors.outlineStrong,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Icon(
                              selected ? Icons.check_rounded : Icons.circle,
                              size: 14,
                              color: selected
                                  ? colors.primaryActionForeground
                                  : Colors.transparent,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _kindLabel(context, item.kind).toUpperCase(),
                        style: AppTypography.caption(tone).copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.45,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        _titleFor(context, item),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle(colors.textPrimary),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _retentionLabel(context, item),
                        style: AppTypography.bodySmall(
                          item.state == TrashItemState.restorable
                              ? colors.textSecondary
                              : colors.warning,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!selecting)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Icon(
                      Icons.circle_outlined,
                      size: 22,
                      color: colors.iconMuted,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _retentionLabel(BuildContext context, TrashItem item) {
    if (item.state == TrashItemState.corruptSnapshot ||
        item.state == TrashItemState.unknownEntityKind) {
      return context.l10n.trashRecoveryRequired;
    }
    if (item.state == TrashItemState.expiredPendingPurge) {
      return context.l10n.trashPendingPermanentDeletion;
    }
    final difference = item.purgeAfter.difference(DateTime.now());
    final days = math.max(1, (difference.inMinutes / (24 * 60)).ceil());
    return context.l10n.trashDaysRemaining(days);
  }
}

class _TrashIconBadge extends StatelessWidget {
  const _TrashIconBadge({
    required this.icon,
    required this.tone,
    required this.size,
  });

  final IconData icon;
  final Color tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(size * 0.30),
      ),
      child: Icon(icon, color: tone, size: size * 0.48),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.selectedCount,
    required this.restorableCount,
    required this.busy,
    required this.onRestore,
    required this.onDelete,
  });

  final int selectedCount;
  final int restorableCount;
  final bool busy;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return SafeArea(
      top: false,
      child: Material(
        color: colors.surfaceRaised,
        elevation: 8,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy || restorableCount == 0 ? null : onRestore,
                  icon: const Icon(Icons.restore_rounded),
                  label: Text(context.l10n.trashRestore),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: colors.error),
                  onPressed: busy || selectedCount == 0 ? null : onDelete,
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: Text(context.l10n.trashDeletePermanently),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _kindLabel(BuildContext context, TrashItemKind kind) => switch (kind) {
  TrashItemKind.memory => context.l10n.trashKindMemory,
  TrashItemKind.memoryPhoto => context.l10n.trashKindPhoto,
  TrashItemKind.trip => context.l10n.trashKindTrip,
  TrashItemKind.userPoi => context.l10n.trashKindPlace,
  TrashItemKind.travelBookProject => context.l10n.trashKindTravelBook,
  TrashItemKind.travelBookPage => context.l10n.trashKindTravelBookPage,
  TrashItemKind.unknown => context.l10n.trashKindUnknown,
};

String _titleFor(BuildContext context, TrashItem item) {
  final title = item.title?.trim();
  if (title != null && title.isNotEmpty) return title;
  if (item.state == TrashItemState.corruptSnapshot ||
      item.state == TrashItemState.unknownEntityKind) {
    return context.l10n.trashRecoveryRequired;
  }
  return switch (item.kind) {
    TrashItemKind.memory => context.l10n.trashUntitledMemory,
    TrashItemKind.memoryPhoto => context.l10n.trashUntitledPhoto,
    TrashItemKind.trip => context.l10n.trashUntitledTrip,
    TrashItemKind.userPoi => context.l10n.trashUntitledPlace,
    TrashItemKind.travelBookProject => context.l10n.trashUntitledTravelBook,
    TrashItemKind.travelBookPage => context.l10n.trashUntitledTravelBookPage,
    TrashItemKind.unknown => context.l10n.trashRecoveryRequired,
  };
}

IconData _iconFor(TrashItemKind kind) => switch (kind) {
  TrashItemKind.memory => Icons.auto_stories_outlined,
  TrashItemKind.memoryPhoto => Icons.photo_outlined,
  TrashItemKind.trip => Icons.luggage_outlined,
  TrashItemKind.userPoi => Icons.place_outlined,
  TrashItemKind.travelBookProject ||
  TrashItemKind.travelBookPage => Icons.menu_book_outlined,
  TrashItemKind.unknown => Icons.warning_amber_outlined,
};

Color _toneFor(BuildContext context, TrashItemKind kind) {
  final colors = AppColorTokens.of(context);
  return switch (kind) {
    TrashItemKind.memory => colors.visited,
    TrashItemKind.memoryPhoto => colors.planned,
    TrashItemKind.trip => colors.accentWarm,
    TrashItemKind.userPoi => colors.wishlist,
    TrashItemKind.travelBookProject ||
    TrashItemKind.travelBookPage => colors.warning,
    TrashItemKind.unknown => colors.error,
  };
}

enum _TrashToolbarAction { empty }
