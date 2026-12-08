import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart';

import 'geo_db_worker.dart';
import 'geo_package_locator.dart';

class GeoPackageActivation {
  final GeoDbWorker worker;
  final String locale;
  final String catalogRevision;
  final String buildId;
  final int generation;

  const GeoPackageActivation({
    required this.worker,
    required this.locale,
    required this.catalogRevision,
    required this.buildId,
    required this.generation,
  });
}

class GeoPackageManager {
  static const _schemaVersion = 3;
  static const _packageContractVersion = 3;
  static const _validationStampsKey = 'geo_vnext.validation_stamps.v3';

  final GeoPackageLocator locator;
  final SharedPreferences preferences;
  GeoPackageActivation? _active;
  int _serial = 0;
  int _generation = 0;

  GeoPackageManager({required this.locator, required this.preferences});

  Future<GeoPackageActivation> activate(String locale) async {
    final serial = ++_serial;
    final location = await locator.locate(locale);
    final stamp = await _stampFor(location);
    final validatedStamps =
        preferences.getStringList(_validationStampsKey) ?? const <String>[];
    final known = validatedStamps.contains(stamp);
    final meta = await Isolate.run(() => _validate(location, full: !known));
    final worker = await GeoDbWorker.open(
      corePath: location.corePath,
      englishLocalePath: location.englishLocalePath,
      currentLocalePath: location.currentLocalePath,
    );
    if (serial != _serial) {
      await worker.close();
      throw StateError('Stale geographic activation');
    }

    final old = _active;
    final next = GeoPackageActivation(
      worker: worker,
      locale: location.locale,
      catalogRevision: meta.$1,
      buildId: meta.$2,
      generation: ++_generation,
    );
    _active = next;
    if (!known) {
      final updated = <String>[
        stamp,
        ...validatedStamps.where((e) => e != stamp),
      ];
      await preferences.setStringList(
        _validationStampsKey,
        updated.take(24).toList(growable: false),
      );
    }
    if (old != null) await old.worker.close();
    return next;
  }

  static Future<String> _stampFor(GeoPackageLocation location) async {
    final paths = <String>{
      location.corePath,
      location.englishLocalePath,
      location.currentLocalePath,
      location.seedManifestPath,
      location.currentLocaleManifestPath,
    }.toList(growable: false);
    final stats = await Future.wait(paths.map((path) => File(path).stat()));
    final parts = <String>[
      for (var i = 0; i < paths.length; i++)
        '${paths[i]}:${stats[i].size}:${stats[i].modified.millisecondsSinceEpoch}',
    ]..sort();
    return <String>[...parts, location.locale].join('|');
  }

  static Future<(String, String)> _validate(
    GeoPackageLocation location, {
    required bool full,
  }) async {
    Map<String, Object?>? seedManifest;
    Map<String, Object?>? localeManifest;
    if (full) {
      seedManifest = await _validateManifest(
        location.seedManifestPath,
        <String>[location.corePath, location.englishLocalePath],
      );
      localeManifest =
          location.currentLocaleManifestPath == location.seedManifestPath
          ? seedManifest
          : await _validateManifest(
              location.currentLocaleManifestPath,
              <String>[location.currentLocalePath],
            );
    }

    String meta(Database db, String table, String key) {
      final row = db.select('SELECT value FROM $table WHERE key=?', [key]);
      return row.isEmpty ? '' : row.first['value'] as String;
    }

    int count(Database db, String table) =>
        (db.select('SELECT COUNT(*) c FROM $table').first['c'] as num).toInt();

    void schema(Database db, String label) {
      final version =
          (db.select('PRAGMA user_version').first.values.first as num).toInt();
      if (version != _schemaVersion) {
        throw StateError('$label schema version mismatch: $version');
      }
    }

    final core = sqlite3.open(location.corePath, mode: OpenMode.readOnly);
    final en = sqlite3.open(
      location.englishLocalePath,
      mode: OpenMode.readOnly,
    );
    final current = sqlite3.open(
      location.currentLocalePath,
      mode: OpenMode.readOnly,
    );
    try {
      schema(core, 'geo_core');
      schema(en, 'geo_locale_en');
      schema(current, 'geo_locale_${location.locale}');

      final catalogRevision = meta(core, 'geo_meta', 'catalog_revision');
      final buildId = meta(core, 'geo_meta', 'build_id');
      final declaredCoreRevision = meta(core, 'geo_meta', 'core_revision');
      final coreRevision = declaredCoreRevision.trim().isEmpty
          ? catalogRevision
          : declaredCoreRevision;
      if (catalogRevision.isEmpty || buildId.isEmpty || coreRevision.isEmpty) {
        throw StateError('Missing geographic package metadata');
      }

      void validateLocale(Database db, String expectedLocale) {
        final revision = meta(db, 'locale_meta', 'catalog_revision');
        final localeBuild = meta(db, 'locale_meta', 'build_id');
        final localeCore = meta(db, 'locale_meta', 'core_revision');
        final declaredLocale = meta(db, 'locale_meta', 'locale').toLowerCase();
        if (revision != catalogRevision || localeBuild != buildId) {
          throw StateError('Locale/core catalog mismatch');
        }
        if (localeCore != coreRevision) {
          throw StateError('Locale/core revision mismatch');
        }
        if (declaredLocale.isNotEmpty && declaredLocale != expectedLocale) {
          throw StateError(
            'Locale pack identity mismatch: expected $expectedLocale, '
            'got $declaredLocale',
          );
        }
      }

      validateLocale(en, 'en');
      validateLocale(current, location.locale);

      if (full) {
        _validateManifestMetadata(
          seedManifest!,
          catalogRevision: catalogRevision,
          buildId: buildId,
        );
        _validateManifestMetadata(
          localeManifest!,
          catalogRevision: catalogRevision,
          buildId: buildId,
          coreRevision: coreRevision,
          locale: location.locale == 'en' ? null : location.locale,
        );

        final countryCount = count(core, 'countries');
        final destinationCount = count(core, 'destinations');
        final adminCount = count(core, 'admin_regions');
        final poiCount = count(core, 'pois');

        void validateDisplayCoverage(Database db, String label) {
          if (count(db, 'country_names') != countryCount ||
              count(db, 'destination_names') != destinationCount ||
              count(db, 'admin_region_names') != adminCount) {
            throw StateError('$label display-name coverage incomplete');
          }
        }

        // Coverage and physical integrity are revision-activation gates, not
        // clean-launch work. A stored stamp lets later launches stay O(1).
        validateDisplayCoverage(en, 'English locale');
        validateDisplayCoverage(current, 'Current locale');
        if (count(en, 'poi_names') != poiCount) {
          throw StateError('English POI baseline incomplete');
        }
        final tooManyCommons = core.select('''
          SELECT poi_id FROM poi_commons_hints
          GROUP BY poi_id HAVING COUNT(*) > 5 LIMIT 1
        ''');
        if (tooManyCommons.isNotEmpty) {
          throw StateError('A POI has more than five Commons hints');
        }
        final redirectCycle = core.select('''
          WITH RECURSIVE walk(entity_type,start_id,current_id,depth) AS (
            SELECT entity_type,old_stable_id,new_stable_id,1
            FROM entity_redirects
            UNION ALL
            SELECT w.entity_type,w.start_id,r.new_stable_id,w.depth+1
            FROM walk w
            JOIN entity_redirects r
              ON r.entity_type=w.entity_type
             AND r.old_stable_id=w.current_id
            WHERE w.depth < 256
          )
          SELECT 1 FROM walk WHERE current_id=start_id LIMIT 1
        ''');
        if (redirectCycle.isNotEmpty) {
          throw StateError('Geographic redirect graph contains a cycle');
        }

        final databases = <Database>{core, en, current};
        for (final db in databases) {
          final result = db.select('PRAGMA quick_check(1)').first.values.first;
          if (result.toString() != 'ok') {
            throw StateError('Geographic package integrity failure: $result');
          }
        }
      }
      return (catalogRevision, buildId);
    } finally {
      core.close();
      en.close();
      current.close();
    }
  }

  static Future<Map<String, Object?>> _validateManifest(
    String manifestPath,
    List<String> expectedPaths,
  ) async {
    final manifestFile = File(manifestPath);
    if (!manifestFile.existsSync()) {
      throw StateError('Missing geographic package manifest: $manifestPath');
    }
    final raw = jsonDecode(await manifestFile.readAsString());
    if (raw is! Map) throw StateError('Invalid geographic package manifest');
    final manifest = raw.cast<String, Object?>();
    if (manifest['package_contract_version'] != _packageContractVersion) {
      throw StateError('Geographic package contract version mismatch');
    }
    final files = manifest['files'];
    if (files is! Map) throw StateError('Manifest files section is missing');
    final fileMap = files.cast<String, Object?>();
    for (final path in expectedPaths.toSet()) {
      final name = p.basename(path);
      final entry = fileMap[name];
      if (entry is! Map) {
        throw StateError('Manifest does not contain expected file: $name');
      }
      final proof = entry.cast<String, Object?>();
      final expectedBytes = proof['bytes'];
      final expectedSha = proof['sha256'];
      if (expectedBytes is! num || expectedSha is! String) {
        throw StateError('Invalid manifest proof for $name');
      }
      final file = File(path);
      if (!file.existsSync()) throw StateError('Missing package file: $name');
      if (file.lengthSync() != expectedBytes.toInt()) {
        throw StateError('Package file length mismatch: $name');
      }
      final digest = await sha256.bind(file.openRead()).first;
      if (digest.toString().toLowerCase() != expectedSha.toLowerCase()) {
        throw StateError('Package file hash mismatch: $name');
      }
    }
    return manifest;
  }

  static void _validateManifestMetadata(
    Map<String, Object?> manifest, {
    required String catalogRevision,
    required String buildId,
    String? coreRevision,
    String? locale,
  }) {
    if (manifest['catalog_revision'] != catalogRevision ||
        manifest['build_id'] != buildId) {
      throw StateError('Manifest/database catalog metadata mismatch');
    }
    if (coreRevision != null && manifest['core_revision'] != coreRevision) {
      throw StateError('Manifest/database core revision mismatch');
    }
    if (locale != null && manifest['locale'] != locale) {
      throw StateError('Manifest/database locale identity mismatch');
    }
  }

  Future<void> close() async {
    final active = _active;
    _active = null;
    if (active != null) await active.worker.close();
  }
}
