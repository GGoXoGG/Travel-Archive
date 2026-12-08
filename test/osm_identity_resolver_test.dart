import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/osm_identity_resolver.dart';

void main() {
  group('OsmIdentityResolver explicit identity', () {
    test('accepts explicit node, way, and relation identities', () {
      expect(
        OsmIdentityResolver.identityFromExplicitFields(
          osmType: 'node',
          osmId: 123,
        ),
        const OsmIdentity(
          osmType: OsmElementType.node,
          osmId: 123,
          source: OsmIdentitySource.explicit,
        ),
      );
      expect(
        OsmIdentityResolver.identityFromExplicitFields(
          osmType: 'W',
          osmId: 456,
        ),
        const OsmIdentity(
          osmType: OsmElementType.way,
          osmId: 456,
          source: OsmIdentitySource.explicit,
        ),
      );
      expect(
        OsmIdentityResolver.identityFromExplicitFields(
          osmType: 'relation',
          osmId: 789,
        ),
        const OsmIdentity(
          osmType: OsmElementType.relation,
          osmId: 789,
          source: OsmIdentitySource.explicit,
        ),
      );
    });

    test('rejects missing, invalid, and non-positive explicit identities', () {
      for (final value in <({String? type, int? id})>[
        (type: null, id: 1),
        (type: '', id: 1),
        (type: 'building', id: 1),
        (type: 'node', id: null),
        (type: 'way', id: 0),
        (type: 'relation', id: -1),
      ]) {
        expect(
          OsmIdentityResolver.identityFromExplicitFields(
            osmType: value.type,
            osmId: value.id,
          ),
          isNull,
          reason: '${value.type}/${value.id} must not become an identity',
        );
      }
    });

    test('building highlight eligibility rejects nodes only', () {
      expect(
        OsmIdentityResolver.isBuildingHighlightEligible(
          const OsmIdentity(
            osmType: OsmElementType.node,
            osmId: 1,
            source: OsmIdentitySource.explicit,
          ),
        ),
        isFalse,
      );
      for (final type in <OsmElementType>[
        OsmElementType.way,
        OsmElementType.relation,
      ]) {
        expect(
          OsmIdentityResolver.isBuildingHighlightEligible(
            OsmIdentity(
              osmType: type,
              osmId: 1,
              source: OsmIdentitySource.explicit,
            ),
          ),
          isTrue,
        );
      }
    });

    test('only tile-derived identities may become persistent tap keys', () {
      const tileIdentity = OsmIdentity(
        osmType: OsmElementType.relation,
        osmId: 77,
        source: OsmIdentitySource.tileFeatureDecoded,
      );
      const explicitIdentity = OsmIdentity(
        osmType: OsmElementType.relation,
        osmId: 77,
        source: OsmIdentitySource.explicit,
      );

      expect(
        OsmIdentityResolver.persistentKeyForTileIdentity(tileIdentity),
        'R77',
      );
      expect(
        OsmIdentityResolver.persistentKeyForTileIdentity(explicitIdentity),
        isNull,
      );
    });
  });

  group('OpenFreeMapFeatureIdCodec', () {
    test('encodes and decodes observed N/W/R behavior', () {
      expect(
        OpenFreeMapFeatureIdCodec.encode(
          const OsmIdentity(
            osmType: OsmElementType.node,
            osmId: 34668145,
            source: OsmIdentitySource.tileFeatureDecoded,
          ),
        ),
        346681451,
      );
      expect(
        OpenFreeMapFeatureIdCodec.decodeFeatureId(1551975822),
        const OsmIdentity(
          osmType: OsmElementType.way,
          osmId: 155197582,
          source: OsmIdentitySource.tileFeatureDecoded,
        ),
      );
      expect(
        OpenFreeMapFeatureIdCodec.decodeFeatureId('62764623'),
        const OsmIdentity(
          osmType: OsmElementType.relation,
          osmId: 6276462,
          source: OsmIdentitySource.tileFeatureDecoded,
        ),
      );
    });

    test('rejects unsafe feature ids', () {
      for (final value in <Object?>[
        null,
        '',
        '0011',
        'abc',
        0,
        1,
        10,
        -112,
        123.0,
        123.4,
        154,
      ]) {
        expect(
          OpenFreeMapFeatureIdCodec.decodeFeatureId(value),
          isNull,
          reason: '$value must not decode',
        );
      }
    });
  });

  group('OpenFreeMapFeatureIdentityGuard', () {
    test('disables only the unsafe layer with PASS WITH NOTES', () {
      final guard = OpenFreeMapFeatureIdentityGuard();
      final buildingResult = guard.decodeForLayer(
        layerId: 'building',
        featureId: 'bad',
      );

      expect(buildingResult.passWithNotes, isTrue);
      expect(buildingResult.matchingEnabled, isFalse);
      expect(guard.canMatchLayer('building'), isFalse);
      expect(guard.canMatchLayer('park'), isTrue);

      final parkResult = guard.decodeForLayer(layerId: 'park', featureId: 112);
      expect(parkResult.identity, isNotNull);
      expect(parkResult.passWithNotes, isFalse);
      expect(guard.canMatchLayer('park'), isTrue);
    });
  });

  test('manual coordinate changes clear pending map identity', () {
    final context = TapToAddOsmIdentityContext.fromTappedFeature(
      const OsmIdentity(
        osmType: OsmElementType.relation,
        osmId: 77,
        source: OsmIdentitySource.tileFeatureDecoded,
      ),
    );

    expect(context.identity?.persistentOsmKey, 'R77');
    expect(context.clearForManualCoordinateChange().identity, isNull);
  });
}
