import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/travel_book_providers.dart';
import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../core/database/daos/trip_dao.dart';
import '../../../core/utils/locale_formatters.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_source_spec.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_types.dart';
import '../application/travel_book_source_service.dart';
import 'travel_book_color_utils.dart';
import 'travel_book_page_preview_card.dart';
import 'travel_book_v2_l10n.dart';
import 'editor/travel_book_cover_color_picker.dart';

class TravelBookWizardScreen extends ConsumerStatefulWidget {
  final TravelBookSourceSpec sourceSpec;

  TravelBookWizardScreen({super.key, required String tripId})
    : sourceSpec = TravelBookSourceSpec.trip(tripId: tripId);

  const TravelBookWizardScreen.fromSource({
    super.key,
    required this.sourceSpec,
  });

  @override
  ConsumerState<TravelBookWizardScreen> createState() =>
      _TravelBookWizardScreenState();
}

class _TravelBookWizardScreenState
    extends ConsumerState<TravelBookWizardScreen> {
  late Future<_TravelBookWizardBootstrap> _bootstrapFuture;
  final TextEditingController _coverBackgroundHexController =
      TextEditingController(text: '#FFFFFF');

  int _stepIndex = 0;
  bool _stepForward = true;
  bool _bootstrapStarted = false;
  bool _initialized = false;
  bool _selectAllMemories = true;
  final Set<String> _selectedMemoryIds = <String>{};
  String _selectedPageBackgroundColorHex = '#FFFFFF';
  String _selectedTextColorHex = '#111827';
  bool _allowLowContrastText = false;
  String? _selectedCoverPhotoId;
  String _selectedCoverBackgroundColorHex = '#FFFFFF';
  bool _coverBackgroundColorIsManual = false;
  bool _showStepText = true;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bootstrapStarted) return;
    _bootstrapStarted = true;
    _bootstrapFuture = _loadBootstrap();
  }

  @override
  void dispose() {
    _coverBackgroundHexController.dispose();
    super.dispose();
  }

  Future<_TravelBookWizardBootstrap> _loadBootstrap() async {
    final sourceService = ref.read(travelBookSourceServiceProvider);
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final source = await sourceService.resolveSource(
      widget.sourceSpec,
      localeTag: localeTag,
    );
    final trip = source.summary;
    final memories = source.memories;
    final photosByMemory = source.photosByMemory;
    final photoMetrics = await ref
        .read(travelBookPhotoMetricsServiceProvider)
        .ensureMetrics([
          for (final photos in photosByMemory.values)
            for (final photo in photos)
              (
                photoId: photo.id,
                localPath: photo.localPath,
                thumbnailPath: photo.thumbnailPath,
              ),
        ]);
    return _TravelBookWizardBootstrap(
      trip: trip,
      memories: memories,
      photosByMemory: photosByMemory,
      photoMetrics: photoMetrics,
    );
  }

  void _initializeState(_TravelBookWizardBootstrap data) {
    if (_initialized) return;
    _initialized = true;
    _selectedMemoryIds.addAll(data.memories.map((memory) => memory.id));
  }

  Set<String> _effectiveSelectedMemoryIds(_TravelBookWizardBootstrap data) {
    if (_selectAllMemories) {
      return data.memoryIds;
    }
    return Set<String>.from(_selectedMemoryIds);
  }

  List<String> _stepTitles(AppLocalizations l10n) => <String>[
    l10n.travelBookWizardChooseMemoriesTitle,
    l10n.travelBookWizardChooseBookColorTitle,
    l10n.travelBookWizardGenerationSummaryTitle,
  ];

  List<String> _stepSubtitles(AppLocalizations l10n) => <String>[
    l10n.travelBookWizardChooseMemoriesSubtitle,
    l10n.travelBookWizardChooseBookColorSubtitle,
    l10n.travelBookWizardBookSettingsSubtitle,
  ];

  List<_CoverChoice> _coverChoices(_TravelBookWizardBootstrap data) {
    final selectedIds = _effectiveSelectedMemoryIds(data);
    final choices = <_CoverChoice>[];

    for (final memory in data.memories) {
      if (!selectedIds.contains(memory.id)) continue;
      final photos = data.photosByMemory[memory.id] ?? const <SourcePhoto>[];
      for (final photo in photos) {
        choices.add(
          _CoverChoice(
            photoId: photo.id,
            localPath: photo.thumbnailPath ?? photo.localPath,
            memoryTitle: memory.displayTitle,
            locationLabel: memory.locationLabel,
            metrics: data.photoMetrics[photo.id],
          ),
        );
      }
    }

    return choices;
  }

  String? _selectionValidationMessage(
    AppLocalizations l10n,
    _TravelBookWizardBootstrap data,
  ) {
    final selectedIds = _effectiveSelectedMemoryIds(data);
    if (selectedIds.isEmpty) {
      return l10n.travelBookWizardSelectAtLeastOneMemory;
    }

    return null;
  }

  bool _canAdvance(_TravelBookWizardBootstrap data) {
    switch (_stepIndex) {
      case 0:
        return _selectionValidationMessage(context.l10n, data) == null;
      default:
        return true;
    }
  }

  Future<void> _createBook(_TravelBookWizardBootstrap data) async {
    if (_creating) return;

    final validationMessage = _selectionValidationMessage(context.l10n, data);
    if (validationMessage != null) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.blocked,
        title: validationMessage,
      );
      return;
    }

    setState(() => _creating = true);
    try {
      final selectedIds = _effectiveSelectedMemoryIds(data);
      final useAll = selectedIds.length == data.memories.length;
      final prefs = TravelBookGenerationPrefs(
        themeId: TravelBookThemeId.modernMagazine,
        formatId: TravelBookFormatId.polarstepsLandscape297x210,
        themeColorId: TravelBookThemeColorId.oceanBlue,
        pageBackgroundColorHex: _selectedPageBackgroundColorHex,
        textColorHex: _selectedTextColorHex,
        allowLowContrastText: _allowLowContrastText,
        coverPhotoId: _selectedCoverPhotoId,
        coverBackgroundColorHex: _selectedCoverBackgroundColorHex,
        coverBackgroundColorIsManual: _coverBackgroundColorIsManual,
        mapPagesEnabled: true,
        showStepText: _showStepText,
        localeTag: Localizations.localeOf(context).toLanguageTag(),
      );

      final project = await ref
          .read(travelBookProjectServiceProvider)
          .createPolarstepsProject(
            sourceScope: BookSourceScope.fromSpec(
              sourceSpec: widget.sourceSpec,
              selectedMemoryIds: useAll ? null : selectedIds,
            ),
            prefs: prefs,
          );

      if (!mounted) return;
      context.pushReplacement(
        '/travel-book/projects/${Uri.encodeComponent(project.id)}',
      );
    } catch (error) {
      // Keep diagnostics useful without leaking private source paths, memory
      // text, or other exception payloads from a user's book.
      debugPrint('TravelBook create failed (${error.runtimeType}).');
      if (!mounted) return;
      final validationMessage = _selectionValidationMessage(context.l10n, data);
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: validationMessage ?? context.l10n.travelBookCreateFailed,
      );
    } finally {
      if (mounted) {
        setState(() => _creating = false);
      }
    }
  }

  void _synchronizeCoverSelection(_TravelBookWizardBootstrap data) {
    final choices = _coverChoices(data);
    if (choices.any((choice) => choice.photoId == _selectedCoverPhotoId)) {
      return;
    }
    if (_selectedCoverPhotoId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() => _selectedCoverPhotoId = null);
        }
      });
    }
  }

  void _retryLoad() {
    setState(() {
      _initialized = false;
      _bootstrapFuture = _loadBootstrap();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stepTitles = _stepTitles(l10n);
    final stepSubtitles = _stepSubtitles(l10n);
    return Scaffold(
      backgroundColor: AppColorTokens.of(context).appBackground,
      body: SafeArea(
        child: Column(
          children: [
            AppScreenHeader(
              family: AppScreenHeaderFamily.create,
              title: l10n.travelBookCreateTitle,
              leading: const AppRouteLeadingButton(
                fallbackLocation: '/memories',
              ),
            ),
            Expanded(
              child: FutureBuilder<_TravelBookWizardBootstrap>(
                future: _bootstrapFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return AppStateView(
                      kind: AppStateKind.loading,
                      title: l10n.commonLoading,
                      message: l10n.travelBookWizardChooseMemoriesSubtitle,
                    );
                  }

                  if (snapshot.hasError) {
                    return EmptyStateWidget(
                      icon: Icons.menu_book_outlined,
                      title: l10n.commonSomethingWentWrong,
                      subtitle: l10n.commonTryAgainLater,
                      buttonLabel: l10n.commonRetry,
                      onButtonPressed: _retryLoad,
                    );
                  }

                  final data = snapshot.data;
                  if (data == null) {
                    return EmptyStateWidget(
                      icon: Icons.menu_book_outlined,
                      title: l10n.travelBookUnavailableTitle,
                      subtitle: l10n.travelBookUnavailableSubtitle,
                      buttonLabel: l10n.commonRetry,
                      onButtonPressed: _retryLoad,
                    );
                  }

                  _initializeState(data);
                  _synchronizeCoverSelection(data);

                  if (data.memories.isEmpty) {
                    return EmptyStateWidget(
                      icon: Icons.auto_stories_outlined,
                      title: l10n.travelBookNoTripMemoriesTitle,
                      subtitle: l10n.travelBookNoTripMemoriesSubtitle,
                      buttonLabel: l10n.travelBookBackToTrip,
                      onButtonPressed: () => context.pop(),
                    );
                  }

                  return Column(
                    children: [
                      _WizardProgressHeader(
                        currentStep: _stepIndex,
                        totalSteps: stepTitles.length,
                        title: stepTitles[_stepIndex],
                        subtitle: stepSubtitles[_stepIndex],
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: MotionDirectionalSwitcher(
                            forward: _stepForward,
                            child: KeyedSubtree(
                              key: ValueKey('wizard-step-$_stepIndex'),
                              child: _buildStep(context, data),
                            ),
                          ),
                        ),
                      ),
                      _WizardFooter(
                        canGoBack: _stepIndex > 0,
                        canContinue: _canAdvance(data) && !_creating,
                        isFinalStep: _stepIndex == stepTitles.length - 1,
                        busy: _creating,
                        onBack: _stepIndex == 0
                            ? null
                            : () => _setStep(_stepIndex - 1),
                        onNext: () {
                          if (_stepIndex == stepTitles.length - 1) {
                            _createBook(data);
                          } else if (_canAdvance(data)) {
                            _setStep(_stepIndex + 1);
                          }
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _setStep(int nextStep) {
    if (nextStep == _stepIndex) return;
    setState(() {
      _stepForward = nextStep > _stepIndex;
      _stepIndex = nextStep;
    });
  }

  Widget _buildStep(BuildContext context, _TravelBookWizardBootstrap data) {
    return switch (_stepIndex) {
      0 => _buildMemoriesStep(context, data),
      1 => _buildPreviewAndStyleStep(context, data),
      _ => _buildReviewStep(context, data),
    };
  }

  Widget _buildMemoriesStep(
    BuildContext context,
    _TravelBookWizardBootstrap data,
  ) {
    final l10n = context.l10n;
    final selectedIds = _effectiveSelectedMemoryIds(data);

    return ListView(
      children: [
        AnimatedSectionReveal(
          child: _WizardInfoCard(
            icon: Icons.photo_library_outlined,
            title: data.trip.title,
            subtitle: l10n.travelBookMemoriesSelectedCount(selectedIds.length),
          ),
        ),
        const SizedBox(height: 16),
        AnimatedSectionReveal(
          delay: AppMotion.revealDelay1,
          child: Container(
            decoration: BoxDecoration(
              color: AppColorTokens.of(context).surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColorTokens.of(context).outlineStrong,
              ),
            ),
            child: SwitchListTile(
              value: _selectAllMemories,
              activeThumbColor: AppColorTokens.of(context).visited,
              activeTrackColor: AppColorTokens.of(
                context,
              ).visited.withValues(alpha: 0.32),
              title: Text(
                l10n.travelBookWizardUseAllMemoriesTitle,
                style: TextStyle(
                  color: AppColorTokens.of(context).textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                l10n.travelBookWizardUseAllMemoriesSubtitle,
                style: TextStyle(
                  color: AppColorTokens.of(context).textSecondary,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _selectAllMemories = value;
                  if (value) {
                    _selectedMemoryIds
                      ..clear()
                      ..addAll(data.memories.map((memory) => memory.id));
                  }
                });
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (!_selectAllMemories) ...[
          for (var index = 0; index < data.memories.length; index++)
            StaggeredRevealItem(
              index: index,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: index == data.memories.length - 1 ? 0 : 12,
                ),
                child: _MemorySelectionTile(
                  memory: data.memories[index],
                  photoCount:
                      (data.photosByMemory[data.memories[index].id] ??
                              const <SourcePhoto>[])
                          .length,
                  selected: _selectedMemoryIds.contains(
                    data.memories[index].id,
                  ),
                  onChanged: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedMemoryIds.add(data.memories[index].id);
                      } else {
                        _selectedMemoryIds.remove(data.memories[index].id);
                      }
                    });
                  },
                ),
              ),
            ),
        ] else
          AnimatedSectionReveal(
            delay: AppMotion.revealDelay3,
            child: _WizardMutedPanel(
              icon: Icons.done_all_rounded,
              title: l10n.travelBookWizardAllIncludedTitle,
              subtitle: l10n.travelBookWizardAllIncludedSubtitle,
            ),
          ),
      ],
    );
  }

  Widget _buildPreviewAndStyleStep(
    BuildContext context,
    _TravelBookWizardBootstrap data,
  ) {
    final l10n = context.l10n;
    final selectedChoice = _selectedCoverChoice(data);
    final choices = _coverChoices(data);
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final coverSuggestion = _coverBackgroundColorIsManual
        ? normalizeTravelBookHex(_selectedCoverBackgroundColorHex)
        : null;
    final pageColorChoices = travelBookAppendCoverColorSuggestion(
      travelBookPageBackgroundPresets,
      coverColorHex: coverSuggestion,
      coverColorIsManual: coverSuggestion != null,
    );
    final textColorChoices = travelBookAppendCoverColorSuggestion(
      travelBookRecommendedTextColors(_selectedPageBackgroundColorHex),
      coverColorHex: coverSuggestion,
      coverColorIsManual: coverSuggestion != null,
    );
    final coverBackgroundChoices = travelBookCoverBackgroundChoices(
      _selectedPageBackgroundColorHex,
    );

    return ListView(
      children: [
        _CoverPreviewCard(
          spec: _buildWizardCoverPreviewSpec(data, selectedChoice),
          theme: resolveTravelBookThemePack(
            baseThemeId: TravelBookThemeId.modernMagazine,
            formatId: TravelBookFormatId.polarstepsLandscape297x210,
            themeColorId: TravelBookThemeColorId.oceanBlue,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        EditorialSectionHeader(
          title: l10n.travelBookPageBackgroundTitle,
          subtitle: l10n.travelBookPageBackgroundHelp,
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildBookColorChoices(
          values: pageColorChoices,
          selectedHex: _selectedPageBackgroundColorHex,
          enabled: (hex) =>
              hex != coverSuggestion ||
              travelBookHasReadableTextContrast(_selectedTextColorHex, hex),
          onSelected: (hex) => setState(() {
            _selectedPageBackgroundColorHex = hex;
            _selectedTextColorHex = travelBookResolveRecommendedTextHex(
              _selectedTextColorHex,
              hex,
            );
            _allowLowContrastText = false;
          }),
          onCustom: _pickCustomPageBackground,
        ),
        const SizedBox(height: AppSpacing.lg),
        EditorialSectionHeader(title: l10n.travelBookTextColorTitle),
        const SizedBox(height: AppSpacing.sm),
        _buildBookColorChoices(
          values: textColorChoices,
          selectedHex: _selectedTextColorHex,
          enabled: (hex) => travelBookHasReadableTextContrast(
            hex,
            _selectedPageBackgroundColorHex,
          ),
          onSelected: (hex) => setState(() {
            _selectedTextColorHex = hex;
            _allowLowContrastText = false;
          }),
          onCustom: _pickCustomTextColor,
        ),
        const SizedBox(height: AppSpacing.xl),
        EditorialSectionHeader(
          title: l10n.travelBookWizardPickCoverTitle,
          subtitle: l10n.travelBookWizardPickCoverSubtitle,
        ),
        const SizedBox(height: AppSpacing.sm),
        _CoverAutoCard(
          selected: _selectedCoverPhotoId == null,
          onTap: () => setState(() => _selectedCoverPhotoId = null),
        ),
        if (choices.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: largeText ? 1 : 2,
              mainAxisSpacing: AppSpacing.sm,
              crossAxisSpacing: AppSpacing.sm,
              childAspectRatio: largeText ? 1.35 : 0.88,
            ),
            itemCount: choices.length,
            itemBuilder: (context, index) {
              final choice = choices[index];
              return _CoverChoiceCard(
                choice: choice,
                selected: choice.photoId == _selectedCoverPhotoId,
                onTap: () =>
                    setState(() => _selectedCoverPhotoId = choice.photoId),
              );
            },
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        EditorialSectionHeader(
          title: l10n.travelBookWizardBackgroundColorLabel,
          subtitle: l10n.travelBookWizardBackgroundColorHelp,
        ),
        const SizedBox(height: AppSpacing.sm),
        TravelBookColorGrid(
          itemCount: coverBackgroundChoices.length,
          itemBuilder: (context, index, size) {
            final hex = coverBackgroundChoices[index];
            return TravelBookPresetColorSwatch(
              hex: hex,
              size: size,
              label: index < travelBookCoverBackgroundPresets.length
                  ? l10n.travelBookBackgroundChoiceName(index + 1)
                  : l10n.travelBookPageBackgroundTitle,
              selected: _selectedCoverBackgroundColorHex == hex,
              onTap: () => setState(() {
                _selectedCoverBackgroundColorHex = hex;
                _coverBackgroundColorIsManual = true;
                _coverBackgroundHexController.text = hex;
              }),
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _buildReviewStep(
    BuildContext context,
    _TravelBookWizardBootstrap data,
  ) {
    final l10n = context.l10n;
    final selectedIds = _effectiveSelectedMemoryIds(data);
    final selectedChoice = _selectedCoverChoice(data);
    final coverChoiceCount = _coverChoices(data).length;
    final theme = resolveTravelBookThemePack(
      baseThemeId: TravelBookThemeId.modernMagazine,
      formatId: TravelBookFormatId.polarstepsLandscape297x210,
      themeColorId: TravelBookThemeColorId.oceanBlue,
    );

    return ListView(
      children: [
        _CoverPreviewCard(
          spec: _buildWizardCoverPreviewSpec(data, selectedChoice),
          theme: theme,
        ),
        const SizedBox(height: AppSpacing.md),
        EditorialCard(
          elevated: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.travelBookWizardGenerationSummaryTitle,
                style: AppTypography.cardTitle(
                  AppColorTokens.of(context).textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _SummaryRow(label: l10n.tripLabel, value: data.trip.title),
              _SummaryRow(
                label: l10n.travelBookMemories,
                value: l10n.travelBookMemoriesSelectedCount(selectedIds.length),
              ),
              _SummaryRow(
                label: l10n.travelBookPageBackgroundTitle,
                value: _selectedPageBackgroundColorHex,
              ),
              _SummaryRow(
                label: l10n.travelBookTextColorTitle,
                value: _selectedTextColorHex,
              ),
              _SummaryRow(
                label: l10n.travelBookWizardPickCoverTitle,
                value: _selectedCoverPhotoId == null
                    ? coverChoiceCount == 0
                          ? l10n.travelBookWizardCoverAutoNoPhoto
                          : l10n.travelBookWizardCoverAuto
                    : l10n.travelBookWizardCoverCustomPhoto,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        EditorialCard(
          elevated: false,
          padding: EdgeInsets.zero,
          child: ExpansionTile(
            title: Text(l10n.travelBookWizardBookSettingsTitle),
            subtitle: Text(l10n.travelBookWizardBookSettingsSubtitle),
            childrenPadding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: !_showStepText,
                title: Text(l10n.travelBookWizardIncludeStepTextTitle),
                subtitle: Text(l10n.travelBookWizardIncludeStepTextSubtitle),
                onChanged: (value) => setState(() => _showStepText = !value),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  // Kept as a compatibility builder for older drafts while the active wizard
  // uses the combined outcome-first preview/style step.
  // ignore: unused_element
  Widget _buildThemeStep(BuildContext context) {
    return ListView(
      children: [
        EditorialSectionHeader(
          title: context.l10n.travelBookPageBackgroundTitle,
          subtitle: context.l10n.travelBookPageBackgroundHelp,
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildBookColorChoices(
          values: travelBookPageBackgroundPresets,
          selectedHex: _selectedPageBackgroundColorHex,
          onSelected: (hex) =>
              setState(() => _selectedPageBackgroundColorHex = hex),
          onCustom: _pickCustomPageBackground,
        ),
      ],
    );
  }

  // ignore: unused_element
  Widget _buildCoverStep(
    BuildContext context,
    _TravelBookWizardBootstrap data,
  ) {
    final l10n = context.l10n;
    final choices = _coverChoices(data);

    return ListView(
      children: [
        AnimatedSectionReveal(
          child: _CoverAutoCard(
            selected: _selectedCoverPhotoId == null,
            onTap: () => setState(() => _selectedCoverPhotoId = null),
          ),
        ),
        const SizedBox(height: 16),
        if (choices.isEmpty)
          AnimatedSectionReveal(
            delay: AppMotion.revealDelay1,
            child: _WizardMutedPanel(
              icon: Icons.photo_outlined,
              title: l10n.travelBookWizardNoPhotosTitle,
              subtitle: l10n.travelBookWizardNoPhotosSubtitle,
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.88,
            ),
            itemCount: choices.length,
            itemBuilder: (context, index) {
              final choice = choices[index];
              return StaggeredRevealItem(
                index: index,
                child: _CoverChoiceCard(
                  choice: choice,
                  selected: choice.photoId == _selectedCoverPhotoId,
                  onTap: () =>
                      setState(() => _selectedCoverPhotoId = choice.photoId),
                ),
              );
            },
          ),
      ],
    );
  }

  // ignore: unused_element
  Widget _buildCoverBackgroundStep(
    BuildContext context,
    _TravelBookWizardBootstrap data,
  ) {
    final selectedChoice = _selectedCoverChoice(data);
    final coverBackgroundChoices = travelBookCoverBackgroundChoices(
      _selectedPageBackgroundColorHex,
    );
    return ListView(
      children: [
        AnimatedSectionReveal(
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
                  context.l10n.travelBookWizardBackgroundColorLabel,
                  style: TextStyle(
                    color: AppColorTokens.of(context).textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n.travelBookWizardBackgroundColorHelp,
                  style: TextStyle(
                    color: AppColorTokens.of(context).textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                TravelBookColorGrid(
                  itemCount: coverBackgroundChoices.length,
                  itemBuilder: (context, index, size) {
                    final hex = coverBackgroundChoices[index];
                    return TravelBookPresetColorSwatch(
                      hex: hex,
                      size: size,
                      label: context.l10n.travelBookWizardBackgroundColorLabel,
                      selected: _selectedCoverBackgroundColorHex == hex,
                      onTap: () {
                        setState(() {
                          _selectedCoverBackgroundColorHex = hex;
                          _coverBackgroundColorIsManual = true;
                          _coverBackgroundHexController.text = hex;
                        });
                      },
                    );
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _coverBackgroundHexController,
                  style: TextStyle(
                    color: AppColorTokens.of(context).textPrimary,
                  ),
                  decoration: InputDecoration(
                    labelText: context.l10n.travelBookWizardCustomHexLabel,
                    hintText: '#FFFFFF',
                    helperText: context.l10n.travelBookHexHelperText,
                  ),
                  onSubmitted: _applyCoverBackgroundHex,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        AnimatedSectionReveal(
          delay: AppMotion.revealDelay1,
          child: _CoverPreviewCard(
            spec: _buildWizardCoverPreviewSpec(data, selectedChoice),
            theme: resolveTravelBookThemePack(
              baseThemeId: TravelBookThemeId.modernMagazine,
              formatId: TravelBookFormatId.polarstepsLandscape297x210,
              themeColorId: TravelBookThemeColorId.oceanBlue,
            ),
          ),
        ),
      ],
    );
  }

  // ignore: unused_element
  Widget _buildMapPagesStep(
    BuildContext context,
    _TravelBookWizardBootstrap data,
  ) {
    final l10n = context.l10n;
    final selectedIds = _effectiveSelectedMemoryIds(data);
    final coverChoiceCount = _coverChoices(data).length;

    return ListView(
      children: [
        AnimatedSectionReveal(
          child: Container(
            decoration: BoxDecoration(
              color: AppColorTokens.of(context).surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColorTokens.of(context).outlineStrong,
              ),
            ),
            child: SwitchListTile(
              value: !_showStepText,
              activeThumbColor: AppColorTokens.of(context).planned,
              activeTrackColor: AppColorTokens.of(
                context,
              ).planned.withValues(alpha: 0.32),
              title: Text(
                l10n.travelBookWizardIncludeStepTextTitle,
                style: TextStyle(
                  color: AppColorTokens.of(context).textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                l10n.travelBookWizardIncludeStepTextSubtitle,
                style: TextStyle(
                  color: AppColorTokens.of(context).textSecondary,
                ),
              ),
              onChanged: (value) => setState(() => _showStepText = !value),
            ),
          ),
        ),
        const SizedBox(height: 16),
        AnimatedSectionReveal(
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
                  l10n.travelBookWizardGenerationSummaryTitle,
                  style: TextStyle(
                    color: AppColorTokens.of(context).textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                _SummaryRow(label: l10n.tripLabel, value: data.trip.title),
                _SummaryRow(
                  label: l10n.travelBookMemories,
                  value: l10n.travelBookMemoriesSelectedCount(
                    selectedIds.length,
                  ),
                ),
                _SummaryRow(
                  label: l10n.travelBookPageBackgroundTitle,
                  value: _selectedPageBackgroundColorHex,
                ),
                _SummaryRow(
                  label: l10n.travelBookTextColorTitle,
                  value: _selectedTextColorHex,
                ),
                _SummaryRow(
                  label: l10n.travelBookWizardPickCoverTitle,
                  value: _selectedCoverPhotoId == null
                      ? coverChoiceCount == 0
                            ? l10n.travelBookWizardCoverAutoNoPhoto
                            : l10n.travelBookWizardCoverAuto
                      : l10n.travelBookWizardCoverCustomPhoto,
                ),
                _SummaryRow(
                  label: l10n.travelBookWizardCoverBackgroundTitle,
                  value: _selectedCoverBackgroundColorHex,
                ),
                _SummaryRow(
                  label: l10n.travelBookWizardIncludeStepTextTitle,
                  value: !_showStepText
                      ? l10n.travelBookEnabled
                      : l10n.travelBookDisabled,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  _CoverChoice? _selectedCoverChoice(_TravelBookWizardBootstrap data) {
    final selectedId = _selectedCoverPhotoId;
    if (selectedId == null) return null;
    for (final choice in _coverChoices(data)) {
      if (choice.photoId == selectedId) {
        return choice;
      }
    }
    return null;
  }

  void _applyCoverBackgroundHex(String rawValue) {
    final normalized = normalizeTravelBookHex(rawValue);
    if (normalized == null) {
      _coverBackgroundHexController.text = _selectedCoverBackgroundColorHex;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.blocked,
        title: context.l10n.travelBookInvalidHexMessage,
      );
      return;
    }

    setState(() {
      _selectedCoverBackgroundColorHex = normalized;
      _coverBackgroundColorIsManual = true;
      _coverBackgroundHexController.text = normalized;
    });
  }

  Widget _buildBookColorChoices({
    required List<String> values,
    required String selectedHex,
    required ValueChanged<String> onSelected,
    required VoidCallback onCustom,
    bool Function(String hex)? enabled,
  }) {
    return TravelBookColorGrid(
      itemCount: values.length + 1,
      itemBuilder: (context, index, size) {
        if (index == values.length) {
          return TravelBookCustomColorSwatch(
            label: context.l10n.travelBookCustomColorLabel,
            selected: !values.contains(selectedHex),
            size: size,
            onTap: onCustom,
          );
        }
        final hex = values[index];
        return TravelBookPresetColorSwatch(
          hex: hex,
          size: size,
          selected: selectedHex == hex,
          enabled: enabled?.call(hex) ?? true,
          onTap: () => onSelected(hex),
        );
      },
    );
  }

  Future<void> _pickCustomPageBackground() async {
    final selected = await showTravelBookCoverColorPicker(
      context,
      initialHex: _selectedPageBackgroundColorHex,
      title: context.l10n.travelBookPageBackgroundTitle,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _selectedPageBackgroundColorHex = selected;
      _selectedTextColorHex = travelBookResolveRecommendedTextHex(
        _selectedTextColorHex,
        selected,
      );
      _allowLowContrastText = false;
    });
  }

  Future<void> _pickCustomTextColor() async {
    final selected = await showTravelBookCoverColorPicker(
      context,
      initialHex: _selectedTextColorHex,
      title: context.l10n.travelBookTextColorTitle,
      previewBackgroundHex: _selectedPageBackgroundColorHex,
      validator: (hex) =>
          travelBookHasReadableTextContrast(
            hex,
            _selectedPageBackgroundColorHex,
          )
          ? null
          : context.l10n.travelBookTextContrastBlocked,
      allowValidationOverride: true,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _selectedTextColorHex = selected;
      _allowLowContrastText = !travelBookHasReadableTextContrast(
        selected,
        _selectedPageBackgroundColorHex,
      );
    });
  }

  TravelBookPageSpec _buildWizardCoverPreviewSpec(
    _TravelBookWizardBootstrap data,
    _CoverChoice? choice,
  ) {
    final tripDate =
        data.trip.startDate ?? data.trip.endDate ?? data.trip.createdAt;
    return TravelBookPageSpec(
      pageKind: TravelBookPageKind.cover,
      templateId: TravelBookTemplateId.coverHero,
      blocks: [
        BackgroundBlock(
          colorHex: _selectedCoverBackgroundColorHex,
          useSolidColor: _coverBackgroundColorIsManual,
        ),
        if (choice != null)
          PhotoBlock(
            slot: 0,
            photoId: choice.photoId,
            localPath: choice.localPath,
            thumbnailPath: choice.localPath,
            width: choice.metrics?.width ?? 1200,
            height: choice.metrics?.height ?? 1200,
            aspectRatio: choice.metrics?.aspectRatio ?? 1,
            dominantColorHex: choice.metrics?.dominantColorHex,
          ),
        TextBlock(field: 'title', generatedValue: data.trip.title),
        TextBlock(field: 'date', generatedValue: tripDate.year.toString()),
      ],
    );
  }
}

class _TravelBookWizardBootstrap {
  final TripSummary trip;
  final List<SourceMemory> memories;
  final Map<String, List<SourcePhoto>> photosByMemory;
  final Map<String, PhotoMetrics> photoMetrics;

  const _TravelBookWizardBootstrap({
    required this.trip,
    required this.memories,
    required this.photosByMemory,
    required this.photoMetrics,
  });

  Set<String> get memoryIds => memories.map((memory) => memory.id).toSet();

  int photoCountForMemoryIds(Set<String> selectedIds) {
    var count = 0;
    for (final memoryId in selectedIds) {
      count += (photosByMemory[memoryId] ?? const <SourcePhoto>[]).length;
    }
    return count;
  }
}

class _CoverChoice {
  final String photoId;
  final String localPath;
  final String memoryTitle;
  final String locationLabel;
  final PhotoMetrics? metrics;

  const _CoverChoice({
    required this.photoId,
    required this.localPath,
    required this.memoryTitle,
    required this.locationLabel,
    required this.metrics,
  });
}

class _WizardProgressHeader extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final String title;
  final String subtitle;

  const _WizardProgressHeader({
    required this.currentStep,
    required this.totalSteps,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var index = 0; index < totalSteps; index++) ...[
                Expanded(
                  child: AnimatedContainer(
                    duration: MotionDurations.card,
                    height: 6,
                    decoration: BoxDecoration(
                      color: index <= currentStep
                          ? AppColorTokens.of(context).visited
                          : AppColorTokens.of(context).surfaceSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                if (index < totalSteps - 1) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Text(
            l10n.travelBookStepOfTotal(currentStep + 1, totalSteps),
            style: TextStyle(
              color: AppColorTokens.of(context).textMuted,
              fontSize: 12,
              letterSpacing: 0.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              color: AppColorTokens.of(context).textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              color: AppColorTokens.of(context).textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _WizardFooter extends StatelessWidget {
  final bool canGoBack;
  final bool canContinue;
  final bool isFinalStep;
  final bool busy;
  final VoidCallback? onBack;
  final VoidCallback onNext;

  const _WizardFooter({
    required this.canGoBack,
    required this.canContinue,
    required this.isFinalStep,
    required this.busy,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final backButton = OutlinedButton(
      onPressed: canGoBack && !busy ? onBack : null,
      child: Text(l10n.travelBookWizardBack),
    );
    final nextButton = FilledButton(
      onPressed: canContinue && !busy ? onNext : null,
      child: busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(
              isFinalStep
                  ? l10n.travelBookWizardCreateBook
                  : l10n.travelBookWizardNext,
              textAlign: TextAlign.center,
            ),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: BoxDecoration(
        color: AppColorTokens.of(context).surface,
        border: Border(
          top: BorderSide(
            color: AppColorTokens.of(context).outlineStrong,
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stackActions =
                MediaQuery.textScalerOf(context).scale(1) > 1.4 ||
                constraints.maxWidth < 330;
            if (stackActions) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: double.infinity, child: nextButton),
                  const SizedBox(height: AppSpacing.xs),
                  SizedBox(width: double.infinity, child: backButton),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: backButton),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: nextButton),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _WizardInfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _WizardInfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColorTokens.of(context).surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColorTokens.of(context).outlineStrong),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColorTokens.of(context).visited.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColorTokens.of(context).visited),
          ),
          const SizedBox(width: 14),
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
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WizardMutedPanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _WizardMutedPanel({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColorTokens.of(context).surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColorTokens.of(context).outlineStrong),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColorTokens.of(context).textMuted),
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
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MemorySelectionTile extends StatelessWidget {
  final SourceMemory memory;
  final int photoCount;
  final bool selected;
  final ValueChanged<bool> onChanged;

  const _MemorySelectionTile({
    required this.memory,
    required this.photoCount,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PressableScale(
      child: InkWell(
        onTap: () => onChanged(!selected),
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColorTokens.of(context).surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? AppColorTokens.of(context).visited
                  : AppColorTokens.of(context).outlineStrong,
              width: selected ? 1.2 : 1,
            ),
          ),
          child: Row(
            children: [
              Checkbox(
                value: selected,
                activeColor: AppColorTokens.of(context).visited,
                onChanged: (value) => onChanged(value ?? false),
              ),
              const SizedBox(width: 8),
              Expanded(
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
                    const SizedBox(height: 6),
                    Text(
                      memory.locationLabel.isEmpty
                          ? LocaleFormatters.shortDate(context, memory.date)
                          : '${memory.locationLabel} • ${LocaleFormatters.shortDate(context, memory.date)}',
                      style: TextStyle(
                        color: AppColorTokens.of(context).textSecondary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.travelBookPhotoCount(photoCount),
                      style: TextStyle(
                        color: AppColorTokens.of(context).textMuted,
                        fontSize: 12,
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

class _CoverAutoCard extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;

  const _CoverAutoCard({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PressableScale(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColorTokens.of(context).surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? AppColorTokens.of(context).visited
                  : AppColorTokens.of(context).outlineStrong,
              width: selected ? 1.2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColorTokens.of(context).surfaceSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.auto_awesome_outlined,
                  color: AppColorTokens.of(context).planned,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.travelBookAutomaticCoverTitle,
                      style: TextStyle(
                        color: AppColorTokens.of(context).textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.travelBookAutomaticCoverSubtitle,
                      style: TextStyle(
                        color: AppColorTokens.of(context).textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle,
                  color: AppColorTokens.of(context).visited,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CoverChoiceCard extends StatelessWidget {
  final _CoverChoice choice;
  final bool selected;
  final VoidCallback onTap;

  const _CoverChoiceCard({
    required this.choice,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: AppColorTokens.of(context).surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? AppColorTokens.of(context).visited
                  : AppColorTokens.of(context).outlineStrong,
              width: selected ? 1.2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(17),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(
                        File(choice.localPath),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: AppColorTokens.of(context).surfaceSoft,
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: AppColorTokens.of(context).textMuted,
                          ),
                        ),
                      ),
                      if (selected)
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: AppColorTokens.of(context).visited,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Icon(
                              Icons.check,
                              size: 18,
                              color: AppContentContrastColors.foregroundOn(
                                AppColorTokens.of(context).visited,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      choice.memoryTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColorTokens.of(context).textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      choice.locationLabel.isEmpty
                          ? context.l10n.travelBookSelectedMemoryPhoto
                          : choice.locationLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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

class _CoverPreviewCard extends StatelessWidget {
  final TravelBookPageSpec spec;
  final TravelBookThemePack theme;

  const _CoverPreviewCard({required this.spec, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.travelBookWizardCoverPreviewTitle,
          style: TextStyle(
            color: AppColorTokens.of(context).textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        AspectRatio(
          aspectRatio: 297 / 210,
          child: TravelBookPagePreviewCard(
            spec: spec,
            theme: theme,
            localeTag: Localizations.localeOf(context).toLanguageTag(),
            compact: false,
            bookStyle: true,
            aspectRatio: 297 / 210,
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(color: AppColorTokens.of(context).textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: AppColorTokens.of(context).textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
