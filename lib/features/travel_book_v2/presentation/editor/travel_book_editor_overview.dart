import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/design/app_design.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/travel_book_page_spec.dart';
import '../../domain/travel_book_page_spec_editing.dart';
import '../../domain/travel_book_types.dart';
import 'travel_book_editor_book_stage.dart';
import 'travel_book_editor_data.dart';
import 'travel_book_editor_overview_widgets.dart';
import 'travel_book_editor_page_list_tile.dart';
import 'travel_book_editor_support.dart';

/// Travel Book Editor V3 overview.
///
/// The canonical book preview is always the first surface. Primary tools are
/// immediately below it; page-level and advanced controls follow only after
/// the reader has seen the current book.
class TravelBookEditorOverview extends StatelessWidget {
  final TravelBookProject project;
  final List<TravelBookPage> pages;
  final AsyncValue<TravelBookEditorSourceData> sourceAsync;
  final String? selectedPageId;
  final bool enableIntroMotion;
  final bool regenerating;
  final bool reordering;
  final bool addingPage;
  final bool exporting;
  final double exportProgress;
  final Future<void> Function()? onRegenerate;
  final Future<void> Function()? onAddPage;
  final Future<void> Function()? onExport;
  final VoidCallback? onCancelExport;
  final ValueChanged<String> onPageSelected;
  final Future<void> Function(
    int oldIndex,
    int newIndex,
    List<TravelBookPage> pages,
  )
  onReorder;
  final Future<void> Function(TravelBookPage page, TravelBookPageSpec spec)?
  onInspect;

  const TravelBookEditorOverview({
    super.key,
    required this.project,
    required this.pages,
    required this.sourceAsync,
    required this.selectedPageId,
    required this.enableIntroMotion,
    required this.regenerating,
    required this.reordering,
    required this.addingPage,
    required this.exporting,
    required this.exportProgress,
    required this.onRegenerate,
    required this.onAddPage,
    required this.onExport,
    required this.onCancelExport,
    required this.onPageSelected,
    required this.onReorder,
    required this.onInspect,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = travelBookEditorThemeForProject(project);
    final selectedPage = resolveTravelBookEditorSelectedPage(
      pages,
      selectedPageId,
    );
    final selectedSpec = selectedPage == null
        ? null
        : tryParseTravelBookPageSpec(selectedPage.specJson);

    return RefreshIndicator(
      onRefresh: onRegenerate ?? () async {},
      color: AppColorTokens.of(context).visited,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          if (selectedPage != null && selectedSpec != null)
            AnimatedSectionReveal(
              enabled: enableIntroMotion,
              child: TravelBookBookViewerStage(
                pages: pages,
                selectedPageId: selectedPage.id,
                theme: theme,
                localeTag: project.localeTag,
                onPageSelected: onPageSelected,
              ),
            )
          else
            _EmptyBookPreview(message: l10n.travelBookNoPagesGenerated),
          const SizedBox(height: 16),
          AnimatedSectionReveal(
            enabled: enableIntroMotion,
            delay: AppMotion.revealDelay1,
            child: TravelBookEditorActionCard(
              project: project,
              sourceAsync: sourceAsync,
              regenerating: regenerating,
              reordering: reordering,
              addingPage: addingPage,
              exporting: exporting,
              exportProgress: exportProgress,
              onRegenerate: onRegenerate,
              onAddPage: onAddPage,
              onExport: onExport,
              onCancelExport: onCancelExport,
            ),
          ),
          const SizedBox(height: 16),
          if (selectedPage != null && selectedSpec != null)
            AnimatedSectionReveal(
              enabled: enableIntroMotion,
              delay: AppMotion.revealDelay2,
              child: TravelBookSelectedPagePanel(
                page: selectedPage,
                spec: selectedSpec,
                onInspect: onInspect == null
                    ? null
                    : () => onInspect!(selectedPage, selectedSpec),
              ),
            ),
          const SizedBox(height: 16),
          AnimatedSectionReveal(
            enabled: enableIntroMotion,
            delay: AppMotion.revealDelay2,
            child: TravelBookEditorHeroCard(
              project: project,
              pageCount: pages.length,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.travelBookPagesTitle,
                  style: TextStyle(
                    color: AppColorTokens.of(context).textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (reordering)
                Text(
                  l10n.travelBookSavingOrder,
                  style: TextStyle(
                    color: AppColorTokens.of(context).textSecondary,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (pages.isEmpty)
            _EmptyBookPreview(message: l10n.travelBookNoPagesGenerated)
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: pages.length,
              onReorderItem: (oldIndex, newIndex) =>
                  onReorder(oldIndex, newIndex, pages),
              itemBuilder: (context, index) {
                final page = pages[index];
                final spec = tryParseTravelBookPageSpec(page.specJson);
                final selected = selectedPage?.id == page.id;
                return Padding(
                  key: ValueKey(page.id),
                  padding: EdgeInsets.only(
                    bottom: index == pages.length - 1 ? 0 : 12,
                  ),
                  child: TravelBookEditorPageListTile(
                    page: page,
                    spec: spec,
                    theme: theme,
                    localeTag: project.localeTag,
                    selected: selected,
                    index: index,
                    totalPages: pages.length,
                    onTap: () => onPageSelected(page.id),
                    onInspect: onInspect != null && spec != null
                        ? () => onInspect!(page, spec)
                        : null,
                    onMoveUp:
                        index > 1 &&
                            !TravelBookPageKind.values
                                .byName(page.pageKind)
                                .isStructural
                        ? () => onReorder(index, index - 1, pages)
                        : null,
                    onMoveDown:
                        index < pages.length - 2 &&
                            !TravelBookPageKind.values
                                .byName(page.pageKind)
                                .isStructural
                        ? () => onReorder(index, index + 2, pages)
                        : null,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _EmptyBookPreview extends StatelessWidget {
  final String message;

  const _EmptyBookPreview({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 180),
      padding: const EdgeInsets.all(18),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColorTokens.of(context).surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColorTokens.of(context).outlineStrong),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColorTokens.of(context).textSecondary),
      ),
    );
  }
}
