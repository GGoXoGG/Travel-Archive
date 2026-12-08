import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/search_providers.dart';

void main() {
  group('SearchRequestGate', () {
    test('only the newest query ticket is current', () {
      final gate = SearchRequestGate();
      final first = gate.begin(
        normalizedQuery: 'paris',
        localeTag: 'en',
        databaseGeneration: 3,
      );
      final second = gate.begin(
        normalizedQuery: 'rome',
        localeTag: 'en',
        databaseGeneration: 3,
      );

      expect(gate.isCurrent(first), isFalse);
      expect(gate.isCurrent(second), isTrue);
    });

    test('A1 → B → A2 does not revive the first A request', () {
      final gate = SearchRequestGate();
      final a1 = gate.begin(
        normalizedQuery: 'ankara',
        localeTag: 'tr',
        databaseGeneration: 1,
      );
      gate.begin(
        normalizedQuery: 'berlin',
        localeTag: 'tr',
        databaseGeneration: 1,
      );
      final a2 = gate.begin(
        normalizedQuery: 'ankara',
        localeTag: 'tr',
        databaseGeneration: 1,
      );

      expect(gate.isCurrent(a1), isFalse);
      expect(gate.isCurrent(a2), isTrue);
      expect(a1.revision, isNot(a2.revision));
    });

    test('locale/database changes and disposal invalidate prior work', () {
      final gate = SearchRequestGate();
      final before = gate.begin(
        normalizedQuery: 'museum',
        localeTag: 'en',
        databaseGeneration: 4,
      );
      final after = gate.begin(
        normalizedQuery: 'museum',
        localeTag: 'tr',
        databaseGeneration: 5,
      );

      expect(gate.isCurrent(before), isFalse);
      expect(gate.isCurrent(after), isTrue);
      gate.dispose();
      expect(gate.isCurrent(after), isFalse);
    });
  });
}
