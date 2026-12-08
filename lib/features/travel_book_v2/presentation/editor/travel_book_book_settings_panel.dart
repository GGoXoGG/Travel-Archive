import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../../core/database/app_database.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/travel_book_editor_state.dart';
import '../travel_book_color_utils.dart';
import 'travel_book_cover_color_picker.dart';

/// Book-wide appearance only. Cover identity and ending-page content belong to
/// their pages, so this surface intentionally does not repeat those fields.
class TravelBookBookSettingsPanel extends StatelessWidget {
  final TravelBookProject project;
  final TravelBookEditorState state;
  final ValueChanged<TravelBookBookSettings> onSettingsChanged;
  final ValueChanged<bool>? onMapPagesEnabledChanged;

  // Kept temporarily at the constructor boundary so older callers and saved
  // Studio tests migrate without reintroducing the removed controls.
  final ValueChanged<String>? onTitleChanged;
  final ValueChanged<String>? onAuthorChanged;
  final ValueChanged<String>? onCoverBackgroundSelected;

  const TravelBookBookSettingsPanel({
    super.key,
    required this.project,
    required this.state,
    required this.onSettingsChanged,
    this.onMapPagesEnabledChanged,
    this.onTitleChanged,
    this.onAuthorChanged,
    this.onCoverBackgroundSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final coverSuggestion = state.cover.backgroundColorIsManual
        ? normalizeTravelBookHex(state.cover.backgroundColorHex)
        : null;
    final pageColorChoices = travelBookAppendCoverColorSuggestion(
      travelBookPageBackgroundPresets,
      coverColorHex: coverSuggestion,
      coverColorIsManual: coverSuggestion != null,
    );
    final textColorChoices = travelBookAppendCoverColorSuggestion(
      travelBookRecommendedTextColors(state.settings.pageBackgroundColorHex),
      coverColorHex: coverSuggestion,
      coverColorIsManual: coverSuggestion != null,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BookColorSection(
            title: context.l10n.travelBookPageBackgroundTitle,
            description: context.l10n.travelBookPageBackgroundHelp,
            values: pageColorChoices,
            selectedHex: state.settings.pageBackgroundColorHex,
            enabled: (hex) =>
                hex != coverSuggestion ||
                travelBookHasReadableTextContrast(
                  state.settings.textColorHex,
                  hex,
                ),
            onSelected: (hex) => onSettingsChanged(
              state.settings.copyWith(
                pageBackgroundColorHex: hex,
                textColorHex: travelBookResolveRecommendedTextHex(
                  state.settings.textColorHex,
                  hex,
                ),
                allowLowContrastText: false,
              ),
            ),
            onCustom: () async {
              final selected = await showTravelBookCoverColorPicker(
                context,
                initialHex: state.settings.pageBackgroundColorHex,
                title: context.l10n.travelBookPageBackgroundTitle,
              );
              if (selected == null || !context.mounted) return;
              onSettingsChanged(
                state.settings.copyWith(
                  pageBackgroundColorHex: selected,
                  textColorHex: travelBookResolveRecommendedTextHex(
                    state.settings.textColorHex,
                    selected,
                  ),
                  allowLowContrastText: false,
                ),
              );
            },
          ),
          const SizedBox(height: 26),
          _BookColorSection(
            title: context.l10n.travelBookTextColorTitle,
            values: textColorChoices,
            selectedHex: state.settings.textColorHex,
            enabled: (hex) => travelBookHasReadableTextContrast(
              hex,
              state.settings.pageBackgroundColorHex,
            ),
            onSelected: (hex) => onSettingsChanged(
              state.settings.copyWith(
                textColorHex: hex,
                allowLowContrastText: false,
              ),
            ),
            onCustom: () async {
              final selected = await showTravelBookCoverColorPicker(
                context,
                initialHex: state.settings.textColorHex,
                title: context.l10n.travelBookTextColorTitle,
                previewBackgroundHex: state.settings.pageBackgroundColorHex,
                validator: (hex) =>
                    travelBookHasReadableTextContrast(
                      hex,
                      state.settings.pageBackgroundColorHex,
                    )
                    ? null
                    : context.l10n.travelBookTextContrastBlocked,
                allowValidationOverride: true,
              );
              if (selected == null || !context.mounted) return;
              onSettingsChanged(
                state.settings.copyWith(
                  textColorHex: selected,
                  allowLowContrastText: !travelBookHasReadableTextContrast(
                    selected,
                    state.settings.pageBackgroundColorHex,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 26),
          Semantics(
            toggled: !state.settings.showStepText,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                context.l10n.travelBookEditorShowStepTextTitle,
                style: TextStyle(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                context.l10n.travelBookEditorShowStepTextSubtitle,
                style: TextStyle(color: colors.textSecondary),
              ),
              value: !state.settings.showStepText,
              onChanged: (value) => onSettingsChanged(
                state.settings.copyWith(showStepText: !value),
              ),
            ),
          ),
          Semantics(
            toggled: state.settings.showWeather,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                context.l10n.travelBookEditorShowWeatherTitle,
                style: TextStyle(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              value: state.settings.showWeather,
              onChanged: (value) => onSettingsChanged(
                state.settings.copyWith(showWeather: value),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookColorSection extends StatelessWidget {
  final String title;
  final String? description;
  final List<String> values;
  final String selectedHex;
  final bool Function(String hex)? enabled;
  final ValueChanged<String> onSelected;
  final VoidCallback onCustom;

  const _BookColorSection({
    required this.title,
    this.description,
    required this.values,
    required this.selectedHex,
    required this.onSelected,
    required this.onCustom,
    this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
        if (description?.trim().isNotEmpty == true) ...[
          const SizedBox(height: 5),
          Text(
            description!,
            style: TextStyle(color: colors.textSecondary, height: 1.35),
          ),
        ],
        const SizedBox(height: 12),
        TravelBookColorGrid(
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
              selected: hex == selectedHex,
              enabled: enabled?.call(hex) ?? true,
              size: size,
              onTap: () => onSelected(hex),
            );
          },
        ),
      ],
    );
  }
}
