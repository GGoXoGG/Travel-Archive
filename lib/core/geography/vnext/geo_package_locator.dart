import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class GeoPackageLocation {
  final String corePath;
  final String englishLocalePath;
  final String currentLocalePath;
  final String seedManifestPath;
  final String currentLocaleManifestPath;
  final String locale;

  const GeoPackageLocation({
    required this.corePath,
    required this.englishLocalePath,
    required this.currentLocalePath,
    required this.seedManifestPath,
    required this.currentLocaleManifestPath,
    required this.locale,
  });
}

abstract class GeoPackageLocator {
  Future<GeoPackageLocation> locate(String locale);
}

class PlatformGeoPackageLocator implements GeoPackageLocator {
  static const supportedLocales = {
    'en',
    'tr',
    'de',
    'fr',
    'es',
    'it',
    'ru',
    'ja',
    'zh',
    'ko',
    'pt',
  };
  static const _channel = MethodChannel('com.travelarchive.app/geo_packages');

  const PlatformGeoPackageLocator();

  @override
  Future<GeoPackageLocation> locate(String locale) async {
    final requested = locale.trim().toLowerCase();
    final normalized = supportedLocales.contains(requested) ? requested : 'en';
    if (Platform.isAndroid || Platform.isIOS) {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getGeoPackageLocation',
        {'locale': normalized},
      );
      if (raw == null) throw StateError('Geographic package unavailable');
      final core = raw['corePath'] as String?;
      final english = raw['englishLocalePath'] as String?;
      final current = raw['currentLocalePath'] as String?;
      final seedManifest = raw['seedManifestPath'] as String?;
      final currentManifest = raw['currentLocaleManifestPath'] as String?;
      if (core == null ||
          english == null ||
          current == null ||
          seedManifest == null ||
          currentManifest == null) {
        throw StateError('Incomplete geographic package location');
      }
      final resolved = (raw['resolvedLocale'] as String?)?.trim().toLowerCase();
      return GeoPackageLocation(
        corePath: core,
        englishLocalePath: english,
        currentLocalePath: current,
        seedManifestPath: seedManifest,
        currentLocaleManifestPath: currentManifest,
        locale: supportedLocales.contains(resolved) ? resolved! : normalized,
      );
    }

    final support = await getApplicationSupportDirectory();
    final root = Directory(
      p.join(support.path, 'geo_vnext', 'packages', 'current'),
    );
    final core = p.join(root.path, 'geo_core.db');
    final english = p.join(root.path, 'geo_locale_en.db');
    final seedManifest = p.join(root.path, 'geo_seed_manifest.json');
    final requestedLocale = p.join(root.path, 'geo_locale_$normalized.db');
    final requestedManifest = p.join(
      root.path,
      'geo_locale_${normalized}_manifest.json',
    );
    if (!File(core).existsSync() ||
        !File(english).existsSync() ||
        !File(seedManifest).existsSync()) {
      throw StateError('VNext geographic package not installed');
    }
    final hasLocale =
        normalized != 'en' &&
        File(requestedLocale).existsSync() &&
        File(requestedManifest).existsSync();
    return GeoPackageLocation(
      corePath: core,
      englishLocalePath: english,
      currentLocalePath: hasLocale ? requestedLocale : english,
      seedManifestPath: seedManifest,
      currentLocaleManifestPath: hasLocale ? requestedManifest : seedManifest,
      locale: hasLocale ? normalized : 'en',
    );
  }
}
