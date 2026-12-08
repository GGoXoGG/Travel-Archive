import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../../core/widgets/app_fullscreen_route.dart';
import '../../../../core/widgets/app_modal_sheet.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/editorial_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/travel_book_color_utils.dart';
import '../../application/travel_book_source_service.dart';
import '../../domain/travel_book_editor_state.dart';
import '../travel_book_v2_l10n.dart';
import 'travel_book_cover_color_picker.dart';

class TravelBookStudioPhotoThumb extends StatelessWidget {
  const TravelBookStudioPhotoThumb({super.key, required this.photo});

  final SourcePhoto photo;

  @override
  Widget build(BuildContext context) {
    final path = photo.thumbnailPath?.trim().isNotEmpty == true
        ? photo.thumbnailPath!.trim()
        : photo.localPath;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.file(
        File(path),
        fit: BoxFit.cover,
        cacheWidth: 160,
        errorBuilder: (_, _, _) => ColoredBox(
          color: AppColorTokens.of(context).surfaceSoft,
          child: const Icon(Icons.broken_image_outlined),
        ),
      ),
    );
  }
}

class TravelBookMemoryTextResult {
  const TravelBookMemoryTextResult(this.title, this.date, this.note);

  final String title;
  final String date;
  final String note;
}

Future<TravelBookMemoryTextResult?> showTravelBookMemoryTextEditor(
  BuildContext context,
  TravelBookEditorStepState step,
) => showAppModalBottomSheet<TravelBookMemoryTextResult>(
  context: context,
  isScrollControlled: true,
  backgroundColor: AppColorTokens.of(context).surface,
  builder: (_) => TravelBookFocusedTextSheet(
    title: context.l10n.travelBookEditorContent,
    fields: [
      TravelBookEditField(context.l10n.travelBookEditTitle, step.title),
      TravelBookEditField(
        context.l10n.travelBookEditDate,
        step.dateLabel,
        date: true,
      ),
      TravelBookEditField(
        context.l10n.travelBookEditStory,
        step.note ?? '',
        lines: 5,
      ),
    ],
    buildResult: (values) => TravelBookMemoryTextResult(
      values[0].trim(),
      values[1].trim(),
      values[2].trim(),
    ),
  ),
);

Future<TravelBookCoverConfig?> showTravelBookCoverTextEditor(
  BuildContext context,
  TravelBookCoverConfig cover,
) => showAppModalBottomSheet<TravelBookCoverConfig>(
  context: context,
  isScrollControlled: true,
  backgroundColor: AppColorTokens.of(context).surface,
  builder: (_) => TravelBookFocusedTextSheet(
    title: context.l10n.travelBookEditCover,
    fields: [
      TravelBookEditField(context.l10n.travelBookEditTitle, cover.title),
      TravelBookEditField(
        context.l10n.travelBookCoverYear,
        cover.yearLabel,
        year: true,
      ),
    ],
    buildResult: (values) => cover.copyWith(
      title: values[0].trim(),
      subtitle: null,
      yearLabel: values[1].trim(),
      yearLabelIsManual: true,
    ),
  ),
);

Future<TravelBookBookSettings?> showTravelBookEndingEditor(
  BuildContext context,
  TravelBookBookSettings settings,
) => showAppModalBottomSheet<TravelBookBookSettings>(
  context: context,
  isScrollControlled: true,
  backgroundColor: AppColorTokens.of(context).surface,
  builder: (_) => TravelBookFocusedTextSheet(
    title: context.l10n.travelBookEditorEditEnding,
    fields: [
      TravelBookEditField(
        context.l10n.travelBookEditTitle,
        settings.closingPageTitle,
        maxLength: TravelBookBookSettings.closingPageTitleMaxLength,
      ),
      TravelBookEditField(
        context.l10n.travelBookEditStory,
        settings.closingReflectionText,
        lines: 6,
        maxLength: TravelBookBookSettings.closingReflectionTextMaxLength,
      ),
    ],
    buildResult: (values) => settings.copyWith(
      showClosingPage: true,
      closingPageTitle: values[0].trim(),
      closingReflectionText: values[1].trim(),
    ),
  ),
);

class TravelBookEditField {
  const TravelBookEditField(
    this.label,
    this.value, {
    this.lines = 1,
    this.date = false,
    this.year = false,
    this.maxLength,
  });

  final String label;
  final String value;
  final int lines;
  final bool date;
  final bool year;
  final int? maxLength;
}

class TravelBookFocusedTextSheet<T> extends StatefulWidget {
  const TravelBookFocusedTextSheet({
    super.key,
    required this.title,
    required this.fields,
    required this.buildResult,
  });

  final String title;
  final List<TravelBookEditField> fields;
  final T Function(List<String>) buildResult;

  @override
  State<TravelBookFocusedTextSheet<T>> createState() =>
      _TravelBookFocusedTextSheetState<T>();
}

class _TravelBookFocusedTextSheetState<T>
    extends State<TravelBookFocusedTextSheet<T>> {
  late final List<TextEditingController> _controllers = [
    for (final field in widget.fields) TextEditingController(text: field.value),
  ];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(
                    widget.buildResult([for (final c in _controllers) c.text]),
                  ),
                  child: Text(context.l10n.commonSave),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (var index = 0; index < widget.fields.length; index++) ...[
              if (widget.fields[index].date || widget.fields[index].year)
                Semantics(
                  button: true,
                  label: widget.fields[index].label,
                  child: InkWell(
                    onTap: () => widget.fields[index].year
                        ? _pickYear(index)
                        : _pickDate(index),
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: widget.fields[index].label,
                        suffixIcon: Icon(
                          widget.fields[index].year
                              ? Icons.event_outlined
                              : Icons.calendar_month_outlined,
                        ),
                      ),
                      child: Text(_controllers[index].text),
                    ),
                  ),
                )
              else
                TextField(
                  controller: _controllers[index],
                  maxLength: widget.fields[index].maxLength,
                  minLines: widget.fields[index].lines,
                  maxLines: widget.fields[index].lines,
                  textInputAction: widget.fields[index].lines > 1
                      ? TextInputAction.newline
                      : TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: widget.fields[index].label,
                  ),
                ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    ),
  );

  Future<void> _pickDate(int index) async {
    final now = DateTime.now();
    final parsed = DateTime.tryParse(_controllers[index].text.trim());
    final selected = await showDatePicker(
      context: context,
      initialDate: parsed ?? now,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year + 10),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _controllers[index].text = MaterialLocalizations.of(
        context,
      ).formatMediumDate(selected);
    });
  }

  Future<void> _pickYear(int index) async {
    final now = DateTime.now();
    final current = int.tryParse(_controllers[index].text) ?? now.year;
    final selected = await showAppModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColorTokens.of(context).surface,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: 360,
          child: ListView.builder(
            itemCount: 121,
            itemBuilder: (context, itemIndex) {
              final year = now.year + 10 - itemIndex;
              return ListTile(
                selected: year == current,
                title: Text('$year'),
                trailing: year == current
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.of(context).pop(year),
              );
            },
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() => _controllers[index].text = '$selected');
  }
}

Future<String?> showTravelBookPhotoPicker(
  BuildContext context,
  List<SourcePhoto> photos, {
  String? selectedId,
}) => showAppFullscreenRoute<String>(
  context: context,
  builder: (_) => Scaffold(
    backgroundColor: AppColorTokens.of(context).appBackground,
    body: SafeArea(
      child: Column(
        children: [
          AppScreenHeader(
            family: AppScreenHeaderFamily.child,
            title: context.l10n.travelBookEditorCoverPhoto,
            leading: EditorialIconButton(
              icon: Icons.close_rounded,
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: AppSpacing.siblingGap,
                mainAxisSpacing: AppSpacing.siblingGap,
              ),
              itemCount: photos.length,
              itemBuilder: (context, index) {
                final photo = photos[index];
                return Semantics(
                  button: true,
                  selected: photo.id == selectedId,
                  label:
                      '${context.l10n.travelBookEditorCoverPhoto} ${index + 1}',
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(photo.id),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        TravelBookStudioPhotoThumb(photo: photo),
                        if (photo.id == selectedId)
                          const Align(
                            alignment: Alignment.topRight,
                            child: Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(
                                Icons.check_circle,
                                color: Colors.white,
                              ),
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
  ),
);

Future<({String hex, bool useBlurredPhoto})?> showTravelBookBackgroundPicker(
  BuildContext context,
  String selected, {
  required bool useBlurredPhoto,
  required String pageBackgroundColorHex,
}) => showAppModalBottomSheet<({String hex, bool useBlurredPhoto})>(
  context: context,
  backgroundColor: AppColorTokens.of(context).surface,
  builder: (_) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.travelBookEditorBackground,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 18),
          Builder(
            builder: (context) {
              final colorChoices = travelBookCoverBackgroundChoices(
                pageBackgroundColorHex,
              );
              return TravelBookColorGrid(
                itemCount: colorChoices.length + 2,
                itemBuilder: (context, index, swatchSize) {
                  if (index == 0) {
                    return TravelBookBlurredPhotoSwatch(
                      size: swatchSize,
                      selected: useBlurredPhoto,
                      label:
                          context.l10n.travelBookEditorBlurredPhotoBackground,
                      onTap: () => Navigator.of(
                        context,
                      ).pop((hex: selected, useBlurredPhoto: true)),
                    );
                  }
                  if (index == colorChoices.length + 1) {
                    return TravelBookCustomColorSwatch(
                      size: swatchSize,
                      selected:
                          !useBlurredPhoto &&
                          !colorChoices.contains(selected.toUpperCase()),
                      label: context.l10n.travelBookEditorCustomBackgroundHex,
                      onTap: () async {
                        final custom = await showTravelBookCoverColorPicker(
                          context,
                          initialHex: selected,
                        );
                        if (context.mounted && custom != null) {
                          Navigator.of(
                            context,
                          ).pop((hex: custom, useBlurredPhoto: false));
                        }
                      },
                    );
                  }
                  final hex = colorChoices[index - 1];
                  return TravelBookPresetColorSwatch(
                    hex: hex,
                    size: swatchSize,
                    selected: !useBlurredPhoto && hex == selected,
                    onTap: () => Navigator.of(
                      context,
                    ).pop((hex: hex, useBlurredPhoto: false)),
                  );
                },
              );
            },
          ),
        ],
      ),
    ),
  ),
);
