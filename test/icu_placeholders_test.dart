import 'package:flutter_test/flutter_test.dart';
import '../tool/icu_placeholders.dart';

void main() {
  test('plural branch words are literals in every writing system', () {
    for (final word in ['memory', 'anı', 'Erinnerung', '思い出']) {
      expect(icuPlaceholders('{count, plural, one {$word} other {$word}}'), {
        'count',
      });
    }
  });
  test('nested arguments and selections retain every referenced name', () {
    expect(
      icuPlaceholders(
        '{gender, select, other {{count, plural, one {{name}} other {{count} memories for {name}}}}}',
      ),
      {'gender', 'count', 'name'},
    );
    expect(icuPlaceholders('From {city} at {date, date, short}'), {
      'city',
      'date',
    });
    expect(icuPlaceholders('No arguments'), isEmpty);
  });
  test('an unclosed argument cannot pass the release gate', () {
    expect(
      () => icuPlaceholders('{count, plural, other {broken}'),
      throwsFormatException,
    );
  });
}
