import 'package:flutter/material.dart';

import 'app_state_widgets.dart';

/// Reusable empty state widget for screens with no data.
/// Provides consistent look across app with icon, title, subtitle, and CTA button.
class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? buttonLabel;
  final VoidCallback? onButtonPressed;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.buttonLabel,
    this.onButtonPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppStateView(
      kind: AppStateKind.empty,
      icon: icon,
      title: title,
      message: subtitle,
      primaryActionLabel: buttonLabel,
      onPrimaryAction: onButtonPressed,
    );
  }
}
