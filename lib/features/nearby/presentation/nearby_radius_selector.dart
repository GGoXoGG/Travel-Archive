import 'package:flutter/material.dart';

import '../../../app/design/app_design.dart';
import '../../../core/utils/locale_formatters.dart';
import '../../../l10n/app_localizations.dart';
import '../application/nearby_radius_policy.dart';
import 'nearby_ui.dart';

String _radiusLabel(
  BuildContext context,
  double radius, {
  bool compact = false,
}) {
  final value = radius < 1000 ? radius.toInt() : radius ~/ 1000;
  final unit = radius < 1000 ? 'm' : 'km';
  return '${LocaleFormatters.integer(context, value)}${compact ? '' : ' '}$unit';
}

class NearbyRadiusSelector extends StatefulWidget {
  const NearbyRadiusSelector({
    super.key,
    required this.selectedRadiusMeters,
    required this.onChanged,
  });
  final double selectedRadiusMeters;
  final ValueChanged<double> onChanged;

  @override
  State<NearbyRadiusSelector> createState() => _NearbyRadiusSelectorState();
}

class _NearbyRadiusSelectorState extends State<NearbyRadiusSelector> {
  final _controller = MenuController();

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return MenuAnchor(
      controller: _controller,
      consumeOutsideTap: false,
      alignmentOffset: const Offset(0, 6),
      style: MenuStyle(
        alignment: Alignment.bottomLeft,
        backgroundColor: WidgetStatePropertyAll(colors.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(6),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(6)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: colors.outlineSoft),
          ),
        ),
      ),
      menuChildren: [
        for (final radius in NearbyRadiusPolicy.options)
          Semantics(
            selected: radius == widget.selectedRadiusMeters,
            child: MenuItemButton(
              key: ValueKey('nearby-radius-${radius.toInt()}'),
              style: ButtonStyle(
                minimumSize: const WidgetStatePropertyAll(Size(132, 48)),
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 14),
                ),
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                backgroundColor: WidgetStatePropertyAll(
                  radius == widget.selectedRadiusMeters
                      ? colors.selectedSurface
                      : Colors.transparent,
                ),
                foregroundColor: WidgetStatePropertyAll(colors.textPrimary),
              ),
              leadingIcon: Icon(
                radius == widget.selectedRadiusMeters
                    ? Icons.check_rounded
                    : Icons.circle_outlined,
                size: radius == widget.selectedRadiusMeters ? 18 : 8,
                color: radius == widget.selectedRadiusMeters
                    ? colors.accentWarm
                    : colors.outlineStrong,
              ),
              onPressed: () => widget.onChanged(radius),
              child: Text(
                _radiusLabel(context, radius),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
      builder: (context, controller, child) => NearbyMapTextButton(
        key: const ValueKey('nearby-radius-button'),
        label: _radiusLabel(
          context,
          widget.selectedRadiusMeters,
          compact: true,
        ),
        tooltip: context.l10n.nearbyRadiusTitle,
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}
