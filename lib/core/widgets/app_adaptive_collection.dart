import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import '../../app/design/app_design.dart';

/// Lazy collection rows have intrinsic height so large text can grow naturally.
/// Card count follows the region's item extent, independent of device identity.
class AppAdaptiveCollection extends StatelessWidget {
  const AppAdaptiveCollection({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.padding = EdgeInsets.zero,
    this.minExtent = 320,
    this.maxExtent = 440,
    this.gap = 12,
  });
  final int itemCount;
  final Widget Function(BuildContext, int, bool) itemBuilder;
  final EdgeInsets padding;
  final double minExtent, maxExtent, gap;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width =
          math.min(constraints.maxWidth, AppContentRole.wide.maxWidth) -
          padding.horizontal;
      final columns = math.max(1, ((width + gap) / (minExtent + gap)).floor());
      final cards = !context.adaptiveCapabilities.isShortWindow && columns > 1;
      final count = cards ? columns : 1;
      final extent = cards
          ? math.min(maxExtent, (width - gap * (count - 1)) / count)
          : width;
      return AppContentFrame(
        role: AppContentRole.wide,
        child: ListView.builder(
          padding: padding,
          itemCount: (itemCount / count).ceil(),
          itemBuilder: (context, row) => Padding(
            padding: EdgeInsets.only(
              bottom: row == (itemCount / count).ceil() - 1 ? 0 : gap,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var column = 0; column < count; column++) ...[
                  if (column > 0) SizedBox(width: gap),
                  SizedBox(
                    width: extent,
                    child: row * count + column < itemCount
                        ? itemBuilder(context, row * count + column, cards)
                        : null,
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
