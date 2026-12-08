/// Bounded, session-only command history. It stores immutable editor-state
/// snapshots, clears redo after a divergent edit, and intentionally is not
/// persisted: autosave remains the current document state after reopening.
class TravelBookEditorHistory<T> {
  final int capacity;
  final List<T> _undo = <T>[];
  final List<T> _redo = <T>[];

  TravelBookEditorHistory({this.capacity = 80}) : assert(capacity > 0);

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  int get undoDepth => _undo.length;
  int get redoDepth => _redo.length;

  void record({required T before, required T after, required bool equals}) {
    if (equals) return;
    _undo.add(before);
    if (_undo.length > capacity) _undo.removeAt(0);
    _redo.clear();
  }

  T? undo(T current) {
    if (_undo.isEmpty) return null;
    final previous = _undo.removeLast();
    _redo.add(current);
    return previous;
  }

  T? redo(T current) {
    if (_redo.isEmpty) return null;
    final next = _redo.removeLast();
    _undo.add(current);
    if (_undo.length > capacity) _undo.removeAt(0);
    return next;
  }

  void clear() {
    _undo.clear();
    _redo.clear();
  }
}
