import '../../../core/geography/models/geo_place_anchor.dart';
import '../../../core/services/importance_calculator.dart';
import '../../../core/utils/id_generator.dart';
import '../data/admin1_label.dart';
import 'admin1_label_service.dart';
import 'country_surface_models.dart';

class CountryAdmin1SurfaceBuilder {
  static List<SurfaceNode> buildNodes({
    required String countryCode,
    required List<GeoPlace> anchors,
    required Map<String, Admin1Label> labelsByKey,
  }) {
    final nodesByAdmin1Code = <String, SurfaceNode>{};

    for (final anchor in anchors) {
      final admin1Code = anchor.adminCode.trim();
      if (admin1Code.isEmpty) continue;
      final label =
          labelsByKey[Admin1LabelService.keyFor(countryCode, admin1Code)];
      if (label == null || label.displayName.isEmpty) {
        continue;
      }

      final displayName = label.displayName;
      final candidate = SurfaceNode(
        id: IdGenerator.admin1Id(countryCode, admin1Code),
        kind: SurfaceNodeKind.admin1Region,
        label: displayName,
        lat: anchor.lat,
        lon: anchor.lng,
        bounds: null,
        countryCode: countryCode.trim().toUpperCase(),
        admin1Code: admin1Code,
        admin1Name: displayName,
        geonameId: null,
        population: anchor.population,
        poiCount: 0,
        adminLevel: 1,
        isCapital: false,
        score: ImportanceCalculator.calculate(
          population: anchor.population,
          isCapital: false,
          featureCode: 'ADM1',
          adminLevel: 1,
        ),
        isNavigable: true,
        filterLabel: displayName,
        visibility: SurfaceVisibility.surface,
      );

      final existing = nodesByAdmin1Code[admin1Code];
      if (existing == null || candidate.population > existing.population) {
        nodesByAdmin1Code[admin1Code] = candidate;
      }
    }

    final nodes = nodesByAdmin1Code.values.toList(growable: false)
      ..sort((left, right) => left.label.compareTo(right.label));
    return nodes;
  }
}
