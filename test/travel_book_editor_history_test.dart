import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_editor_history.dart';

void main() {
  test('editor history supports multi-step undo redo and branching', () {
    final history = TravelBookEditorHistory<String>(capacity: 2);
    history.record(before: 'a', after: 'b', equals: false);
    history.record(before: 'b', after: 'c', equals: false);
    expect(history.undo('c'), 'b');
    expect(history.undo('b'), 'a');
    expect(history.redo('a'), 'b');
    history.record(before: 'b', after: 'branch', equals: false);
    expect(history.canRedo, isFalse);
  });

  test('editor history remains bounded', () {
    final history = TravelBookEditorHistory<int>(capacity: 2);
    history.record(before: 0, after: 1, equals: false);
    history.record(before: 1, after: 2, equals: false);
    history.record(before: 2, after: 3, equals: false);
    expect(history.undoDepth, 2);
    expect(history.undo(3), 2);
    expect(history.undo(2), 1);
    expect(history.undo(1), isNull);
  });
}
