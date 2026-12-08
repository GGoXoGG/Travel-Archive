import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/poi_quality_classifier.dart';

void main() {
  group('PoiQualityClassifier', () {
    test('hides bare neighborhood and district-like other names', () {
      final names = ['Meram', 'Selçuklu', 'Karatay, Konya', 'Sahibata'];

      for (final name in names) {
        final decision = PoiQualityClassifier.evaluate(
          name: name,
          type: 'other',
          placeName: 'Konya',
        );

        expect(decision.visibility, PoiSurfaceVisibility.hidden, reason: name);
      }
    });

    test('keeps useful other landmarks and corrects their type', () {
      final cases = <String, String>{
        'Selçuk Kulesi': 'monument',
        'İplikçi Camii': 'religious',
        'Kesik Minare': 'monument',
        'Kültürpark': 'park',
        'Konya Garı': 'monument',
        'Alâeddin Tepesi': 'viewpoint',
      };

      for (final entry in cases.entries) {
        final decision = PoiQualityClassifier.evaluate(
          name: entry.key,
          type: 'other',
          placeName: 'Konya',
        );

        expect(decision.isSurface, isTrue, reason: entry.key);
        expect(decision.type, entry.value, reason: entry.key);
      }
    });

    test('non-other typed POIs remain surface POIs', () {
      final decision = PoiQualityClassifier.evaluate(
        name: 'Antalya Museum',
        type: 'museum',
        placeName: 'Antalya',
      );

      expect(decision.isSurface, isTrue);
      expect(decision.type, 'museum');
    });
  });
}
