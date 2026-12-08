import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/design/app_design.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/travel_book_page_spec.dart';
import '../../domain/travel_book_types.dart';
import '../travel_book_color_utils.dart';
import '../travel_book_v2_l10n.dart';
import 'travel_book_editor_book_stage.dart';
import 'travel_book_editor_data.dart';
import 'travel_book_editor_support.dart';

class TravelBookEditorHeroCard extends StatelessWidget {
  final TravelBookProject project;
  final int pageCount;

  const TravelBookEditorHeroCard({
    super.key,
    required this.project,
    required this.pageCount,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = travelBookEditorThemeForProject(project);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: travelBookColorFromHex(theme.colors.coverBackground),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColorTokens.of(context).outlineStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            project.title,
            style: TextStyle(
              color: travelBookColorFromHex(theme.colors.coverText),
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (project.subtitle != null &&
              project.subtitle!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              project.subtitle!.trim(),
              style: TextStyle(
                color: travelBookColorFromHex(
                  theme.colors.coverText,
                ).withValues(alpha: 0.8),
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroMetaChip(
                label: l10n.travelBookPageCountChip(pageCount),
                textColor: travelBookColorFromHex(theme.colors.coverText),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class TravelBookStepMetaBadge extends StatelessWidget {
  final String label;

  const TravelBookStepMetaBadge({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColorTokens.of(context).appBackground,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColorTokens.of(context).outlineStrong),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: AppColorTokens.of(context).textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _HeroMetaChip extends StatelessWidget {
  final String label;
  final Color textColor;

  const _HeroMetaChip({required this.label, required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class TravelBookEditorActionCard extends StatelessWidget {
  final TravelBookProject project;
  final AsyncValue<TravelBookEditorSourceData> sourceAsync;
  final bool regenerating;
  final bool reordering;
  final bool addingPage;
  final bool exporting;
  final double exportProgress;
  final VoidCallback? onRegenerate;
  final VoidCallback? onAddPage;
  final VoidCallback? onExport;
  final VoidCallback? onCancelExport;

  const TravelBookEditorActionCard({
    super.key,
    required this.project,
    required this.sourceAsync,
    required this.regenerating,
    required this.reordering,
    required this.addingPage,
    required this.exporting,
    required this.exportProgress,
    required this.onRegenerate,
    required this.onAddPage,
    required this.onExport,
    required this.onCancelExport,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = TravelBookStatus.values.byName(project.status);
    final statusColor = switch (status) {
      TravelBookStatus.ready => AppColorTokens.of(context).visited,
      TravelBookStatus.generating => AppColorTokens.of(context).planned,
      TravelBookStatus.exporting => AppColorTokens.of(context).planned,
      TravelBookStatus.failed => AppColorTokens.of(context).error,
      TravelBookStatus.draft => AppColorTokens.of(context).textMuted,
    };

    final sourceSubtitle = sourceAsync.when(
      data: (source) => l10n.travelBookSelectedMemoriesPhotosReady(
        source.memories.length,
        source.totalPhotoCount,
      ),
      loading: () => l10n.travelBookLoadingSelectedMemories,
      error: (error, stackTrace) => l10n.travelBookSourceMemoriesLoadFailed,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColorTokens.of(context).surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColorTokens.of(context).outlineStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  l10n.travelBookStatusName(status),
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              if (reordering)
                Icon(
                  Icons.swap_vert_rounded,
                  color: AppColorTokens.of(context).textMuted,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            sourceSubtitle,
            style: TextStyle(
              color: AppColorTokens.of(context).textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: regenerating || exporting ? null : onRegenerate,
                  icon: regenerating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                  label: Text(l10n.travelBookRegenerateAll),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: addingPage || exporting ? null : onAddPage,
                  icon: addingPage
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_rounded),
                  label: Text(l10n.travelBookAddPageButton),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: exporting ? null : onExport,
              icon: exporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.picture_as_pdf_outlined),
              label: Text(
                exporting ? l10n.travelBookSavingPdf : l10n.travelBookExportPdf,
              ),
            ),
          ),
          if (exporting) ...[
            const SizedBox(height: 8),
            AppFeedback.progress(
              label: l10n.exportPdfProgress((exportProgress * 100).round()),
              value: exportProgress,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onCancelExport,
                icon: const Icon(Icons.close_rounded),
                label: Text(l10n.commonCancel),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class TravelBookSelectedPagePanel extends StatelessWidget {
  final TravelBookPage page;
  final TravelBookPageSpec spec;
  final VoidCallback? onInspect;

  const TravelBookSelectedPagePanel({
    super.key,
    required this.page,
    required this.spec,
    required this.onInspect,
  });

  @override
  Widget build(BuildContext context) {
    final title = travelBookEditorPageTitle(context, spec);
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: AppColorTokens.of(context).textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            TravelBookEditorInfoPill(
              icon: Icons.article_outlined,
              label: travelBookEditorPageMetaLabel(context, page, spec),
            ),
            if (page.isManual)
              TravelBookEditorInfoPill(
                icon: Icons.edit_note_rounded,
                label: context.l10n.travelBookManualTag,
                accentColor: AppColorTokens.of(context).planned,
              ),
          ],
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 680;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColorTokens.of(context).surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColorTokens.of(context).outlineStrong),
          ),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    info,
                    const SizedBox(height: 12),
                    FilledButton.tonalIcon(
                      onPressed: onInspect,
                      icon: const Icon(Icons.tune_rounded),
                      label: Text(context.l10n.travelBookInspect),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: info),
                    FilledButton.tonalIcon(
                      onPressed: onInspect,
                      icon: const Icon(Icons.tune_rounded),
                      label: Text(context.l10n.travelBookInspect),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
