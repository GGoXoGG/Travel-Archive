import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Makes the notices for separately bundled assets available in Settings.
void registerBundledAssetLicenses() {
  const notices = {
    'flag-icons.txt': 'flag-icons',
    'globe-gl.txt': 'Globe.GL',
    'globe-gl-dependencies.txt': 'Globe.GL dependencies',
    'globe-textures.txt': 'Globe textures',
    'inter.txt': 'Inter',
    'material-icons.txt': 'Google Material Icons',
    'noto-sans-cjk.txt': 'Noto Sans CJK',
    'online-providers.txt': 'Geography and weather providers',
    'noto-serif-display.txt': 'Noto Serif Display',
    'onboarding-photos.txt': 'Onboarding sample photos',
    'openfreemap-dark.md': 'OpenFreeMap Dark',
    'openfreemap-liberty.md': 'OpenFreeMap Liberty',
    'roboto-apache-2.0.txt': 'Roboto',
  };
  LicenseRegistry.addLicense(() async* {
    for (final notice in notices.entries) {
      final text = await rootBundle.loadString('assets/licenses/${notice.key}');
      yield LicenseEntryWithLineBreaks([notice.value], text);
    }
  });
}
