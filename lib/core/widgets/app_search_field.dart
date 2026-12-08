import 'package:flutter/material.dart';

import '../../app/design/app_design.dart';

enum AppSearchFieldVariant { page, inline, sheet, map }

/// A single-surface search control with one padding layer.
class AppSearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hintText;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final String? clearTooltip;
  final bool autofocus;
  final AppSearchFieldVariant variant;

  const AppSearchField({
    super.key,
    required this.controller,
    this.focusNode,
    required this.hintText,
    required this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.clearTooltip,
    this.autofocus = false,
    this.variant = AppSearchFieldVariant.page,
  });

  const AppSearchField.inline({
    super.key,
    required this.controller,
    this.focusNode,
    required this.hintText,
    required this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.clearTooltip,
    this.autofocus = false,
  }) : variant = AppSearchFieldVariant.inline;

  const AppSearchField.sheet({
    super.key,
    required this.controller,
    this.focusNode,
    required this.hintText,
    required this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.clearTooltip,
    this.autofocus = false,
  }) : variant = AppSearchFieldVariant.sheet;

  const AppSearchField.map({
    super.key,
    required this.controller,
    this.focusNode,
    required this.hintText,
    required this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.clearTooltip,
    this.autofocus = false,
  }) : variant = AppSearchFieldVariant.map;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final metrics = AppLayoutMetrics.of(context);
    final minHeight = switch (variant) {
      AppSearchFieldVariant.page => metrics.searchFieldMinHeight,
      AppSearchFieldVariant.inline ||
      AppSearchFieldVariant.sheet ||
      AppSearchFieldVariant.map => 48.0,
    };
    final verticalPadding = variant == AppSearchFieldVariant.page ? 15.0 : 11.0;
    return Semantics(
      textField: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceRaised,
            borderRadius: AppRadius.borderCompactSurface,
            border: Border.all(color: colors.outlineSoft),
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            autofocus: autofocus,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            textInputAction: TextInputAction.search,
            style: AppTypography.bodyPrimary(colors.textPrimary),
            decoration: InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              isDense: true,
              hintText: hintText,
              hintStyle: AppTypography.body(colors.textMuted),
              contentPadding: EdgeInsets.symmetric(vertical: verticalPadding),
              prefixIconConstraints: const BoxConstraints(minWidth: 48),
              prefixIcon: Icon(Icons.search_rounded, color: colors.iconMuted),
              suffixIconConstraints: const BoxConstraints(minWidth: 48),
              suffixIcon: controller.text.isEmpty || onClear == null
                  ? null
                  : Semantics(
                      label:
                          clearTooltip ??
                          MaterialLocalizations.of(context).deleteButtonTooltip,
                      button: true,
                      excludeSemantics: true,
                      child: IconButton(
                        tooltip:
                            clearTooltip ??
                            MaterialLocalizations.of(
                              context,
                            ).deleteButtonTooltip,
                        onPressed: onClear,
                        icon: Icon(
                          Icons.close_rounded,
                          color: colors.iconMuted,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
