import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Ayarlar şehir seçicisi VNext kataloğunu doğrudan ve salt okunur kullanır',
    () {
      final source = File(
        'lib/features/offline_maps/presentation/offline_destination_picker_sheet.dart',
      ).readAsStringSync();

      expect(source, contains('OfflineDestinationPickerSheet'));
      expect(source, contains('geoEntityRepositoryProvider'));
      expect(source, contains('repository.countries()'));
      expect(source, contains('repository.immutableSearch('));
      expect(source, contains('repository.projectSearchHits('));
      expect(source, contains('repository.destinations('));
      expect(source, isNot(contains('materializeGeoPlace(')));
      expect(source, isNot(contains('materializeRefPlace')));
      expect(source, isNot(contains('poiDaoProvider')));
      expect(source, isNot(contains('searchPois')));
      expect(source, isNot(contains('RefPoiSearchHit')));
      expect(source, isNot(contains('ensureGeoPlacePoi')));
    },
  );
}
