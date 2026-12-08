import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/travel_book_editor_state.dart';
import '../travel_book_v2_l10n.dart';

class TravelBookClosingPageEditorCard extends StatefulWidget {
  final TravelBookBookSettings settings;
  final ValueChanged<TravelBookBookSettings> onChanged;

  const TravelBookClosingPageEditorCard({
    super.key,
    required this.settings,
    required this.onChanged,
  });

  @override
  State<TravelBookClosingPageEditorCard> createState() =>
      _TravelBookClosingPageEditorCardState();
}

class _TravelBookClosingPageEditorCardState
    extends State<TravelBookClosingPageEditorCard> {
  late final TextEditingController _titleController;
  late final TextEditingController _reflectionController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.settings.closingPageTitle,
    );
    _reflectionController = TextEditingController(
      text: widget.settings.closingReflectionText,
    );
  }

  @override
  void didUpdateWidget(covariant TravelBookClosingPageEditorCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.closingPageTitle !=
            widget.settings.closingPageTitle &&
        _titleController.text != widget.settings.closingPageTitle) {
      _titleController.text = widget.settings.closingPageTitle;
    }
    if (oldWidget.settings.closingReflectionText !=
            widget.settings.closingReflectionText &&
        _reflectionController.text != widget.settings.closingReflectionText) {
      _reflectionController.text = widget.settings.closingReflectionText;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _reflectionController.dispose();
    super.dispose();
  }

  void _setClosingEnabled(bool value) {
    final next = _settingsWith(
      showClosingPage: value,
      closingPageTitle: _titleController.text,
      closingReflectionText: _reflectionController.text,
    );
    widget.onChanged(next);
  }

  void _updateClosingTextDraft() {
    widget.onChanged(
      _settingsWith(
        closingPageTitle: _titleController.text,
        closingReflectionText: _reflectionController.text,
      ),
    );
  }

  TravelBookBookSettings _settingsWith({
    bool? showClosingPage,
    String? closingPageTitle,
    String? closingReflectionText,
  }) {
    return TravelBookBookSettings(
      formatId: widget.settings.formatId,
      themeColorId: widget.settings.themeColorId,
      pageBackgroundColorHex: widget.settings.pageBackgroundColorHex,
      textColorHex: widget.settings.textColorHex,
      allowLowContrastText: widget.settings.allowLowContrastText,
      showStepText: widget.settings.showStepText,
      showWeather: widget.settings.showWeather,
      showClosingPage: showClosingPage ?? widget.settings.showClosingPage,
      closingPageTitle: closingPageTitle ?? widget.settings.closingPageTitle,
      closingReflectionText:
          closingReflectionText ?? widget.settings.closingReflectionText,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final enabled = widget.settings.showClosingPage;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: enabled
                                ? AppColorTokens.of(
                                    context,
                                  ).visited.withValues(alpha: 0.12)
                                : AppColorTokens.of(context).appBackground,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: AppColorTokens.of(context).outlineStrong,
                            ),
                          ),
                          child: Text(
                            enabled
                                ? l10n.travelBookEditorClosingPageEnabledBadge
                                : l10n.travelBookEditorClosingPageDisabledBadge,
                            style: TextStyle(
                              color: enabled
                                  ? AppColorTokens.of(context).visited
                                  : AppColorTokens.of(context).textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.travelBookEditorClosingPageSectionTitle,
                      style: TextStyle(
                        color: AppColorTokens.of(context).textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.travelBookEditorClosingPageSectionSubtitle,
                      style: TextStyle(
                        color: AppColorTokens.of(context).textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(value: enabled, onChanged: _setClosingEnabled),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: 16),
            Text(
              l10n.travelBookEditorClosingTitleTitle,
              style: TextStyle(
                color: AppColorTokens.of(context).textSecondary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.travelBookEditorClosingTitleSubtitle,
              style: TextStyle(
                color: AppColorTokens.of(context).textSecondary,
                fontSize: 12,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _titleController,
              maxLength: TravelBookBookSettings.closingPageTitleMaxLength,
              decoration: InputDecoration(
                labelText: l10n.travelBookEditorClosingTitleField,
              ),
              onChanged: (_) => _updateClosingTextDraft(),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.travelBookEditorClosingTextTitle,
              style: TextStyle(
                color: AppColorTokens.of(context).textSecondary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.travelBookEditorClosingTextSubtitle,
              style: TextStyle(
                color: AppColorTokens.of(context).textSecondary,
                fontSize: 12,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _reflectionController,
              minLines: 4,
              maxLines: 6,
              maxLength: TravelBookBookSettings.closingReflectionTextMaxLength,
              decoration: InputDecoration(
                labelText: l10n.travelBookEditorClosingTextField,
                alignLabelWithHint: true,
              ),
              onChanged: (_) => _updateClosingTextDraft(),
            ),
          ],
        ],
      ),
    );
  }
}
