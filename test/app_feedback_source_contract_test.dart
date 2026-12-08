import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib uses AppFeedback instead of raw snackbar plumbing', () {
    final dartSources = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));

    for (final source in dartSources) {
      final text = source.readAsStringSync();
      expect(text, isNot(contains('SnackBar(')), reason: source.path);
      expect(text, isNot(contains('showSnackBar(')), reason: source.path);
      expect(text, isNot(contains('ScaffoldMessenger')), reason: source.path);
      expect(text, isNot(contains('committedSnackBar')), reason: source.path);
      expect(text, isNot(contains('AppFeedback.show(')), reason: source.path);
      expect(
        text,
        isNot(contains('AppFeedback.showError(')),
        reason: source.path,
      );
      expect(
        text,
        isNot(contains('AppFeedback.showSuccess(')),
        reason: source.path,
      );
    }
  });
}
