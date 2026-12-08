import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'package:flutter/rendering.dart';

/// Shared fallback for standalone utility/form actions requesting expansion.
class AppButtonWidthPolicy extends SingleChildRenderObjectWidget {
  const AppButtonWidthPolicy({super.key, required super.child});
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderButtonWidthPolicy();
}

class _RenderButtonWidthPolicy extends RenderProxyBox {
  BoxConstraints _inner(BoxConstraints outer) => outer.maxWidth >= 520
      ? outer.copyWith(minWidth: 0, maxWidth: 250)
      : outer;
  @override
  void performLayout() {
    child!.layout(_inner(constraints), parentUsesSize: true);
    size = constraints.constrain(child!.size);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(child!.getDryLayout(_inner(constraints)));
  @override
  double computeMaxIntrinsicHeight(double width) =>
      child!.getMaxIntrinsicHeight(width >= 520 ? 250 : width);
  @override
  double computeMinIntrinsicHeight(double width) =>
      child!.getMinIntrinsicHeight(width >= 520 ? 250 : width);
}

/// Actions follow their local region; large text can grow vertically.
class AppActionCluster extends StatelessWidget {
  const AppActionCluster({
    super.key,
    required this.children,
    this.stack = false,
  });
  final List<Widget> children;
  final bool stack;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 520;
      final stacked = stack || MediaQuery.textScalerOf(context).scale(1) > 1.3;
      final width = wide
          ? math.min(250.0, constraints.maxWidth)
          : stacked
          ? constraints.maxWidth
          : math.max(
              0.0,
              (constraints.maxWidth - 8 * (children.length - 1)) /
                  math.max(1, children.length),
            );
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final child in children)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: width, minHeight: 48),
              child: SizedBox(width: wide ? null : width, child: child),
            ),
        ],
      );
    },
  );
}
