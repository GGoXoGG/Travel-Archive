import 'package:flutter/widgets.dart';
import '../../app/design/app_design.dart';

/// Keeps both content elements mounted while switching reading composition.
class AppSupportingContent extends StatelessWidget {
  const AppSupportingContent({
    super.key,
    required this.primary,
    this.supporting,
    this.supportingFraction = .32,
    this.supportingMaxWidth = 380,
  });
  final Widget primary;
  final Widget? supporting;
  final double supportingFraction, supportingMaxWidth;
  @override
  Widget build(BuildContext context) => supporting == null
      ? primary
      : LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                supporting != null &&
                context.adaptiveCapabilities.supportsGeneralTwoPane &&
                constraints.maxWidth >= 760;
            final supportWidth = (constraints.maxWidth * supportingFraction)
                .clamp(320.0, supportingMaxWidth);
            return Flex(
              direction: wide ? Axis.horizontal : Axis.vertical,
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  flex: wide ? 1 : 0,
                  child: AppContentFrame(child: primary),
                ),
                SizedBox(width: wide ? 24 : 0, height: wide ? 0 : 24),
                SizedBox(
                  width: wide ? supportWidth : constraints.maxWidth,
                  child: supporting,
                ),
              ],
            );
          },
        );
}
