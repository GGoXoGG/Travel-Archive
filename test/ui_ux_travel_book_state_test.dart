import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_book_v2_l10n.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  test(
    'Travel Book lifecycle keeps generation and export actions explicit',
    () {
      expect(TravelBookStatus.draft.canGenerate, isTrue);
      expect(TravelBookStatus.draft.canExport, isFalse);
      expect(TravelBookStatus.generating.canGenerate, isFalse);
      expect(TravelBookStatus.generating.canEdit, isFalse);
      expect(TravelBookStatus.ready.canGenerate, isTrue);
      expect(TravelBookStatus.ready.canExport, isTrue);
      expect(TravelBookStatus.ready.canEdit, isTrue);
      expect(TravelBookStatus.exporting.canExport, isFalse);
      expect(TravelBookStatus.failed.canGenerate, isTrue);
      expect(TravelBookStatus.failed.canExport, isFalse);
    },
  );

  test('Travel Book style choices use human labels instead of raw hex', () {
    for (final locale in const [
      'en',
      'tr',
      'de',
      'es',
      'fr',
      'pt',
      'zh',
      'ja',
      'ko',
    ]) {
      final copy = lookupMemoryMapLocalizations(Locale(locale));
      final labels = [
        copy.travelBookBackgroundChoiceName(1),
        copy.travelBookBackgroundChoiceName(2),
        copy.travelBookBackgroundChoiceName(3),
        copy.travelBookEditorAdvancedEditing,
        copy.travelBookEditorHideAdvancedEditing,
      ];

      expect(labels.every((label) => label.trim().isNotEmpty), isTrue);
      expect(labels.any((label) => label.contains('#')), isFalse);
    }
  });
}
