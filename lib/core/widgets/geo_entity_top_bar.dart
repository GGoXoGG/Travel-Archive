import 'package:flutter/material.dart';

import '../../app/design/app_design.dart';
import 'editorial_widgets.dart';

@immutable
class GeoEntityTopBarAction {
  const GeoEntityTopBarAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool destructive;
}

class GeoEntityTitleCollapseController extends ChangeNotifier {
  GeoEntityTitleCollapseController({this.threshold = 96, this.hysteresis = 12});

  final double threshold;
  final double hysteresis;
  bool _collapsed = false;

  bool get collapsed => _collapsed;

  void update(double scrollOffset) {
    final next = _collapsed
        ? scrollOffset >= threshold - hysteresis
        : scrollOffset > threshold + hysteresis;
    if (next == _collapsed) return;
    _collapsed = next;
    notifyListeners();
  }
}

class GeoEntityTopBar extends StatelessWidget {
  const GeoEntityTopBar({
    super.key,
    required this.title,
    required this.collapsed,
    required this.onBack,
    this.actions = const <GeoEntityTopBarAction>[],
  });

  final String title;
  final bool collapsed;
  final VoidCallback onBack;
  final List<GeoEntityTopBarAction> actions;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final reduceMotion = AppMotion.reduceMotionOf(context);
    final largeText = MediaQuery.textScalerOf(context).scale(1) >= 1.6;
    final visibleCount = largeText ? 1 : 2;
    final visible = actions.take(visibleCount).toList(growable: false);
    final overflow = actions.skip(visibleCount).toList(growable: false);
    return Semantics(
      container: true,
      header: true,
      label: title,
      child: SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Row(
            children: [
              EditorialIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: onBack,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: ExcludeSemantics(
                  child: AnimatedOpacity(
                    duration: reduceMotion ? Duration.zero : AppMotion.fast,
                    opacity: collapsed ? 1 : 0,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.topBarTitle(colors.textPrimary),
                    ),
                  ),
                ),
              ),
              for (final action in visible) ...[
                const SizedBox(width: AppSpacing.xxs),
                EditorialIconButton(
                  icon: action.icon,
                  tooltip: action.label,
                  onPressed: action.onPressed,
                ),
              ],
              if (overflow.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.xxs),
                SizedBox.square(
                  dimension: 48,
                  child: PopupMenuButton<int>(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).moreButtonTooltip,
                    icon: const Icon(Icons.more_horiz_rounded),
                    onSelected: (index) => overflow[index].onPressed(),
                    itemBuilder: (context) => [
                      for (var index = 0; index < overflow.length; index++)
                        PopupMenuItem<int>(
                          value: index,
                          child: Row(
                            children: [
                              Icon(
                                overflow[index].icon,
                                color: overflow[index].destructive
                                    ? colors.error
                                    : colors.iconPrimary,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(child: Text(overflow[index].label)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
