import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mutable detail surfaces retain data during provider refreshes', () {
    final country = File(
      'lib/features/country/presentation/country_screen.dart',
    ).readAsStringSync();
    final countryMap = File(
      'lib/features/country/presentation/country_map_screen.dart',
    ).readAsStringSync();
    final place = File(
      'lib/features/travel_place/presentation/travel_place_screen.dart',
    ).readAsStringSync();
    final poi = File(
      'lib/features/poi/presentation/poi_screen.dart',
    ).readAsStringSync();
    final trip = File(
      'lib/features/trips/presentation/trip_detail_screen.dart',
    ).readAsStringSync();

    for (final source in [country, countryMap, place, poi, trip]) {
      expect(source, contains('skipLoadingOnReload: true'));
      expect(source, contains('skipLoadingOnRefresh: true'));
    }
    expect(country, isNot(contains(r'placesAsync.isLoading}-${surfaceAsync')));
    expect(
      place,
      isNot(contains(r'poisAsync.isLoading}-${poisAsync.hasError')),
    );
    expect(trip, isNot(contains(r'${trip.id}-${trip.memoryCount}')));
  });

  test('trip cover picker is bounded and its grid owns scrolling', () {
    final source = File(
      'lib/features/trips/presentation/trip_detail_screen.dart',
    ).readAsStringSync();

    expect(source, contains('isScrollControlled: true'));
    expect(source, contains('FractionallySizedBox('));
    expect(source, contains('Expanded('));
    expect(
      source,
      isNot(
        contains('shrinkWrap: true,\n                itemCount: photos.length'),
      ),
    );
  });

  test('trip summary labels stay single-line in equal-height tiles', () {
    final source = File(
      'lib/features/trips/presentation/trip_detail_screen.dart',
    ).readAsStringSync();

    expect(source, contains('IntrinsicHeight('));
    expect(source, contains('crossAxisAlignment: CrossAxisAlignment.stretch'));
    expect(source, contains('fit: BoxFit.scaleDown'));
    expect(source, contains('softWrap: false'));
  });

  test('inactive Nearby route cannot globally move child-route feedback', () {
    final source = File(
      'lib/features/nearby/presentation/nearby_screen.dart',
    ).readAsStringSync();

    // Nearby no longer registers a global inset resolver. If it regains one,
    // the resolver must be restricted to the current route.
    if (source.contains('registerBottomInsetResolver(')) {
      expect(source, contains('ModalRoute.of(context)?.isCurrent != true'));
    }
  });

  test('Nearby root chrome does not infer back from shell history', () {
    final source = File(
      'lib/features/nearby/presentation/nearby_screen.dart',
    ).readAsStringSync();

    expect(source, contains('routeContract?.expectsVisibleLeading == true'));
    expect(source, isNot(contains('onBack: context.canPop() ?')));
  });

  test('memory place picker owns country-city-place hierarchy', () {
    final picker = File(
      'lib/features/memory/presentation/quick_memory_sheet.dart',
    ).readAsStringSync();
    final editor = File(
      'lib/features/memory/presentation/add_memory_screen.dart',
    ).readAsStringSync();

    expect(picker, contains('Widget _buildCountryList()'));
    expect(picker, contains('Future<void> _goUpOneGeographyLevel()'));
    expect(picker, contains('memoryPlacePickerCountryTitle'));
    expect(picker, isNot(contains('MemoryPoiPickerResult.browseAll')));
    expect(editor, isNot(contains("'/search?selectPoi=1'")));
  });
}
