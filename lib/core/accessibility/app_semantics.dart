import 'package:flutter/material.dart';

/// Each accessibility wrapper maps to
/// one user-facing concept, which prevents duplicated TalkBack output.
class AppSemanticHeading extends StatelessWidget {
  final String label;
  final Widget child;

  const AppSemanticHeading({
    super.key,
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: label,
    child: ExcludeSemantics(child: child),
  );
}

class AppSemanticStatus extends StatelessWidget {
  final String label;
  final String? value;
  final Widget child;
  final bool liveRegion;

  const AppSemanticStatus({
    super.key,
    required this.label,
    required this.child,
    this.value,
    this.liveRegion = false,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: liveRegion,
    label: label,
    value: value,
    child: child,
  );
}

class AppAccessibleIconButton extends StatelessWidget {
  final String label;
  final String? hint;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? color;
  final String? tooltip;

  const AppAccessibleIconButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.hint,
    this.color,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onPressed != null,
    label: label,
    hint: hint,
    excludeSemantics: true,
    child: Tooltip(
      message: tooltip ?? label,
      child: SizedBox.square(
        dimension: 48,
        child: IconButton(
          onPressed: onPressed,
          icon: Icon(icon, color: color),
          tooltip: null,
          style: IconButton.styleFrom(
            minimumSize: const Size.square(48),
            fixedSize: const Size.square(48),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.padded,
          ),
        ),
      ),
    ),
  );
}
