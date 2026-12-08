import 'package:flutter/widgets.dart';

/// A valid popover anchor within the current Flutter view, including iPad
/// split view. Capture it before awaiting export work or opening another modal.
Rect shareSheetOrigin(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return Rect.fromLTWH(size.width / 2, size.height / 2, 1, 1);
}
