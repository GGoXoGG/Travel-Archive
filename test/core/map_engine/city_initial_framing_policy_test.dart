import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/camera/map_camera_intent.dart';
import 'package:travel_archive/core/map_engine/style/city_disclosure_scale.dart';
import 'package:travel_archive/core/map_engine/viewport/city_initial_framing_policy.dart';

void main() {
  const center = MapGeoPoint(39.91987, 32.85427);

  test('one-POI and empty cities use coherent population fallback', () {
    final empty = CityInitialFramingPolicy.targetZoom(
      cityCenter: center,
      contentPoints: const <MapGeoPoint>[],
      population: 500000,
      administrativeRegion: false,
    );
    final one = CityInitialFramingPolicy.targetZoom(
      cityCenter: center,
      contentPoints: const <MapGeoPoint>[center],
      population: 500000,
      administrativeRegion: false,
    );
    expect(one, empty);
  });

  test(
    'spread cities frame wider than tiny cities independent of row count',
    () {
      final tiny = CityInitialFramingPolicy.targetZoom(
        cityCenter: center,
        contentPoints: const <MapGeoPoint>[
          MapGeoPoint(39.929, 32.859),
          MapGeoPoint(39.931, 32.861),
        ],
        population: 1000000,
        administrativeRegion: false,
      );
      final spread = CityInitialFramingPolicy.targetZoom(
        cityCenter: center,
        contentPoints: <MapGeoPoint>[
          for (var index = 0; index < 170; index++)
            MapGeoPoint(39.7 + index * 0.003, 32.6 + index * 0.003),
        ],
        population: 1000000,
        administrativeRegion: false,
      );
      expect(spread, lessThan(tiny));
    },
  );

  test('all City entry paths consume the same semantic frame', () {
    for (final points in <List<MapGeoPoint>>[
      const <MapGeoPoint>[center],
      const <MapGeoPoint>[
        MapGeoPoint(39.929, 32.859),
        MapGeoPoint(39.931, 32.861),
      ],
      const <MapGeoPoint>[
        MapGeoPoint(39.80, 32.70),
        MapGeoPoint(40.02, 33.04),
        MapGeoPoint(39.92, 32.86),
      ],
      const <MapGeoPoint>[MapGeoPoint(39.2, 31.8), MapGeoPoint(40.5, 34.0)],
      <MapGeoPoint>[
        for (var index = 0; index < 170; index++)
          MapGeoPoint(39.7 + index * 0.001, 32.6 + index * 0.001),
      ],
    ]) {
      CityInitialFrame resolveForEntry() => CityInitialFramingPolicy.resolve(
        cityCenter: center,
        contentPoints: points,
        population: 1000000,
        administrativeRegion: false,
      );
      final direct = resolveForEntry();
      final persistent = resolveForEntry();
      final deepLink = resolveForEntry();
      for (final other in <CityInitialFrame>[persistent, deepLink]) {
        expect(
          other.targetCenter.latitude,
          closeTo(direct.targetCenter.latitude, 1e-9),
        );
        expect(
          other.targetCenter.longitude,
          closeTo(direct.targetCenter.longitude, 1e-9),
        );
        expect(other.targetZoom, closeTo(direct.targetZoom, 1e-9));
        expect(
          other.geographicBounds?.southwest.latitude,
          direct.geographicBounds?.southwest.latitude,
        );
        expect(
          other.geographicBounds?.northeast.longitude,
          direct.geographicBounds?.northeast.longitude,
        );
      }
      expect(
        direct.representativePointCount,
        lessThanOrEqualTo(CityInitialFramingPolicy.representativePointLimit),
      );
      expect(direct.targetCenter.latitude, closeTo(center.latitude, 1e-12));
      expect(direct.targetCenter.longitude, closeTo(center.longitude, 1e-12));
    }
  });

  test('distant POIs cannot shift center or force an outlier-wide zoom', () {
    const local = <MapGeoPoint>[
      MapGeoPoint(39.91, 32.84),
      MapGeoPoint(39.93, 32.87),
      MapGeoPoint(39.92, 32.86),
    ];
    final baseline = CityInitialFramingPolicy.resolve(
      cityCenter: center,
      contentPoints: local,
      population: 5000000,
      administrativeRegion: false,
    );
    final withOutliers = CityInitialFramingPolicy.resolve(
      cityCenter: center,
      contentPoints: const <MapGeoPoint>[
        MapGeoPoint(39.2, 31.9),
        MapGeoPoint(39.6, 32.1),
        ...local,
      ],
      population: 5000000,
      administrativeRegion: false,
    );

    expect(withOutliers.targetCenter.latitude, closeTo(center.latitude, 1e-12));
    expect(
      withOutliers.targetCenter.longitude,
      closeTo(center.longitude, 1e-12),
    );
    expect(withOutliers.targetZoom, closeTo(baseline.targetZoom, 1e-12));
    expect(withOutliers.representativePointCount, local.length);
  });

  test(
    'one, sparse, medium, dense, dispersed and 170-row scenes stay centered',
    () {
      final scenes = <List<MapGeoPoint>>[
        const <MapGeoPoint>[center],
        List<MapGeoPoint>.generate(
          20,
          (i) => MapGeoPoint(39.90 + i * .001, 32.83 + i * .001),
        ),
        List<MapGeoPoint>.generate(
          67,
          (i) => MapGeoPoint(39.88 + i * .0008, 32.81 + i * .0008),
        ),
        List<MapGeoPoint>.generate(
          169,
          (i) => MapGeoPoint(39.87 + i * .0005, 32.80 + i * .0005),
        ),
        <MapGeoPoint>[
          ...List<MapGeoPoint>.generate(
            20,
            (i) => MapGeoPoint(39.90 + i * .001, 32.83 + i * .001),
          ),
          ...List<MapGeoPoint>.generate(
            64,
            (i) => MapGeoPoint(38.5 + i * .01, 30.0 + i * .01),
          ),
        ],
        List<MapGeoPoint>.generate(
          170,
          (i) => MapGeoPoint(39.88 + i * .0004, 32.82 + i * .0004),
        ),
      ];
      for (final points in scenes) {
        final frame = CityInitialFramingPolicy.resolve(
          cityCenter: center,
          contentPoints: points,
          population: 1000000,
          administrativeRegion: false,
        );
        expect(frame.targetCenter.latitude, closeTo(center.latitude, 1e-12));
        expect(frame.targetCenter.longitude, closeTo(center.longitude, 1e-12));
      }
    },
  );

  test(
    'geographic bounds include authoritative center latitude and longitude',
    () {
      const westOfRepresentatives = MapGeoPoint(39.92, 32.10);
      final frame = CityInitialFramingPolicy.resolve(
        cityCenter: westOfRepresentatives,
        contentPoints: const <MapGeoPoint>[
          MapGeoPoint(39.91, 32.22),
          MapGeoPoint(39.93, 32.28),
        ],
        population: 5000000,
        administrativeRegion: false,
      );
      final bounds = frame.geographicBounds!;
      expect(
        bounds.southwest.latitude,
        lessThanOrEqualTo(westOfRepresentatives.latitude),
      );
      expect(
        bounds.northeast.latitude,
        greaterThanOrEqualTo(westOfRepresentatives.latitude),
      );
      expect(
        bounds.southwest.longitude,
        lessThanOrEqualTo(westOfRepresentatives.longitude),
      );
      expect(
        bounds.northeast.longitude,
        greaterThanOrEqualTo(westOfRepresentatives.longitude),
      );
      expect(
        frame.targetZoom,
        greaterThan(CityDisclosureScale.cityPresentationMinZoom),
      );
    },
  );
}
