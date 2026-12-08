import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/geography/vnext/geo_db_worker.dart';
import 'package:travel_archive/core/geography/vnext/geo_entity_repository.dart';
import 'package:travel_archive/core/geography/vnext/geo_package_locator.dart';
import 'package:travel_archive/core/geography/vnext/geo_package_manager.dart';
import 'package:travel_archive/core/geography/vnext/user_geo_store.dart';

/// Tiny immutable package used by Flutter tests. It exercises the same
/// read-only worker/locale-pack path as production without recreating legacy
/// mutable reference tables inside AppDatabase.
class VNextTestGeoPackageLocator implements GeoPackageLocator {
  const VNextTestGeoPackageLocator();

  @override
  Future<GeoPackageLocation> locate(String locale) async {
    final root = p.join(
      Directory.current.path,
      'test',
      'fixtures',
      'geodb_vnext',
    );
    final requested = locale.trim().toLowerCase();
    final resolved = requested == 'tr' ? 'tr' : 'en';
    final core = p.join(root, 'geo_core.db');
    final english = p.join(root, 'geo_locale_en.db');
    final current = p.join(root, 'geo_locale_$resolved.db');
    final seedManifest = p.join(root, 'geo_seed_manifest.json');
    final currentManifest = resolved == 'en'
        ? seedManifest
        : p.join(root, 'geo_locale_${resolved}_manifest.json');
    for (final path in <String>[
      core,
      english,
      current,
      seedManifest,
      currentManifest,
    ]) {
      if (!File(path).existsSync()) {
        throw StateError('Missing VNext test package file: $path');
      }
    }
    return GeoPackageLocation(
      corePath: core,
      englishLocalePath: english,
      currentLocalePath: current,
      seedManifestPath: seedManifest,
      currentLocaleManifestPath: currentManifest,
      locale: resolved,
    );
  }
}

Future<GeoPackageActivation> openVNextTestGeoActivation({
  String locale = 'en',
}) async {
  final location = await const VNextTestGeoPackageLocator().locate(locale);
  final worker = await GeoDbWorker.open(
    corePath: location.corePath,
    englishLocalePath: location.englishLocalePath,
    currentLocalePath: location.currentLocalePath,
  );
  return GeoPackageActivation(
    worker: worker,
    locale: location.locale,
    catalogRevision: 'fixture-r1',
    buildId: 'fixture-b1',
    generation: 1,
  );
}

class VNextTestGeoHarness {
  final GeoPackageActivation activation;
  final GeoEntityRepository repository;

  const VNextTestGeoHarness({
    required this.activation,
    required this.repository,
  });

  Future<void> close() => activation.worker.close();
}

Future<VNextTestGeoHarness> openVNextTestGeoHarness(
  AppDatabase db, {
  String locale = 'en',
}) async {
  final activation = await openVNextTestGeoActivation(locale: locale);
  return VNextTestGeoHarness(
    activation: activation,
    repository: GeoEntityRepository(
      activation: activation,
      userStore: UserGeoStore(db),
    ),
  );
}
