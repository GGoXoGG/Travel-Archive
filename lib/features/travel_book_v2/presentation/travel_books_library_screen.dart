import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_design.dart';
import '../../../core/widgets/app_adaptive_collection.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../app/providers/travel_book_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_editor_state.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_types.dart';
import '../application/travel_book_color_utils.dart';
import '../application/travel_book_reversibility_service.dart';
import 'travel_book_page_preview_card.dart';
import 'travel_book_v2_l10n.dart';

/// A project-first library. It intentionally does not send people back through
/// Trips: a Travel Book can remain meaningful after its source Trip was
/// deleted, and its own title/page preview is the clearest object to browse.
class TravelBooksLibraryScreen extends ConsumerStatefulWidget {
  const TravelBooksLibraryScreen({super.key});

  @override
  ConsumerState<TravelBooksLibraryScreen> createState() =>
      _TravelBooksLibraryScreenState();
}

class _TravelBooksLibraryScreenState
    extends ConsumerState<TravelBooksLibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _createFabExtended = true;

  bool _handleScroll(UserScrollNotification notification) {
    final nextExtended = notification.direction != ScrollDirection.reverse;
    if (_createFabExtended != nextExtended) {
      setState(() => _createFabExtended = nextExtended);
    }
    return false;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _createBook() => context.push('/travel-book/new');

  Future<void> _duplicateBook(TravelBookProject project) async {
    try {
      final duplicate = await ref
          .read(travelBookProjectServiceProvider)
          .duplicateProject(
            projectId: project.id,
            title: context.l10n.travelBookLibraryCopyTitle(project.title),
          );
      if (!mounted) return;
      context.push(
        '/travel-book/projects/${Uri.encodeComponent(duplicate.id)}',
      );
    } catch (_) {
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.travelBookSaveChangesFailed,
      );
    }
  }

  Future<void> _deleteBook(TravelBookProject project) async {
    final l10n = context.l10n;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.travelBookDeleteTitle),
        content: Text(l10n.travelBookDeleteWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonMoveToTrash),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    final result = await ref
        .read(travelBookReversibilityServiceProvider)
        .moveProjectToTrash(project.id);
    if (!mounted) return;
    if (result is OperationSuccess<TrashedTravelBookProject>) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.saved,
        title: l10n.travelBookMovedToTrash,
        actionLabel: l10n.commonUndo,
        onAction: () async {
          await ref
              .read(travelBookReversibilityServiceProvider)
              .restoreProject(result.value.trashEntryId);
        },
      );
      return;
    }
    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.error,
      title: l10n.travelBookDeleteFailed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final projectsAsync = ref.watch(allTravelBookProjectsProvider);
    final showCreateFab = projectsAsync.maybeWhen(
      data: (projects) => projects.isNotEmpty,
      orElse: () => false,
    );

    return Scaffold(
      backgroundColor: colors.appBackground,
      floatingActionButton: showCreateFab
          ? FloatingActionButton.extended(
              key: const ValueKey('travel-books-create-fab'),
              isExtended: _createFabExtended,
              onPressed: _createBook,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.homeTravelBookCreate),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            AppScreenHeader(
              family: AppScreenHeaderFamily.child,
              contentRole: AppContentRole.wide,
              title: l10n.homeTravelBooksTitle,
              leading: const AppRouteLeadingButton(
                fallbackLocation: '/memories',
              ),
              trailing: null,
            ),
            Expanded(
              child: NotificationListener<UserScrollNotification>(
                onNotification: _handleScroll,
                child: MotionFadeSwitcher(
                  duration: MotionDurations.skeletonSwap,
                  beginOffsetY: 0.01,
                  child: projectsAsync.when(
                    data: (projects) {
                      if (projects.isEmpty) {
                        return AppStateView(
                          key: const ValueKey('travel-books-empty'),
                          kind: AppStateKind.empty,
                          title: l10n.travelBooksLibraryEmptyTitle,
                          message: l10n.travelBooksLibraryEmptySubtitle,
                          primaryActionLabel: l10n.homeTravelBookCreate,
                          onPrimaryAction: _createBook,
                        );
                      }

                      final normalizedQuery = _query.trim().toLowerCase();
                      final filteredProjects = normalizedQuery.isEmpty
                          ? projects
                          : projects
                                .where(
                                  (project) =>
                                      project.title.toLowerCase().contains(
                                        normalizedQuery,
                                      ) ||
                                      (project.subtitle?.toLowerCase().contains(
                                            normalizedQuery,
                                          ) ??
                                          false),
                                )
                                .toList(growable: false);

                      return Column(
                        children: [
                          if (projects.length >= 8)
                            AnimatedSectionReveal(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.lg,
                                  AppSpacing.md,
                                  AppSpacing.lg,
                                  AppSpacing.xs,
                                ),
                                child: AppSearchField.inline(
                                  controller: _searchController,
                                  hintText: l10n.travelBooksSearchHint,
                                  clearTooltip: l10n.searchClear,
                                  onChanged: (value) =>
                                      setState(() => _query = value.trim()),
                                  onClear: normalizedQuery.isEmpty
                                      ? null
                                      : () {
                                          _searchController.clear();
                                          setState(() => _query = '');
                                        },
                                ),
                              ),
                            ),
                          Expanded(
                            child: RefreshIndicator(
                              onRefresh: () async =>
                                  ref.invalidate(allTravelBookProjectsProvider),
                              color: colors.primaryActionDark,
                              backgroundColor: colors.surfaceRaised,
                              child: filteredProjects.isEmpty
                                  ? AppStateView(
                                      key: ValueKey(
                                        'travel-books-search-empty-$normalizedQuery',
                                      ),
                                      kind: AppStateKind.filteredEmpty,
                                      title: l10n.travelBooksSearchEmptyTitle,
                                      message:
                                          l10n.travelBooksSearchEmptySubtitle,
                                      primaryActionLabel: l10n.searchClear,
                                      onPrimaryAction: () {
                                        _searchController.clear();
                                        setState(() => _query = '');
                                      },
                                    )
                                  : AppAdaptiveCollection(
                                      key: ValueKey(
                                        'travel-books-list-$normalizedQuery-${filteredProjects.length}',
                                      ),
                                      padding: const EdgeInsets.fromLTRB(
                                        AppSpacing.lg,
                                        AppSpacing.sm,
                                        AppSpacing.lg,
                                        124,
                                      ),
                                      itemCount: filteredProjects.length,
                                      itemBuilder: (context, index, cards) {
                                        final project = filteredProjects[index];
                                        return StaggeredRevealItem(
                                          index: index,
                                          child: _TravelBookLibraryCard(
                                            project: project,
                                            featured:
                                                cards ||
                                                (index == 0 &&
                                                    normalizedQuery.isEmpty),
                                            onDuplicate: () =>
                                                _duplicateBook(project),
                                            onDelete: () =>
                                                _deleteBook(project),
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          ),
                        ],
                      );
                    },
                    loading: () => AppStateView(
                      key: const ValueKey('travel-books-loading'),
                      kind: AppStateKind.loading,
                      title: l10n.homeTravelBooksTitle,
                      message: l10n.commonLoading,
                    ),
                    error: (_, _) => AppStateView(
                      key: const ValueKey('travel-books-error'),
                      kind: AppStateKind.error,
                      title: l10n.commonSomethingWentWrong,
                      message: l10n.commonTryAgainLater,
                      primaryActionLabel: l10n.commonRetry,
                      onPrimaryAction: () =>
                          ref.invalidate(allTravelBookProjectsProvider),
                    ),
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

class _TravelBookLibraryCard extends ConsumerWidget {
  final TravelBookProject project;
  final bool featured;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  const _TravelBookLibraryCard({
    required this.project,
    required this.featured,
    required this.onDuplicate,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final pagesAsync = ref.watch(travelBookPagesProvider(project.id));
    final pages = pagesAsync.maybeWhen(
      data: (items) => items,
      orElse: () => const <TravelBookPage>[],
    );
    final cover = pages.where((page) => page.pageKind == 'cover').firstOrNull;
    final spec = _tryParseBookPageSpec(cover?.specJson);
    final aspectRatio =
        project.formatId == TravelBookFormatId.polarstepsLandscape297x210.name
        ? 297 / 210
        : 210 / 297;
    final subtitle = project.subtitle?.trim();
    final summary = subtitle != null && subtitle.isNotEmpty
        ? subtitle
        : l10n.homeTravelBookPageCount(pages.length);
    final status = TravelBookStatus.values.firstWhere(
      (value) => value.name == project.status,
      orElse: () => TravelBookStatus.draft,
    );
    final editedDate = MaterialLocalizations.of(
      context,
    ).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(project.updatedAt));

    return Semantics(
      button: true,
      label: '${project.title}. $summary',
      child: PressableScale(
        pressedScale: 0.985,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.push(
              '/travel-book/projects/${Uri.encodeComponent(project.id)}',
            ),
            borderRadius: AppRadius.borderLg,
            child: Ink(
              padding: EdgeInsets.all(featured ? AppSpacing.lg : AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.surfaceRaised,
                borderRadius: AppRadius.borderLg,
                border: Border.all(color: colors.outlineSoft),
                boxShadow: AppShadows.softCard,
              ),
              child: featured
                  ? Column(
                      children: [
                        Center(
                          child: _LibraryBookPreview(
                            spec: spec,
                            project: project,
                            aspectRatio: aspectRatio,
                            loading: pagesAsync.isLoading,
                            featured: true,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _LibraryBookDetails(
                                project: project,
                                summary: summary,
                                status: status,
                                editedDate: editedDate,
                                featured: true,
                              ),
                            ),
                            _LibraryMenu(
                              onDuplicate: onDuplicate,
                              onDelete: onDelete,
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        _LibraryBookPreview(
                          spec: spec,
                          project: project,
                          aspectRatio: aspectRatio,
                          loading: pagesAsync.isLoading,
                          featured: false,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _LibraryBookDetails(
                            project: project,
                            summary: summary,
                            status: status,
                            editedDate: editedDate,
                            featured: false,
                          ),
                        ),
                        _LibraryMenu(
                          onDuplicate: onDuplicate,
                          onDelete: onDelete,
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LibraryBookDetails extends StatelessWidget {
  final TravelBookProject project;
  final String summary;
  final TravelBookStatus status;
  final String editedDate;
  final bool featured;

  const _LibraryBookDetails({
    required this.project,
    required this.summary,
    required this.status,
    required this.editedDate,
    required this.featured,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          project.title,
          maxLines: featured ? 3 : 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.cardTitle(
            colors.textPrimary,
          ).copyWith(fontSize: featured ? 22 : 18),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          summary,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodySmall(colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: 7,
          runSpacing: 5,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _LibraryMetaChip(
              label: l10n.travelBookStatusName(status),
              color: status == TravelBookStatus.failed
                  ? colors.error
                  : colors.success,
            ),
            Text(
              '${l10n.travelBookLibraryLastEdited} · $editedDate',
              style: AppTypography.caption(colors.textMuted),
            ),
          ],
        ),
      ],
    );
  }
}

class _LibraryMenu extends StatelessWidget {
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  const _LibraryMenu({required this.onDuplicate, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopupMenuButton<_LibraryAction>(
      tooltip: l10n.travelBookStudioPageActions,
      onSelected: (action) {
        switch (action) {
          case _LibraryAction.duplicate:
            onDuplicate();
          case _LibraryAction.delete:
            onDelete();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: _LibraryAction.duplicate,
          child: Text(l10n.travelBookLibraryDuplicate),
        ),
        PopupMenuItem(
          value: _LibraryAction.delete,
          child: Text(l10n.commonDelete),
        ),
      ],
    );
  }
}

class _LibraryBookPreview extends StatelessWidget {
  final TravelBookPageSpec? spec;
  final TravelBookProject project;
  final double aspectRatio;
  final bool loading;
  final bool featured;

  const _LibraryBookPreview({
    required this.spec,
    required this.project,
    required this.aspectRatio,
    required this.loading,
    required this.featured,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final height = featured
        ? (aspectRatio >= 1 ? 150.0 : 190.0)
        : (aspectRatio >= 1 ? 76.0 : 106.0);
    final width = height * aspectRatio;
    return SizedBox(
      width: featured ? 280 : 112,
      height: featured ? 200 : 112,
      child: Align(
        alignment: featured ? Alignment.center : Alignment.centerLeft,
        child: SizedBox(
          width: width,
          height: height,
          child: spec == null
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surfaceSoft,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: colors.outlineSoft),
                  ),
                  child: Center(
                    child: loading
                        ? SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.primaryActionDark,
                            ),
                          )
                        : Icon(
                            Icons.auto_stories_outlined,
                            color: colors.iconMuted,
                          ),
                  ),
                )
              : TravelBookPagePreviewCard(
                  spec: spec!,
                  theme: _libraryThemeFor(project),
                  localeTag: project.localeTag,
                  compact: true,
                  bookStyle: true,
                  aspectRatio: aspectRatio,
                ),
        ),
      ),
    );
  }
}

class _LibraryMetaChip extends StatelessWidget {
  final String label;
  final Color color;

  const _LibraryMetaChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

enum _LibraryAction { duplicate, delete }

TravelBookPageSpec? _tryParseBookPageSpec(String? source) {
  if (source == null || source.trim().isEmpty) return null;
  try {
    return TravelBookPageSpec.fromJsonString(source);
  } on FormatException {
    return null;
  } on ArgumentError {
    return null;
  }
}

TravelBookThemePack _libraryThemeFor(TravelBookProject project) {
  final themeId = TravelBookThemeId.values.firstWhere(
    (value) => value.name == project.themeId,
    orElse: () => TravelBookThemeId.modernMagazine,
  );
  final formatId = TravelBookFormatId.values.firstWhere(
    (value) => value.name == project.formatId,
    orElse: () => TravelBookFormatId.polarstepsLandscape297x210,
  );
  final colorId = TravelBookThemeColorId.values.firstWhere(
    (value) => value.name == project.themeColorId,
    orElse: () => TravelBookThemeColorId.oceanBlue,
  );
  final base = resolveTravelBookThemePack(
    baseThemeId: themeId,
    formatId: formatId,
    themeColorId: colorId,
  );
  try {
    final source = project.editorStateJson;
    if (source == null || source.trim().isEmpty) return base;
    final settings = TravelBookEditorState.fromJsonString(source).settings;
    return withTravelBookPageColors(
      base,
      pageBackgroundColorHex: settings.pageBackgroundColorHex,
      textColorHex: settings.textColorHex,
      allowLowContrastText: settings.allowLowContrastText,
    );
  } on Object {
    return base;
  }
}

extension on Iterable<TravelBookPage> {
  TravelBookPage? get firstOrNull {
    final iterator = this.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }
}
