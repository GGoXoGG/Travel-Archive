import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/wikipedia_service.dart';
import 'package:travel_archive/core/widgets/localized_name_text.dart';
import 'package:travel_archive/features/nearby/application/nearby_discovery_provider.dart';
import 'package:travel_archive/features/nearby/presentation/nearby_list_sheet.dart';
import 'package:travel_archive/features/poi/presentation/poi_screen.dart';
import 'package:travel_archive/features/travel_place/presentation/travel_place_map_screen.dart';
import 'package:travel_archive/features/travel_place/presentation/travel_place_screen.dart';

void main() {
  test('poi localization files compile', () {
    expect(WikipediaService.buildPageUrl('Napoli', 'it'), isNotNull);
    expect(
      const DestinationScreen(countryId: 'IT', destinationId: 'napoli'),
      isA<Widget>(),
    );
    expect(
      const TravelPlaceMapScreen(countryId: 'IT', placeId: 'napoli'),
      isA<Widget>(),
    );
    expect(const PoiScreen(poiId: 'poi_test'), isA<Widget>());
    expect(
      const LocalizedPoiNameByIdText(
        poiId: 'poi_test',
        fallbackName: 'Fallback',
      ),
      isA<Widget>(),
    );
    expect(
      const NearbyListSheet(
        userLat: 0,
        userLon: 0,
        refreshTick: 0,
        poisAsync: AsyncData(<NearbyPoiItem>[]),
      ),
      isA<Widget>(),
    );
  });
}
