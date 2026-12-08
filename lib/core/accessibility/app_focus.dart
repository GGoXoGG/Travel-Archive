import 'package:flutter/material.dart';

/// Captures a durable focus source before a transient route is opened.
///
/// The helper deliberately keeps no ownership of the node: callers continue
/// to own and dispose their [FocusNode]. A restore is ignored when the source
/// disappeared, became disabled, or cannot receive focus anymore.
class AppFocusRestorer {
  final FocusNode? _source;

  const AppFocusRestorer._(this._source);

  factory AppFocusRestorer.capture({FocusNode? source}) {
    return AppFocusRestorer._(source ?? FocusManager.instance.primaryFocus);
  }

  void restore() {
    final source = _source;
    if (source == null || !source.canRequestFocus || source.context == null) {
      return;
    }
    // Restoring an editable node also restores the IME. A dismissed modal or
    // a returned route must not reopen a keyboard the user already closed.
    if (_belongsToEditableText(source)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (source.canRequestFocus &&
          source.context != null &&
          !_belongsToEditableText(source)) {
        source.requestFocus();
      }
    });
  }

  static bool _belongsToEditableText(FocusNode node) {
    final context = node.context;
    if (context == null) return false;
    return context.widget is EditableText ||
        context.findAncestorWidgetOfExactType<EditableText>() != null;
  }
}

/// A keyboard and semantics traversal root for a transient modal surface.
class AppModalFocusScope extends StatefulWidget {
  final Widget child;
  final FocusNode? initialFocus;

  const AppModalFocusScope({super.key, required this.child, this.initialFocus});

  @override
  State<AppModalFocusScope> createState() => _AppModalFocusScopeState();
}

class _AppModalFocusScopeState extends State<AppModalFocusScope> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final focus = widget.initialFocus;
      if (mounted && focus != null && focus.canRequestFocus) {
        focus.requestFocus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return FocusTraversalGroup(
      policy: WidgetOrderTraversalPolicy(),
      child: FocusScope(autofocus: true, child: widget.child),
    );
  }
}

/// Moves focus to a field only after its error has been rendered.
void focusFirstInvalidField(FocusNode? focusNode) {
  if (focusNode == null || !focusNode.canRequestFocus) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (focusNode.canRequestFocus && focusNode.context != null) {
      focusNode.requestFocus();
    }
  });
}
