import 'package:flutter/widgets.dart';

/// Maximum composition widths; local constraints always take precedence.
enum AppContentRole {
  readable(720),
  form(720),
  settings(840),
  explorer(960),
  wideDetail(1180),
  wide(1440),
  fullBleed(double.infinity);

  const AppContentRole(this.maxWidth);
  final double maxWidth;
}

class AppContentFrame extends StatelessWidget {
  const AppContentFrame({
    super.key,
    required this.child,
    this.role = AppContentRole.readable,
  });
  final Widget child;
  final AppContentRole role;
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: role.maxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}
