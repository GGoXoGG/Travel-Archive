import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/memory/application/memory_create_title_resolver.dart';
import 'dart:io';

void main() {
  group('resolveMemoryCreateTitle', () {
    test('keeps a title typed by the person', () {
      expect(
        resolveMemoryCreateTitle(
          enteredTitle: '  My day  ',
          poiName: 'Hagia Sophia',
          fallbackTitle: 'Memory',
        ),
        'My day',
      );
    });

    test('uses POI name only when the title is blank', () {
      expect(
        resolveMemoryCreateTitle(
          enteredTitle: '   ',
          poiName: '  Hagia Sophia  ',
          placeName: 'Istanbul',
          fallbackTitle: 'Memory',
        ),
        'Hagia Sophia',
      );
    });

    test('falls back through place, snapshot and localized memory title', () {
      expect(
        resolveMemoryCreateTitle(placeName: 'Ankara', fallbackTitle: 'Memory'),
        'Ankara',
      );
      expect(
        resolveMemoryCreateTitle(
          snapshotName: 'Cappadocia',
          fallbackTitle: 'Memory',
        ),
        'Cappadocia',
      );
      expect(resolveMemoryCreateTitle(fallbackTitle: 'Memory'), 'Memory');
    });
  });

  test('quick details keeps the title field empty until commit', () {
    final source = File(
      'lib/features/home/presentation/quick_add_memory_screen.dart',
    ).readAsStringSync();
    expect(source, isNot(contains('prefillTitle: _autoTitle')));
  });
}
