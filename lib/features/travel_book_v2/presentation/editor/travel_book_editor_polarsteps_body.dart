import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/travel_book_providers.dart';
import '../../../../app/design/app_design.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/country_flag.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../core/widgets/editorial_widgets.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/travel_book_source_service.dart';
import '../../application/travel_book_memory_selection.dart';
import '../../domain/travel_book_editor_state.dart';
import '../../domain/travel_book_types.dart';
import '../travel_book_color_utils.dart';
import '../travel_book_v2_l10n.dart';
import 'travel_book_editor_closing_page.dart';
import 'travel_book_editor_data.dart';
import 'travel_book_editor_overview_widgets.dart';
import 'travel_book_editor_page_preview.dart';
import 'travel_book_editor_step_media.dart';
import 'travel_book_editor_support.dart';
import 'travel_book_cover_color_picker.dart';

class TravelBookPolarstepsEditorBody extends ConsumerWidget {
  final String projectId;
  final TravelBookProject project;
  final List<TravelBookPage> pages;
  final AsyncValue<TravelBookEditorSourceData> sourceAsync;
  final TravelBookBookSettings? pendingClosingSettings;
  final bool regenerating;
  final bool exporting;
  final bool showAdvancedTools;
  final bool enableIntroMotion;
  final Future<void> Function() onGenerate;
  final ValueChanged<TravelBookBookSettings> onClosingSettingsDraftChanged;
  final Future<void> Function()? onExport;
  final ValueChanged<bool> onAdvancedToolsChanged;

  const TravelBookPolarstepsEditorBody({
    super.key,
    required this.projectId,
    required this.project,
    required this.pages,
    required this.sourceAsync,
    required this.pendingClosingSettings,
    required this.regenerating,
    required this.exporting,
    required this.showAdvancedTools,
    required this.enableIntroMotion,
    required this.onGenerate,
    required this.onClosingSettingsDraftChanged,
    required this.onExport,
    required this.onAdvancedToolsChanged,
  });

  String? _flagEmoji(String? countryId) {
    return CountryFlag.emoji(countryId);
  }

  String _stepStatusLabel(
    AppLocalizations l10n,
    TravelBookEditorStepState step,
  ) {
    final status =
        step.stepMeta?.enrichmentStatus ??
        TravelBookStepEnrichmentStatus.notAttempted;
    return switch (status) {
      TravelBookStepEnrichmentStatus.complete =>
        l10n.travelBookEditorConditionsSynced,
      TravelBookStepEnrichmentStatus.partial =>
        l10n.travelBookEditorConditionsPartiallySynced,
      TravelBookStepEnrichmentStatus.unavailable =>
        l10n.travelBookEditorNoCoordinatesForSync,
      TravelBookStepEnrichmentStatus.failed =>
        l10n.travelBookEditorSyncRetryOnGenerate,
      TravelBookStepEnrichmentStatus.notAttempted =>
        l10n.travelBookEditorReadyToSyncOnGenerate,
    };
  }

  Color _stepStatusColor(BuildContext context, TravelBookEditorStepState step) {
    final status =
        step.stepMeta?.enrichmentStatus ??
        TravelBookStepEnrichmentStatus.notAttempted;
    return switch (status) {
      TravelBookStepEnrichmentStatus.complete => AppColorTokens.of(
        context,
      ).visited,
      TravelBookStepEnrichmentStatus.partial => AppColorTokens.of(
        context,
      ).planned,
      TravelBookStepEnrichmentStatus.unavailable => AppColorTokens.of(
        context,
      ).textMuted,
      TravelBookStepEnrichmentStatus.failed => AppColorTokens.of(context).error,
      TravelBookStepEnrichmentStatus.notAttempted => AppColorTokens.of(
        context,
      ).planned,
    };
  }

  List<String> _stepInfoBadges(
    AppLocalizations l10n,
    TravelBookEditorStepState step,
  ) {
    final selectedPhotoCount = resolveTravelBookSelectedPhotoIds(step).length;
    final badges = <String>[
      step.dateLabel,
      l10n.travelBookEditorStepPhotoBadge(
        selectedPhotoCount,
        step.allPhotoIds.length,
      ),
      l10n.travelBookEditorStepPageGroupBadge(step.pageGroups.length),
    ];
    final ratingLabel = travelBookRatingLabel(step.rating);
    if (ratingLabel != null) {
      badges.add(ratingLabel);
    }

    final meta = step.stepMeta;
    final temperature = meta?.temperatureC;
    final iconKey = meta?.weatherIconKey;
    if (temperature != null && iconKey != null) {
      badges.add('${_weatherBadgeSymbol(iconKey)} ${temperature.round()}°C');
    }
    return badges;
  }

  String _weatherBadgeSymbol(String iconKey) {
    return switch (iconKey) {
      'clear' => '☼',
      'partlyCloudy' => '⛅',
      'cloudy' => '☁',
      'fog' => '▒',
      'drizzle' => '⛆',
      'rain' => '☔',
      'snow' => '❄',
      'storm' => '⛈',
      _ => '☁',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editorStateAsync = ref.watch(
      travelBookPolarstepsEditorStateProvider(projectId),
    );
    return editorStateAsync.when(
      loading: () => AppStateView(
        kind: AppStateKind.loading,
        title: context.l10n.commonLoading,
        message: context.l10n.travelBookLoadingSelectedMemories,
      ),
      error: (error, _) => EmptyStateWidget(
        icon: Icons.menu_book_outlined,
        title: context.l10n.commonSomethingWentWrong,
        subtitle: context.l10n.commonTryAgainLater,
        buttonLabel: context.l10n.commonRetry,
        onButtonPressed: () =>
            ref.invalidate(travelBookPolarstepsEditorStateProvider(projectId)),
      ),
      data: (editorState) {
        final theme = travelBookEditorThemeForProject(
          project,
          settings: editorState.settings,
        );
        final l10n = context.l10n;
        final sourceData = sourceAsync.asData?.value;
        final photosByMemory =
            sourceData?.photosByMemory ?? const <String, List<SourcePhoto>>{};
        final coverSuggestion = editorState.cover.backgroundColorIsManual
            ? normalizeTravelBookHex(editorState.cover.backgroundColorHex)
            : null;
        final coverBackgroundChoices = travelBookCoverBackgroundChoices(
          editorState.settings.pageBackgroundColorHex,
        );
        final pageColorChoices = travelBookAppendCoverColorSuggestion(
          travelBookPageBackgroundPresets,
          coverColorHex: coverSuggestion,
          coverColorIsManual: coverSuggestion != null,
        );
        final textColorChoices = travelBookAppendCoverColorSuggestion(
          travelBookRecommendedTextColors(
            editorState.settings.pageBackgroundColorHex,
          ),
          coverColorHex: coverSuggestion,
          coverColorIsManual: coverSuggestion != null,
        );

        Future<void> mutate(Future<void> Function() action) async {
          try {
            await action();
            if (!context.mounted) return;
            ref.invalidate(travelBookPolarstepsEditorStateProvider(projectId));
          } catch (error, stack) {
            debugPrint('Travel Book editor mutation failed: $error\n$stack');
            if (!context.mounted) return;
            AppFeedback.showStatus(
              context,
              kind: AppFeedbackKind.error,
              title: l10n.commonSomethingWentWrong,
            );
          }
        }

        Future<void> updateCoverBackground(String rawValue) async {
          final normalized = normalizeTravelBookHex(rawValue);
          if (normalized == null) {
            if (!context.mounted) return;
            AppFeedback.showStatus(
              context,
              kind: AppFeedbackKind.blocked,
              title: l10n.travelBookInvalidHexMessage,
            );
            return;
          }

          await mutate(
            () => ref
                .read(travelBookProjectServiceProvider)
                .updateCoverConfig(
                  projectId,
                  editorState.cover.copyWith(
                    backgroundColorHex: normalized,
                    backgroundColorIsManual: true,
                  ),
                ),
          );
        }

        final previewIsStale =
            project.previewState != TravelBookPreviewState.ready.name ||
            project.draftRevision != project.generatedRevision;

        return RefreshIndicator(
          onRefresh: onGenerate,
          color: AppColorTokens.of(context).visited,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              AnimatedSectionReveal(
                enabled: enableIntroMotion,
                child: TravelBookGeneratedPreviewStrip(
                  pages: pages,
                  theme: theme,
                  localeTag: project.localeTag,
                ),
              ),
              const SizedBox(height: 16),
              AnimatedSectionReveal(
                enabled: enableIntroMotion,
                delay: AppMotion.revealDelay1,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColorTokens.of(context).surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColorTokens.of(context).outlineStrong,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.travelBookEditorPrimaryToolsTitle,
                        style: AppTypography.cardTitle(
                          AppColorTokens.of(context).textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.travelBookEditorPrimaryToolsSubtitle,
                        style: AppTypography.bodySmall(
                          AppColorTokens.of(context).textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: regenerating ? null : onGenerate,
                            icon: regenerating
                                ? SizedBox.square(
                                    dimension: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColorTokens.of(
                                        context,
                                      ).primaryActionForeground,
                                    ),
                                  )
                                : const Icon(Icons.auto_awesome_rounded),
                            label: Text(
                              regenerating
                                  ? l10n.travelBookEditorGenerating
                                  : l10n.travelBookEditorSaveAndGenerate,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => onAdvancedToolsChanged(true),
                            icon: const Icon(Icons.edit_note_rounded),
                            label: Text(l10n.travelBookEditorEditContent),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => onAdvancedToolsChanged(true),
                            icon: const Icon(Icons.palette_outlined),
                            label: Text(l10n.travelBookEditorAppearance),
                          ),
                          OutlinedButton.icon(
                            onPressed: exporting ? null : onExport,
                            icon: const Icon(Icons.picture_as_pdf_outlined),
                            label: Text(
                              exporting
                                  ? l10n.travelBookEditorExporting
                                  : l10n.travelBookEditorExportPdf,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (previewIsStale) ...[
                const SizedBox(height: 12),
                AnimatedSectionReveal(
                  enabled: enableIntroMotion,
                  delay: AppMotion.revealDelay2,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColorTokens.of(
                        context,
                      ).planned.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColorTokens.of(
                          context,
                        ).planned.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.refresh_rounded,
                          color: AppColorTokens.of(context).planned,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.travelBookEditorPreviewOutOfDateTitle,
                                style: TextStyle(
                                  color: AppColorTokens.of(context).textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                l10n.travelBookEditorPreviewOutOfDateSubtitle,
                                style: TextStyle(
                                  color: AppColorTokens.of(
                                    context,
                                  ).textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              AnimatedSectionReveal(
                enabled: enableIntroMotion,
                delay: AppMotion.revealDelay2,
                child: TravelBookEditorHeroCard(
                  project: project,
                  pageCount: pages.length,
                ),
              ),
              const SizedBox(height: 16),
              AnimatedSectionReveal(
                enabled: enableIntroMotion,
                delay: AppMotion.revealDelay4,
                child: EditorialCard(
                  onTap: () => onAdvancedToolsChanged(!showAdvancedTools),
                  elevated: false,
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColorTokens.of(context).surfaceSoft,
                          borderRadius: AppRadius.borderMd,
                        ),
                        child: const Icon(Icons.tune_rounded),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              showAdvancedTools
                                  ? l10n.travelBookEditorHideAdvancedEditing
                                  : l10n.travelBookEditorAdvancedEditing,
                              style: AppTypography.cardTitle(
                                AppColorTokens.of(context).textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              l10n.travelBookEditorAdvancedEditingSubtitle,
                              style: AppTypography.bodySmall(
                                AppColorTokens.of(context).textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        showAdvancedTools
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: AppColorTokens.of(context).textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              if (showAdvancedTools) ...[
                const SizedBox(height: 20),
                AnimatedSectionReveal(
                  delay: AppMotion.revealDelay4,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColorTokens.of(context).surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColorTokens.of(context).outlineStrong,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.travelBookEditorBookSettings,
                          style: TextStyle(
                            color: AppColorTokens.of(context).textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          initialValue: editorState.cover.title,
                          decoration: InputDecoration(
                            labelText: l10n.travelBookEditorBookTitle,
                          ),
                          onChanged: (value) => unawaited(
                            mutate(
                              () => ref
                                  .read(travelBookProjectServiceProvider)
                                  .updateCoverTitle(projectId, value),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          initialValue: editorState.titlePage.author ?? '',
                          decoration: InputDecoration(
                            labelText: l10n.travelBookEditorAuthor,
                          ),
                          onFieldSubmitted: (value) => mutate(
                            () => ref
                                .read(travelBookProjectServiceProvider)
                                .updateTitlePageConfig(
                                  projectId,
                                  editorState.titlePage.copyWith(
                                    author: value.trim().isEmpty
                                        ? null
                                        : value.trim(),
                                  ),
                                ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.travelBookEditorCoverBackground,
                          style: TextStyle(
                            color: AppColorTokens.of(context).textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (
                              var index = 0;
                              index < coverBackgroundChoices.length;
                              index++
                            )
                              ChoiceChip(
                                avatar: Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    color: travelBookColorFromHex(
                                      coverBackgroundChoices[index],
                                    ),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColorTokens.of(
                                        context,
                                      ).outlineStrong,
                                    ),
                                  ),
                                ),
                                label: Text(
                                  index <
                                          travelBookCoverBackgroundPresets
                                              .length
                                      ? l10n.travelBookBackgroundChoiceName(
                                          index + 1,
                                        )
                                      : l10n.travelBookPageBackgroundTitle,
                                ),
                                selected:
                                    editorState.cover.backgroundColorIsManual &&
                                    editorState.cover.backgroundColorHex ==
                                        coverBackgroundChoices[index],
                                onSelected: (_) => updateCoverBackground(
                                  coverBackgroundChoices[index],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.travelBookPageBackgroundTitle,
                          style: TextStyle(
                            color: AppColorTokens.of(context).textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.travelBookPageBackgroundHelp,
                          style: TextStyle(
                            color: AppColorTokens.of(context).textSecondary,
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final hex in pageColorChoices)
                              ChoiceChip(
                                avatar: CircleAvatar(
                                  backgroundColor: travelBookColorFromHex(hex),
                                ),
                                label: Text(hex),
                                selected:
                                    editorState
                                        .settings
                                        .pageBackgroundColorHex ==
                                    hex,
                                onSelected:
                                    hex == coverSuggestion &&
                                        !travelBookHasReadableTextContrast(
                                          editorState.settings.textColorHex,
                                          hex,
                                        )
                                    ? null
                                    : (_) => mutate(
                                        () => ref
                                            .read(
                                              travelBookProjectServiceProvider,
                                            )
                                            .updateBookSettings(
                                              projectId,
                                              editorState.settings.copyWith(
                                                pageBackgroundColorHex: hex,
                                                textColorHex:
                                                    travelBookResolveRecommendedTextHex(
                                                      editorState
                                                          .settings
                                                          .textColorHex,
                                                      hex,
                                                    ),
                                                allowLowContrastText: false,
                                              ),
                                            ),
                                      ),
                              ),
                            ActionChip(
                              avatar: const Icon(Icons.palette_outlined),
                              label: Text(l10n.travelBookCustomColorLabel),
                              onPressed: () async {
                                final selected =
                                    await showTravelBookCoverColorPicker(
                                      context,
                                      initialHex: editorState
                                          .settings
                                          .pageBackgroundColorHex,
                                      title: l10n.travelBookPageBackgroundTitle,
                                    );
                                if (selected == null || !context.mounted) {
                                  return;
                                }
                                await mutate(
                                  () => ref
                                      .read(travelBookProjectServiceProvider)
                                      .updateBookSettings(
                                        projectId,
                                        editorState.settings.copyWith(
                                          pageBackgroundColorHex: selected,
                                          textColorHex:
                                              travelBookResolveRecommendedTextHex(
                                                editorState
                                                    .settings
                                                    .textColorHex,
                                                selected,
                                              ),
                                          allowLowContrastText: false,
                                        ),
                                      ),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.travelBookTextColorTitle,
                          style: TextStyle(
                            color: AppColorTokens.of(context).textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final hex in textColorChoices)
                              ChoiceChip(
                                avatar: CircleAvatar(
                                  backgroundColor: travelBookColorFromHex(hex),
                                ),
                                label: Text(hex),
                                selected:
                                    editorState.settings.textColorHex == hex,
                                onSelected:
                                    travelBookHasReadableTextContrast(
                                      hex,
                                      editorState
                                          .settings
                                          .pageBackgroundColorHex,
                                    )
                                    ? (_) => mutate(
                                        () => ref
                                            .read(
                                              travelBookProjectServiceProvider,
                                            )
                                            .updateBookSettings(
                                              projectId,
                                              editorState.settings.copyWith(
                                                textColorHex: hex,
                                                allowLowContrastText: false,
                                              ),
                                            ),
                                      )
                                    : null,
                              ),
                            ActionChip(
                              avatar: const Icon(Icons.palette_outlined),
                              label: Text(l10n.travelBookCustomColorLabel),
                              onPressed: () async {
                                final selected =
                                    await showTravelBookCoverColorPicker(
                                      context,
                                      initialHex:
                                          editorState.settings.textColorHex,
                                      title: l10n.travelBookTextColorTitle,
                                      previewBackgroundHex: editorState
                                          .settings
                                          .pageBackgroundColorHex,
                                      validator: (hex) =>
                                          travelBookHasReadableTextContrast(
                                            hex,
                                            editorState
                                                .settings
                                                .pageBackgroundColorHex,
                                          )
                                          ? null
                                          : l10n.travelBookTextContrastBlocked,
                                      allowValidationOverride: true,
                                    );
                                if (selected == null || !context.mounted) {
                                  return;
                                }
                                await mutate(
                                  () => ref
                                      .read(travelBookProjectServiceProvider)
                                      .updateBookSettings(
                                        projectId,
                                        editorState.settings.copyWith(
                                          textColorHex: selected,
                                          allowLowContrastText:
                                              !travelBookHasReadableTextContrast(
                                                selected,
                                                editorState
                                                    .settings
                                                    .pageBackgroundColorHex,
                                              ),
                                        ),
                                      ),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: !editorState.settings.showStepText,
                          activeThumbColor: AppColorTokens.of(context).visited,
                          activeTrackColor: AppColorTokens.of(
                            context,
                          ).visited.withValues(alpha: 0.3),
                          title: Text(
                            l10n.travelBookEditorShowStepTextTitle,
                            style: TextStyle(
                              color: AppColorTokens.of(context).textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            l10n.travelBookEditorShowStepTextSubtitle,
                            style: TextStyle(
                              color: AppColorTokens.of(context).textSecondary,
                            ),
                          ),
                          onChanged: (value) => mutate(
                            () => ref
                                .read(travelBookProjectServiceProvider)
                                .updateBookSettings(
                                  projectId,
                                  editorState.settings.copyWith(
                                    showStepText: !value,
                                  ),
                                ),
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: editorState.settings.showWeather,
                          activeThumbColor: AppColorTokens.of(context).visited,
                          activeTrackColor: AppColorTokens.of(
                            context,
                          ).visited.withValues(alpha: 0.3),
                          title: Text(
                            l10n.travelBookEditorShowWeatherTitle,
                            style: TextStyle(
                              color: AppColorTokens.of(context).textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onChanged: (value) => mutate(
                            () => ref
                                .read(travelBookProjectServiceProvider)
                                .updateBookSettings(
                                  projectId,
                                  editorState.settings.copyWith(
                                    showWeather: value,
                                  ),
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TravelBookEditorSectionHeader(
                  title: l10n.travelBookEditorStepsTitle,
                  subtitle: l10n.travelBookEditorStepsSubtitle(
                    editorState.steps.length,
                  ),
                ),
                const SizedBox(height: 12),
                ...editorState.steps.asMap().entries.map((entry) {
                  final index = entry.key;
                  final step = entry.value;
                  return AnimatedSectionReveal(
                    delay: AppMotion.revealDelayForIndex(index + 4),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColorTokens.of(context).surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColorTokens.of(context).outlineStrong,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        if (step.countryName
                                                ?.trim()
                                                .isNotEmpty ==
                                            true)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColorTokens
                                                  .light
                                                  .appBackground,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: AppColorTokens
                                                    .light
                                                    .outlineStrong,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                if (_flagEmoji(
                                                      step.countryId,
                                                    ) !=
                                                    null) ...[
                                                  Text(
                                                    _flagEmoji(step.countryId)!,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                ],
                                                Text(
                                                  (step.countryName ??
                                                          step.locationLabel ??
                                                          l10n.travelBookEditorStoryFallback)
                                                      .toUpperCase(),
                                                  style: const TextStyle(
                                                    color: AppColorRoles
                                                        .textSecondary,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: 0.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        if (step.tripDayNumber != null)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColorTokens
                                                  .light
                                                  .visited
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              l10n.travelBookEditorDayLabel(
                                                step.tripDayNumber!,
                                              ),
                                              style: TextStyle(
                                                color: AppColorTokens.of(
                                                  context,
                                                ).visited,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.4,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      step.title,
                                      style: TextStyle(
                                        color: AppColorTokens.of(
                                          context,
                                        ).textPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 18,
                                      ),
                                    ),
                                    if (step.locationLabel != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        step.locationLabel!,
                                        style: TextStyle(
                                          color: AppColorTokens
                                              .light
                                              .textSecondary,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        for (final badge in _stepInfoBadges(
                                          l10n,
                                          step,
                                        ))
                                          TravelBookStepMetaBadge(label: badge),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Switch.adaptive(
                                value: step.included,
                                onChanged: (value) => mutate(
                                  () => ref
                                      .read(travelBookProjectServiceProvider)
                                      .toggleStepIncluded(
                                        projectId,
                                        memoryId: step.memoryId,
                                        included: value,
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColorTokens.of(context).appBackground,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColorTokens.of(context).outlineStrong,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 16,
                                      color: _stepStatusColor(context, step),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _stepStatusLabel(l10n, step),
                                      style: TextStyle(
                                        color: _stepStatusColor(context, step),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  l10n.travelBookEditorConditionsInfo,
                                  style: TextStyle(
                                    color: AppColorTokens.of(
                                      context,
                                    ).textSecondary,
                                    fontSize: 12,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (step.note?.trim().isNotEmpty == true) ...[
                            const SizedBox(height: 10),
                            Text(
                              l10n.travelBookEditorStory,
                              style: TextStyle(
                                color: AppColorTokens.of(context).textSecondary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              step.note!,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColorTokens.of(context).textSecondary,
                                height: 1.45,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          TravelBookStepPhotoSelectorStrip(
                            step: step,
                            photos:
                                photosByMemory[step.memoryId] ??
                                const <SourcePhoto>[],
                            onPhotoToggled: (photoId, selected) => mutate(
                              () => ref
                                  .read(travelBookProjectServiceProvider)
                                  .togglePhotoIncluded(
                                    projectId,
                                    memoryId: step.memoryId,
                                    photoId: photoId,
                                    included: selected,
                                  ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TravelBookStepPageGroupStrip(
                            groups: step.pageGroups,
                            photos:
                                photosByMemory[step.memoryId] ??
                                const <SourcePhoto>[],
                            onCreateGroup: () => mutate(
                              () => ref
                                  .read(travelBookProjectServiceProvider)
                                  .createEmptyPhotoGroup(
                                    projectId,
                                    memoryId: step.memoryId,
                                  ),
                            ),
                            onDeleteEmptyGroup: (groupId) => mutate(
                              () => ref
                                  .read(travelBookProjectServiceProvider)
                                  .deleteEmptyPhotoGroup(
                                    projectId,
                                    memoryId: step.memoryId,
                                    groupId: groupId,
                                  ),
                            ),
                            onResetGrouping: () => mutate(
                              () => ref
                                  .read(travelBookProjectServiceProvider)
                                  .resetStepGrouping(
                                    projectId,
                                    memoryId: step.memoryId,
                                  ),
                            ),
                            onApplyPreset: (preset) => mutate(
                              () => ref
                                  .read(travelBookProjectServiceProvider)
                                  .applyPhotoGroupingPreset(
                                    projectId,
                                    memoryId: step.memoryId,
                                    preset: preset,
                                  ),
                            ),
                            onPhotoMoved: (photoId, groupId, targetIndex) =>
                                mutate(
                                  () => ref
                                      .read(travelBookProjectServiceProvider)
                                      .movePhotoBetweenGroups(
                                        projectId,
                                        memoryId: step.memoryId,
                                        photoId: photoId,
                                        targetGroupId: groupId,
                                        targetIndex: targetIndex,
                                      ),
                                ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                AnimatedSectionReveal(
                  delay: Duration(
                    milliseconds: 240 + (editorState.steps.length * 30),
                  ),
                  child: TravelBookClosingPageEditorCard(
                    key: const ValueKey('travel-book-closing-page-editor'),
                    settings: pendingClosingSettings == null
                        ? editorState.settings
                        : mergeTravelBookClosingSettings(
                            editorState.settings,
                            pendingClosingSettings!,
                          ),
                    onChanged: onClosingSettingsDraftChanged,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
