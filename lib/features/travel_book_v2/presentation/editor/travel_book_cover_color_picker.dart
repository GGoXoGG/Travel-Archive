import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_modal_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/travel_book_color_utils.dart';
import '../travel_book_v2_l10n.dart';

Future<String?> showTravelBookCoverColorPicker(
  BuildContext context, {
  required String initialHex,
  String? title,
  String? previewBackgroundHex,
  String? Function(String hex)? validator,
  bool allowValidationOverride = false,
}) {
  return showAppModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColorTokens.of(context).surface,
    builder: (_) => _TravelBookCoverColorPickerSheet(
      initialHex: initialHex,
      title: title,
      previewBackgroundHex: previewBackgroundHex,
      validator: validator,
      allowValidationOverride: allowValidationOverride,
    ),
  );
}

/// Keeps travel-book palettes within two rows: eight or fewer choices use
/// four columns, while nine or ten choices use five columns.
class TravelBookColorGrid extends StatelessWidget {
  const TravelBookColorGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.spacing = 12,
    this.runSpacing = 14,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index, double size)
  itemBuilder;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columnCount = itemCount > 8 ? 5 : 4;
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final cellWidth =
            (availableWidth - spacing * (columnCount - 1)) / columnCount;
        final swatchSize = cellWidth.clamp(
          columnCount == 5 ? 40.0 : 48.0,
          68.0,
        );
        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: [
            for (var index = 0; index < itemCount; index++)
              SizedBox(
                width: cellWidth,
                height: swatchSize,
                child: Center(child: itemBuilder(context, index, swatchSize)),
              ),
          ],
        );
      },
    );
  }
}

class TravelBookPresetColorSwatch extends StatelessWidget {
  const TravelBookPresetColorSwatch({
    super.key,
    required this.hex,
    required this.onTap,
    this.selected = false,
    this.enabled = true,
    this.size = 54,
    this.label,
  });

  final String hex;
  final VoidCallback onTap;
  final bool selected;
  final bool enabled;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final color = travelBookColorFromHex(hex);
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label ?? hex,
      child: InkWell(
        onTap: enabled ? onTap : null,
        customBorder: const CircleBorder(),
        child: Opacity(
          opacity: enabled ? 1 : .28,
          child: Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected
                    ? AppColorTokens.of(context).accentWarm
                    : AppColorTokens.of(context).outlineSoft,
                width: selected ? 3 : 1,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: selected
                  ? Icon(
                      Icons.check_rounded,
                      color: travelBookPreferredTextHex(hex) == '#FFFFFF'
                          ? Colors.white
                          : Colors.black,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class TravelBookBlurredPhotoSwatch extends StatelessWidget {
  const TravelBookBlurredPhotoSwatch({
    super.key,
    required this.onTap,
    required this.label,
    this.selected = false,
    this.size = 54,
  });

  final VoidCallback onTap;
  final String label;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF78909C), Color(0xFFD7CCC8), Color(0xFF789262)],
            ),
            border: Border.all(
              color: selected ? colors.accentWarm : colors.outlineSoft,
              width: selected ? 4 : 1,
            ),
          ),
          child: Icon(
            Icons.blur_on_rounded,
            color: Colors.white,
            size: size * 0.46,
            shadows: const [Shadow(color: Colors.black45, blurRadius: 5)],
          ),
        ),
      ),
    );
  }
}

class TravelBookCustomColorSwatch extends StatelessWidget {
  const TravelBookCustomColorSwatch({
    super.key,
    required this.onTap,
    required this.label,
    this.selected = false,
    this.size = 54,
  });

  final VoidCallback onTap;
  final String label;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const SweepGradient(
              colors: [
                Color(0xFFE53935),
                Color(0xFFFFB300),
                Color(0xFF43A047),
                Color(0xFF00ACC1),
                Color(0xFF3949AB),
                Color(0xFF8E24AA),
                Color(0xFFE53935),
              ],
            ),
            border: Border.all(
              color: selected ? colors.accentWarm : colors.outlineSoft,
              width: selected ? 4 : 1,
            ),
          ),
          child: Icon(
            Icons.palette_outlined,
            color: Colors.white,
            size: size * 0.42,
            shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
          ),
        ),
      ),
    );
  }
}

class _TravelBookCoverColorPickerSheet extends StatefulWidget {
  const _TravelBookCoverColorPickerSheet({
    required this.initialHex,
    this.title,
    this.previewBackgroundHex,
    this.validator,
    this.allowValidationOverride = false,
  });

  final String initialHex;
  final String? title;
  final String? previewBackgroundHex;
  final String? Function(String hex)? validator;
  final bool allowValidationOverride;

  @override
  State<_TravelBookCoverColorPickerSheet> createState() =>
      _TravelBookCoverColorPickerSheetState();
}

class _TravelBookCoverColorPickerSheetState
    extends State<_TravelBookCoverColorPickerSheet> {
  late HSVColor _color;
  String? _approvedInvalidHex;

  @override
  void initState() {
    super.initState();
    final normalized = normalizeTravelBookHex(widget.initialHex) ?? '#FFFFFF';
    _color = HSVColor.fromColor(travelBookColorFromHex(normalized));
    if (_color.saturation == 0) {
      _color = _color.withHue(210);
    }
  }

  String get _hex {
    final value = _color.toColor().toARGB32() & 0x00FFFFFF;
    return '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  String? get _validationMessage => widget.validator?.call(_hex);

  void _updateSaturationValue(Offset local, Size size) {
    final saturation = (local.dx / size.width).clamp(0.0, 1.0);
    final value = (1 - local.dy / size.height).clamp(0.0, 1.0);
    setState(() {
      _color = _color.withSaturation(saturation).withValue(value);
      _approvedInvalidHex = null;
    });
  }

  void _updateHue(double dx, double width) {
    setState(() {
      _color = _color.withHue((dx / width).clamp(0.0, 1.0) * 360);
      _approvedInvalidHex = null;
    });
  }

  Future<void> _approveInvalidColor() async {
    final requestedHex = _hex;
    final approved = await showAppDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.travelBookTextContrastWarningTitle),
        content: Text(context.l10n.travelBookTextContrastWarningBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.l10n.travelBookTextContrastUseAnyway),
          ),
        ],
      ),
    );
    if (!mounted || approved != true || requestedHex != _hex) return;
    setState(() => _approvedInvalidHex = requestedHex);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final validationMessage = _validationMessage;
    final invalidColorApproved =
        validationMessage != null && _approvedInvalidHex == _hex;
    final canSave = validationMessage == null || invalidColorApproved;
    final previewBackground = normalizeTravelBookHex(
      widget.previewBackgroundHex ?? '',
    );
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, 20, 24, 16 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title ??
                          context.l10n.travelBookEditorCustomBackgroundHex,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _color.toColor(),
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.outlineSoft),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _hex,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(constraints.maxWidth, 250);
                  return GestureDetector(
                    onTapDown: (event) =>
                        _updateSaturationValue(event.localPosition, size),
                    onPanStart: (event) =>
                        _updateSaturationValue(event.localPosition, size),
                    onPanUpdate: (event) =>
                        _updateSaturationValue(event.localPosition, size),
                    child: SizedBox.fromSize(
                      size: size,
                      child: CustomPaint(
                        painter: _SaturationValuePainter(hue: _color.hue),
                        foregroundPainter: _ColorSelectionPainter(
                          position: Offset(
                            _color.saturation * size.width,
                            (1 - _color.value) * size.height,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  return GestureDetector(
                    onTapDown: (event) =>
                        _updateHue(event.localPosition.dx, width),
                    onPanStart: (event) =>
                        _updateHue(event.localPosition.dx, width),
                    onPanUpdate: (event) =>
                        _updateHue(event.localPosition.dx, width),
                    child: SizedBox(
                      width: width,
                      height: 34,
                      child: CustomPaint(
                        painter: const _HuePainter(),
                        foregroundPainter: _HueSelectionPainter(
                          x: _color.hue / 360 * width,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),
              if (previewBackground != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: travelBookColorFromHex(previewBackground),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.outlineSoft),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Aa  Travel Archive',
                          style: TextStyle(
                            color: _color.toColor(),
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: validationMessage == null
                    ? const SizedBox.shrink()
                    : Row(
                        key: ValueKey(validationMessage),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            color: colors.error,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              validationMessage,
                              style: TextStyle(
                                color: colors.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              if (validationMessage != null) const SizedBox(height: 10),
              if (validationMessage != null &&
                  widget.allowValidationOverride &&
                  !invalidColorApproved)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _approveInvalidColor,
                    icon: const Icon(Icons.warning_amber_rounded),
                    label: Text(context.l10n.travelBookTextContrastUseAnyway),
                  ),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(context.l10n.commonCancel),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: canSave
                        ? () => Navigator.of(context).pop(_hex)
                        : null,
                    child: Text(context.l10n.commonSave),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaturationValuePainter extends CustomPainter {
  const _SaturationValuePainter({required this.hue});

  final double hue;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = BorderRadius.circular(16);
    canvas.save();
    canvas.clipRRect(radius.toRRect(rect));
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [Colors.white, HSVColor.fromAHSV(1, hue, 1, 1).toColor()],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black],
        ).createShader(rect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SaturationValuePainter oldDelegate) =>
      hue != oldDelegate.hue;
}

class _ColorSelectionPainter extends CustomPainter {
  const _ColorSelectionPainter({required this.position});

  final Offset position;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      position,
      9,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      position,
      11,
      Paint()
        ..color = Colors.black38
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_ColorSelectionPainter oldDelegate) =>
      position != oldDelegate.position;
}

class _HuePainter extends CustomPainter {
  const _HuePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRRect(BorderRadius.circular(17).toRRect(rect));
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFFFF0000),
            Color(0xFFFFFF00),
            Color(0xFF00FF00),
            Color(0xFF00FFFF),
            Color(0xFF0000FF),
            Color(0xFFFF00FF),
            Color(0xFFFF0000),
          ],
        ).createShader(rect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HueSelectionPainter extends CustomPainter {
  const _HueSelectionPainter({required this.x});

  final double x;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: Offset(x.clamp(3.0, size.width - 3.0), size.height / 2),
      width: 6,
      height: size.height + 6,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(3)),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_HueSelectionPainter oldDelegate) => x != oldDelegate.x;
}
