import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/travel_book_providers.dart';
import '../../../../app/design/app_design.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_modal_sheet.dart';
import '../../../../core/database/app_database.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/travel_book_source_service.dart';
import '../../domain/travel_book_editor_state.dart';
import '../../domain/travel_book_page_spec.dart';
import '../../domain/travel_book_types.dart';
import 'travel_book_editor_data.dart';
import 'travel_book_editor_support.dart';

sealed class TravelBookAddPageResult {
  const TravelBookAddPageResult();
}

final class TravelBookAddPageCreated extends TravelBookAddPageResult {
  const TravelBookAddPageCreated({required this.pageId, required this.kind});

  final String pageId;
  final TravelBookAddedPageKind kind;
}

final class TravelBookAddPageCancelled extends TravelBookAddPageResult {
  const TravelBookAddPageCancelled();
}

enum _TravelBookAddPageAction { memory, quote, cover, summary, map, ending }

enum TravelBookAddedPageKind { memory, quote, cover, summary, map, ending }

Future<TravelBookAddPageResult> showTravelBookAddPageFlow({
  required BuildContext context,
  required WidgetRef ref,
  required TravelBookProject project,
  required TravelBookEditorSourceData sourceData,
  required List<TravelBookPage> pages,
}) async {
  final editorState = await ref
      .read(travelBookProjectServiceProvider)
      .getEditorState(project.id);
  final sourceService = ref.read(travelBookSourceServiceProvider);
  final allMemories = await sourceService.loadAllMemories(
    localeTag: project.localeTag,
  );
  final availableMemories = allMemories
      .where(
        (memory) => !editorState.steps.any(
          (step) => step.memoryId == memory.id && step.included,
        ),
      )
      .toList(growable: false);
  final visibleTemplates = <TravelBookTemplateId>{
    for (final page in pages)
      TravelBookPageSpec.fromJsonString(page.specJson).templateId,
  };
  if (!context.mounted) return const TravelBookAddPageCancelled();
  final action = await showAppModalBottomSheet<_TravelBookAddPageAction>(
    context: context,
    backgroundColor: AppColorTokens.of(context).surface,
    builder: (context) => _TravelBookAddPageSheet(
      canAddMemory: availableMemories.isNotEmpty,
      canAddCover: !visibleTemplates.contains(TravelBookTemplateId.coverHero),
      canAddSummary: !visibleTemplates.contains(
        TravelBookTemplateId.summaryEditorial,
      ),
      canAddMap:
          !visibleTemplates.contains(TravelBookTemplateId.summaryWorldMap) &&
          (editorState.excludedGeneratedTemplateIds.contains(
                TravelBookTemplateId.summaryWorldMap,
              ) ||
              (!project.mapPagesEnabled &&
                  sourceData.memories
                          .where((memory) => memory.hasCoordinates)
                          .length >=
                      2)),
      canAddEnding: !editorState.settings.showClosingPage,
    ),
  );
  if (!context.mounted || action == null) {
    return const TravelBookAddPageCancelled();
  }

  TravelBookEditorSourceData? addMemorySource;
  if (action == _TravelBookAddPageAction.memory) {
    final photosByMemory = await sourceService.loadPhotosForMemoryIds(
      availableMemories.map((memory) => memory.id),
    );
    addMemorySource = TravelBookEditorSourceData(
      memories: availableMemories,
      photosByMemory: photosByMemory,
    );
  }
  if (!context.mounted) return const TravelBookAddPageCancelled();

  return switch (action) {
    _TravelBookAddPageAction.memory => _addManualMemoryPage(
      context: context,
      ref: ref,
      project: project,
      sourceData: addMemorySource!,
      availableMemories: availableMemories,
    ),
    _TravelBookAddPageAction.quote => _addManualQuotePage(
      context: context,
      ref: ref,
      project: project,
      settings: editorState.settings,
    ),
    _TravelBookAddPageAction.cover => _restoreGeneratedPage(
      ref: ref,
      project: project,
      templateId: TravelBookTemplateId.coverHero,
      kind: TravelBookAddedPageKind.cover,
    ),
    _TravelBookAddPageAction.summary => _restoreGeneratedPage(
      ref: ref,
      project: project,
      templateId: TravelBookTemplateId.summaryEditorial,
      kind: TravelBookAddedPageKind.summary,
    ),
    _TravelBookAddPageAction.map => _restoreGeneratedPage(
      ref: ref,
      project: project,
      templateId: TravelBookTemplateId.summaryWorldMap,
      kind: TravelBookAddedPageKind.map,
      enableMapPages: true,
    ),
    _TravelBookAddPageAction.ending => _addEndingPage(
      ref: ref,
      project: project,
    ),
  };
}

Future<TravelBookAddPageResult> _restoreGeneratedPage({
  required WidgetRef ref,
  required TravelBookProject project,
  required TravelBookTemplateId templateId,
  required TravelBookAddedPageKind kind,
  bool enableMapPages = false,
}) async {
  final service = ref.read(travelBookProjectServiceProvider);
  await service.includeGeneratedTemplate(project.id, templateId);
  if (enableMapPages) {
    await service.updateMapPagesEnabled(project.id, true);
  }
  await service.regenerateProject(project.id);
  final matchingPages = (await service.getPages(project.id))
      .where((candidate) {
        return TravelBookPageSpec.fromJsonString(
              candidate.specJson,
            ).templateId ==
            templateId;
      })
      .toList(growable: false);
  if (matchingPages.isEmpty) {
    throw StateError('The requested generated page is unavailable.');
  }
  return TravelBookAddPageCreated(pageId: matchingPages.first.id, kind: kind);
}

Future<TravelBookAddPageResult> _addEndingPage({
  required WidgetRef ref,
  required TravelBookProject project,
}) async {
  final service = ref.read(travelBookProjectServiceProvider);
  final state = await service.getEditorState(project.id);
  await service.updateBookSettings(
    project.id,
    state.settings.copyWith(showClosingPage: true),
  );
  await service.regenerateProject(project.id);
  final ending = (await service.getPages(
    project.id,
  )).lastWhere((page) => page.pageKind == TravelBookPageKind.back.name);
  return TravelBookAddPageCreated(
    pageId: ending.id,
    kind: TravelBookAddedPageKind.ending,
  );
}

Future<TravelBookAddPageResult> _addManualMemoryPage({
  required BuildContext context,
  required WidgetRef ref,
  required TravelBookProject project,
  required TravelBookEditorSourceData sourceData,
  required List<SourceMemory> availableMemories,
}) async {
  final memory = await showAppModalBottomSheet<SourceMemory>(
    context: context,
    backgroundColor: AppColorTokens.of(context).surface,
    builder: (context) => _MemoryPickerSheet(
      memories: availableMemories,
      photosByMemory: sourceData.photosByMemory,
    ),
  );
  if (!context.mounted || memory == null) {
    return const TravelBookAddPageCancelled();
  }

  final service = ref.read(travelBookProjectServiceProvider);
  await service.addMemoryToBook(project.id, memoryId: memory.id);
  await service.regenerateProject(project.id);
  final page = (await service.getPages(
    project.id,
  )).firstWhere((page) => page.memoryId == memory.id);
  return TravelBookAddPageCreated(
    pageId: page.id,
    kind: TravelBookAddedPageKind.memory,
  );
}

Future<TravelBookAddPageResult> _addManualQuotePage({
  required BuildContext context,
  required WidgetRef ref,
  required TravelBookProject project,
  required TravelBookBookSettings settings,
}) async {
  final controller = TextEditingController();
  try {
    final quote = await showAppDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColorTokens.of(context).surface,
        title: Text(
          context.l10n.travelBookAddTextPageDialogTitle,
          style: TextStyle(color: AppColorTokens.of(context).textPrimary),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 5,
          style: TextStyle(color: AppColorTokens.of(context).textPrimary),
          decoration: InputDecoration(
            hintText: context.l10n.travelBookAddTextPageDialogHint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(context.l10n.travelBookAddPageButton),
          ),
        ],
      ),
    );
    if (!context.mounted || quote == null) {
      return const TravelBookAddPageCancelled();
    }

    final spec = TravelBookPageSpec(
      pageKind: TravelBookPageKind.quote,
      templateId: TravelBookTemplateId.quoteSimple,
      blocks: [
        travelBookEditorContentBackground(project, settings: settings),
        TextBlock(
          field: 'quote',
          generatedValue: quote.isEmpty
              ? context.l10n.travelBookAddTextPageDialogHint
              : quote,
        ),
      ],
    );

    return await _insertManualPage(
      ref: ref,
      project: project,
      spec: spec,
      kind: TravelBookAddedPageKind.quote,
    );
  } finally {
    controller.dispose();
  }
}

Future<TravelBookAddPageResult> _insertManualPage({
  required WidgetRef ref,
  required TravelBookProject project,
  required TravelBookPageSpec spec,
  required TravelBookAddedPageKind kind,
  String? memoryId,
}) async {
  final inserted = await ref
      .read(travelBookProjectServiceProvider)
      .addManualPage(projectId: project.id, spec: spec, memoryId: memoryId);
  return TravelBookAddPageCreated(pageId: inserted.id, kind: kind);
}

class _TravelBookAddPageSheet extends StatelessWidget {
  final bool canAddMemory;
  final bool canAddCover;
  final bool canAddSummary;
  final bool canAddMap;
  final bool canAddEnding;

  const _TravelBookAddPageSheet({
    required this.canAddMemory,
    required this.canAddCover,
    required this.canAddSummary,
    required this.canAddMap,
    required this.canAddEnding,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .76,
          ),
          child: Column(
            children: [
              Text(
                l10n.travelBookAddPageTitle,
                style: TextStyle(
                  color: AppColorTokens.of(context).textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    _AddPageOption(
                      title: l10n.travelBookAddMemoryPageTitle,
                      subtitle: canAddMemory
                          ? l10n.travelBookAddMemoryPageSubtitle
                          : l10n.travelBookAddMemoryPageDisabledSubtitle,
                      icon: Icons.photo_library_outlined,
                      enabled: canAddMemory,
                      onTap: () => Navigator.of(
                        context,
                      ).pop(_TravelBookAddPageAction.memory),
                    ),
                    if (canAddCover) ...[
                      const SizedBox(height: 10),
                      _AddPageOption(
                        title: l10n.travelBookPageKindCover,
                        subtitle: l10n.travelBookAddCoverPageSubtitle,
                        icon: Icons.menu_book_outlined,
                        enabled: true,
                        onTap: () => Navigator.of(
                          context,
                        ).pop(_TravelBookAddPageAction.cover),
                      ),
                    ],
                    if (canAddSummary) ...[
                      const SizedBox(height: 10),
                      _AddPageOption(
                        title: l10n.travelBookPageKindSummary,
                        subtitle: l10n.travelBookAddSummaryPageSubtitle,
                        icon: Icons.insights_outlined,
                        enabled: true,
                        onTap: () => Navigator.of(
                          context,
                        ).pop(_TravelBookAddPageAction.summary),
                      ),
                    ],
                    if (canAddMap) ...[
                      const SizedBox(height: 10),
                      _AddPageOption(
                        title: l10n.travelBookPageKindMap,
                        subtitle: l10n.travelBookAddMapPageSubtitle,
                        icon: Icons.map_outlined,
                        enabled: true,
                        onTap: () => Navigator.of(
                          context,
                        ).pop(_TravelBookAddPageAction.map),
                      ),
                    ],
                    const SizedBox(height: 10),
                    _AddPageOption(
                      title: l10n.travelBookAddTextPageTitle,
                      subtitle: l10n.travelBookAddTextPageSubtitle,
                      icon: Icons.format_quote_outlined,
                      enabled: true,
                      onTap: () => Navigator.of(
                        context,
                      ).pop(_TravelBookAddPageAction.quote),
                    ),
                    if (canAddEnding) ...[
                      const SizedBox(height: 10),
                      _AddPageOption(
                        title: l10n.travelBookEditorAddEnding,
                        subtitle: l10n.travelBookEditorEndingPageDescription,
                        icon: Icons.auto_stories_outlined,
                        enabled: true,
                        onTap: () => Navigator.of(
                          context,
                        ).pop(_TravelBookAddPageAction.ending),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddPageOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _AddPageOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColorTokens.of(context).surfaceSoft,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColorTokens.of(context).outlineStrong),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColorTokens.of(context).visited),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: AppColorTokens.of(context).textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: AppColorTokens.of(context).textSecondary,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemoryPickerSheet extends StatelessWidget {
  final List<SourceMemory> memories;
  final Map<String, List<SourcePhoto>> photosByMemory;

  const _MemoryPickerSheet({
    required this.memories,
    required this.photosByMemory,
  });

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
                      l10n.travelBookChooseMemory,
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
                itemCount: memories.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final memory = memories[index];
                  final photoCount =
                      (photosByMemory[memory.id] ?? const <SourcePhoto>[])
                          .length;
                  return InkWell(
                    onTap: () => Navigator.of(context).pop(memory),
                    borderRadius: BorderRadius.circular(18),
                    child: Ink(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColorTokens.of(context).surfaceSoft,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColorTokens.of(context).outlineStrong,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            memory.displayTitle,
                            style: TextStyle(
                              color: AppColorTokens.of(context).textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            memory.locationLabel.isEmpty
                                ? l10n.travelBookPhotoCount(photoCount)
                                : '${memory.locationLabel} • ${l10n.travelBookPhotoCount(photoCount)}',
                            style: TextStyle(
                              color: AppColorTokens.of(context).textSecondary,
                              fontSize: 12,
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
