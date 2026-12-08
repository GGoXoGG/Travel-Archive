import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_design.dart';
import '../../../app/providers/travel_book_providers.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../application/travel_book_source_service.dart';
import '../application/travel_book_color_utils.dart';
import '../domain/travel_book_source_spec.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_creation_progress.dart';
import 'travel_book_v2_l10n.dart';
import 'editor/travel_book_cover_color_picker.dart';

class TravelBookStudioWizardScreen extends ConsumerStatefulWidget {
  final TravelBookSourceSpec sourceSpec;

  TravelBookStudioWizardScreen({super.key, required String tripId})
    : sourceSpec = TravelBookSourceSpec.trip(tripId: tripId);

  const TravelBookStudioWizardScreen.fromSource({
    super.key,
    required this.sourceSpec,
  });

  @override
  ConsumerState<TravelBookStudioWizardScreen> createState() =>
      _TravelBookStudioWizardScreenState();
}

class _TravelBookStudioWizardScreenState
    extends ConsumerState<TravelBookStudioWizardScreen> {
  Future<_WizardData>? _dataFuture;
  final Set<String> _selectedMemoryIds = <String>{};
  bool _selectionInitialized = false;
  int _step = 0;
  bool _stepForward = true;
  bool _creating = false;
  String _pageBackgroundHex = '#FFFFFF';
  String _textColorHex = '#111827';
  bool _allowLowContrastText = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dataFuture ??= _loadData();
  }

  Future<_WizardData> _loadData() async {
    final source = await ref
        .read(travelBookSourceServiceProvider)
        .resolveSource(
          widget.sourceSpec,
          localeTag: Localizations.localeOf(context).toLanguageTag(),
        );
    return _WizardData(
      title: source.summary.title,
      memories: source.memories,
      photosByMemory: source.photosByMemory,
    );
  }

  String _selectionTitle(_WizardData data) =>
      widget.sourceSpec.kind == TravelBookSourceKind.selectedMemories &&
          widget.sourceSpec.title.trim().isEmpty
      ? context.l10n.travelBookSourceSelectedMemoriesName(
          _selectedMemoryIds.length,
        )
      : data.title;

  Future<void> _create(_WizardData data) async {
    if (_creating) return;
    if (_selectedMemoryIds.isEmpty) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.blocked,
        title: context.l10n.travelBookWizardSelectAtLeastOneMemory,
      );
      return;
    }
    setState(() => _creating = true);
    try {
      final coverPhotoId = data.firstPhotoFor(_selectedMemoryIds)?.id;
      final project = await ref
          .read(travelBookProjectServiceProvider)
          .createPolarstepsProject(
            sourceScope: BookSourceScope.fromSpec(
              sourceSpec:
                  widget.sourceSpec.kind ==
                      TravelBookSourceKind.selectedMemories
                  ? TravelBookSourceSpec.selectedMemories(
                      memoryIds: Set<String>.from(_selectedMemoryIds),
                      title: _selectionTitle(data),
                    )
                  : widget.sourceSpec,
              selectedMemoryIds:
                  _selectedMemoryIds.length == data.memories.length
                  ? null
                  : _selectedMemoryIds,
            ),
            prefs: TravelBookGenerationPrefs(
              // Theme variants are no longer a user-facing choice. Keep the
              // modern identifier as the persisted compatibility baseline.
              themeId: TravelBookThemeId.modernMagazine,
              formatId: TravelBookFormatId.polarstepsLandscape297x210,
              themeColorId: TravelBookThemeColorId.oceanBlue,
              pageBackgroundColorHex: _pageBackgroundHex,
              textColorHex: _textColorHex,
              allowLowContrastText: _allowLowContrastText,
              coverPhotoId: coverPhotoId,
              mapPagesEnabled: true,
              localeTag: Localizations.localeOf(context).toLanguageTag(),
            ),
          );
      if (!mounted) return;
      context.pushReplacement(
        '/travel-book/projects/${Uri.encodeComponent(project.id)}',
      );
    } catch (_) {
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.travelBookCreateFailed,
      );
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  void _setStep(int nextStep) {
    if (nextStep == _step) return;
    setState(() {
      _stepForward = nextStep > _step;
      _step = nextStep;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return FutureBuilder<_WizardData>(
      future: _dataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            body: AppStateView(
              kind: AppStateKind.loading,
              title: context.l10n.travelBookLoading,
              message: context.l10n.travelBookLoadingSelectedMemories,
            ),
          );
        }
        if (snapshot.hasError || snapshot.data == null) {
          return Scaffold(
            backgroundColor: colors.appBackground,
            body: AppStateView(
              kind: AppStateKind.error,
              title: context.l10n.travelBookSourceMemoriesLoadFailed,
              message: context.l10n.commonTryAgainLater,
            ),
          );
        }
        final data = snapshot.data!;
        if (!_selectionInitialized) {
          _selectionInitialized = true;
          _selectedMemoryIds.addAll(data.memories.map((memory) => memory.id));
        }
        return Scaffold(
          backgroundColor: colors.appBackground,
          body: AppContentFrame(
            role: AppContentRole.form,
            child: SafeArea(
              child: Column(
                children: [
                  _WizardHeader(
                    title: _selectionTitle(data),
                    step: _step,
                    colors: colors,
                    onBack: _step == 0
                        ? () => context.pop()
                        : () => _setStep(_step - 1),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                      children: [
                        TravelBookCreationProgress(currentIndex: _step + 1),
                        const SizedBox(height: 18),
                        MotionDirectionalSwitcher(
                          forward: _stepForward,
                          child: switch (_step) {
                            0 => _SourceStep(
                              key: const ValueKey('source'),
                              title: _selectionTitle(data),
                              data: data,
                              selectedIds: _selectedMemoryIds,
                              colors: colors,
                              onChanged: (id, selected) => setState(() {
                                selected
                                    ? _selectedMemoryIds.add(id)
                                    : _selectedMemoryIds.remove(id);
                              }),
                            ),
                            _ => _AppearanceStep(
                              key: const ValueKey('appearance'),
                              pageBackgroundHex: _pageBackgroundHex,
                              textColorHex: _textColorHex,
                              colors: colors,
                              onPageBackground: (value) => setState(() {
                                _pageBackgroundHex = value;
                                _textColorHex =
                                    travelBookResolveRecommendedTextHex(
                                      _textColorHex,
                                      value,
                                    );
                                _allowLowContrastText = false;
                              }),
                              onTextColor: (value) => setState(() {
                                _textColorHex = value;
                                _allowLowContrastText = false;
                              }),
                              onCustomPageBackground: _pickCustomPageBackground,
                              onCustomTextColor: _pickCustomTextColor,
                            ),
                          },
                        ),
                      ],
                    ),
                  ),
                  _WizardFooter(
                    colors: colors,
                    finalStep: _step == 1,
                    busy: _creating,
                    onPressed: () {
                      if (_step == 1) {
                        _create(data);
                      } else {
                        _setStep(_step + 1);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickCustomPageBackground() async {
    final selected = await showTravelBookCoverColorPicker(
      context,
      initialHex: _pageBackgroundHex,
      title: context.l10n.travelBookPageBackgroundTitle,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _pageBackgroundHex = selected;
      _textColorHex = travelBookResolveRecommendedTextHex(
        _textColorHex,
        selected,
      );
      _allowLowContrastText = false;
    });
  }

  Future<void> _pickCustomTextColor() async {
    final selected = await showTravelBookCoverColorPicker(
      context,
      initialHex: _textColorHex,
      title: context.l10n.travelBookTextColorTitle,
      previewBackgroundHex: _pageBackgroundHex,
      validator: (hex) =>
          travelBookHasReadableTextContrast(hex, _pageBackgroundHex)
          ? null
          : context.l10n.travelBookTextContrastBlocked,
      allowValidationOverride: true,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _textColorHex = selected;
      _allowLowContrastText = !travelBookHasReadableTextContrast(
        selected,
        _pageBackgroundHex,
      );
    });
  }
}

class _WizardHeader extends StatelessWidget {
  final String title;
  final int step;
  final AppColorTokens colors;
  final VoidCallback onBack;

  const _WizardHeader({
    required this.title,
    required this.step,
    required this.colors,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 18, 10),
    child: Row(
      children: [
        EditorialIconButton(
          onPressed: onBack,
          icon: Icons.arrow_back_rounded,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          context.l10n.homeTravelBooksTitle.toUpperCase(),
          style: TextStyle(
            color: colors.textMuted,
            fontSize: 10,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

class _SourceStep extends StatelessWidget {
  final String title;
  final _WizardData data;
  final Set<String> selectedIds;
  final AppColorTokens colors;
  final void Function(String, bool) onChanged;
  const _SourceStep({
    super.key,
    required this.title,
    required this.data,
    required this.selectedIds,
    required this.colors,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final photoCount = data.photoCountFor(selectedIds);
    final cover = data.firstPhotoFor(selectedIds);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.travelBookWizardChooseMemoriesTitle,
          style: _wizardTitle(colors),
        ),
        const SizedBox(height: 7),
        Text(
          context.l10n.travelBookWizardChooseMemoriesSubtitle,
          style: _wizardBody(colors),
        ),
        const SizedBox(height: 18),
        _CoverSnapshot(
          photo: cover,
          title: title,
          memoryCount: selectedIds.length,
          colors: colors,
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Text(
              context.l10n.travelBookMemories,
              style: _smallWizardTitle(colors),
            ),
            const Spacer(),
            Text(
              context.l10n.travelBookPhotoCount(photoCount),
              style: TextStyle(
                color: colors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final memory in data.memories) ...[
          _MemoryStoryRow(
            memory: memory,
            photo: _firstPhoto(data.photosByMemory[memory.id]),
            photoCount: data.photosByMemory[memory.id]?.length ?? 0,
            selected: selectedIds.contains(memory.id),
            colors: colors,
            onTap: () => onChanged(memory.id, !selectedIds.contains(memory.id)),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

SourcePhoto? _firstPhoto(List<SourcePhoto>? photos) =>
    photos == null || photos.isEmpty ? null : photos.first;

class _CoverSnapshot extends StatelessWidget {
  final SourcePhoto? photo;
  final String title;
  final int memoryCount;
  final AppColorTokens colors;

  const _CoverSnapshot({
    required this.photo,
    required this.title,
    required this.memoryCount,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final path = photo == null
        ? null
        : (photo!.thumbnailPath?.trim().isNotEmpty == true
              ? photo!.thumbnailPath
              : photo!.localPath);
    return Container(
      height: 176,
      decoration: BoxDecoration(
        color: colors.primaryInk,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colors.scrim.withValues(alpha: .16),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (path != null)
              Image.file(
                File(path),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox(),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: .1),
                    Colors.black.withValues(alpha: .74),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      context.l10n.travelBookCreateTitle.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        letterSpacing: .9,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.l10n.travelBookMemoriesSelectedCount(memoryCount),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .82),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemoryStoryRow extends StatelessWidget {
  final SourceMemory memory;
  final SourcePhoto? photo;
  final int photoCount;
  final bool selected;
  final AppColorTokens colors;
  final VoidCallback onTap;

  const _MemoryStoryRow({
    required this.memory,
    required this.photo,
    required this.photoCount,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final path = photo == null
        ? null
        : (photo!.thumbnailPath?.trim().isNotEmpty == true
              ? photo!.thumbnailPath
              : photo!.localPath);
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${memory.displayTitle}, ${selected ? context.l10n.travelBookStudioIncluded : context.l10n.travelBookStudioExcluded}',
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            height: 78,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: selected ? colors.surfaceRaised : colors.surfaceSoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? colors.accentWarm : colors.outlineSoft,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 62,
                    height: 62,
                    child: path == null
                        ? ColoredBox(
                            color: colors.canvasWarm,
                            child: Icon(
                              Icons.image_outlined,
                              color: colors.iconMuted,
                            ),
                          )
                        : Image.file(
                            File(path),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                ColoredBox(color: colors.canvasWarm),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        memory.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${memory.locationLabel.isEmpty ? context.l10n.travelBookMemories : memory.locationLabel} · ${context.l10n.travelBookPhotoCount(photoCount)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: AppMotion.fast,
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: selected ? colors.accentWarm : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? colors.accentWarm
                          : colors.outlineStrong,
                    ),
                  ),
                  child: selected
                      ? Icon(
                          Icons.check_rounded,
                          color: colors.primaryActionForeground,
                          size: 16,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppearanceStep extends StatelessWidget {
  final String pageBackgroundHex;
  final String textColorHex;
  final AppColorTokens colors;
  final ValueChanged<String> onPageBackground;
  final ValueChanged<String> onTextColor;
  final VoidCallback onCustomPageBackground;
  final VoidCallback onCustomTextColor;
  const _AppearanceStep({
    super.key,
    required this.pageBackgroundHex,
    required this.textColorHex,
    required this.colors,
    required this.onPageBackground,
    required this.onTextColor,
    required this.onCustomPageBackground,
    required this.onCustomTextColor,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        context.l10n.travelBookEditorAppearance,
        style: _wizardTitle(colors),
      ),
      const SizedBox(height: 18),
      Text(
        context.l10n.travelBookPageBackgroundTitle,
        style: _smallWizardTitle(colors),
      ),
      const SizedBox(height: 4),
      Text(
        context.l10n.travelBookPageBackgroundHelp,
        style: _wizardBody(colors),
      ),
      const SizedBox(height: 10),
      TravelBookColorGrid(
        itemCount: travelBookPageBackgroundPresets.length + 1,
        itemBuilder: (context, index, size) {
          if (index == travelBookPageBackgroundPresets.length) {
            return TravelBookCustomColorSwatch(
              label: context.l10n.travelBookCustomColorLabel,
              selected: !travelBookPageBackgroundPresets.contains(
                pageBackgroundHex,
              ),
              size: size,
              onTap: onCustomPageBackground,
            );
          }
          final hex = travelBookPageBackgroundPresets[index];
          return TravelBookPresetColorSwatch(
            hex: hex,
            selected: pageBackgroundHex == hex,
            size: size,
            onTap: () => onPageBackground(hex),
          );
        },
      ),
      const SizedBox(height: 18),
      Text(
        context.l10n.travelBookTextColorTitle,
        style: _smallWizardTitle(colors),
      ),
      const SizedBox(height: 10),
      Builder(
        builder: (context) {
          final choices = travelBookRecommendedTextColors(pageBackgroundHex);
          return TravelBookColorGrid(
            itemCount: choices.length + 1,
            itemBuilder: (context, index, size) {
              if (index == choices.length) {
                return TravelBookCustomColorSwatch(
                  label: context.l10n.travelBookCustomColorLabel,
                  selected: !choices.contains(textColorHex),
                  size: size,
                  onTap: onCustomTextColor,
                );
              }
              final hex = choices[index];
              return TravelBookPresetColorSwatch(
                hex: hex,
                selected: textColorHex == hex,
                enabled: travelBookHasReadableTextContrast(
                  hex,
                  pageBackgroundHex,
                ),
                size: size,
                onTap: () => onTextColor(hex),
              );
            },
          );
        },
      ),
    ],
  );
}

class _WizardFooter extends StatelessWidget {
  final AppColorTokens colors;
  final bool finalStep;
  final bool busy;
  final VoidCallback onPressed;
  const _WizardFooter({
    required this.colors,
    required this.finalStep,
    required this.busy,
    required this.onPressed,
  });
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: busy ? null : onPressed,
          icon: busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  finalStep
                      ? Icons.auto_stories_rounded
                      : Icons.arrow_forward_rounded,
                ),
          label: Text(
            finalStep
                ? context.l10n.travelBookWizardCreateBook
                : context.l10n.travelBookWizardNext,
          ),
        ),
      ),
    ),
  );
}

class _WizardData {
  final String title;
  final List<SourceMemory> memories;
  final Map<String, List<SourcePhoto>> photosByMemory;
  const _WizardData({
    required this.title,
    required this.memories,
    required this.photosByMemory,
  });
  int photoCountFor(Set<String> ids) =>
      ids.fold<int>(0, (sum, id) => sum + (photosByMemory[id]?.length ?? 0));
  SourcePhoto? firstPhotoFor(Set<String> ids) {
    for (final memory in memories) {
      if (!ids.contains(memory.id)) continue;
      final photos = photosByMemory[memory.id];
      if (photos != null && photos.isNotEmpty) return photos.first;
    }
    return null;
  }
}

TextStyle _wizardTitle(AppColorTokens colors) => TextStyle(
  color: colors.textPrimary,
  fontSize: 24,
  fontWeight: FontWeight.w800,
  height: 1.1,
);
TextStyle _wizardBody(AppColorTokens colors) =>
    TextStyle(color: colors.textSecondary, height: 1.45);

TextStyle _smallWizardTitle(AppColorTokens colors) => TextStyle(
  color: colors.textPrimary,
  fontSize: 14,
  fontWeight: FontWeight.w800,
);
