import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/settings/presentation/app_licenses_screen.dart';

void main() {
  test(
    'Dev-only labels are removed without losing shared or native notices',
    () {
      final shared = LicenseEntryWithLineBreaks([
        'build_runner',
        'http',
      ], 'Shared copyright and full license');
      final native = LicenseEntryWithLineBreaks(['OpenSSL'], 'Native license');
      final unknown = LicenseEntryWithLineBreaks([
        'future_native_library',
      ], 'Unknown must remain');
      final result = groupRuntimeLicenses([
        shared,
        native,
        unknown,
        LicenseEntryWithLineBreaks(['drift_dev'], 'Development license'),
        LicenseEntryWithLineBreaks([], 'Unlabelled notice'),
      ]);
      expect(result.containsKey('build_runner'), isFalse);
      expect(result.containsKey('drift_dev'), isFalse);
      expect(result['http']!.single, same(shared));
      expect(result['OpenSSL']!.single, same(native));
      expect(result['future_native_library']!.single, same(unknown));
      expect(
        result['Travel Archive']!.single.paragraphs.single.text,
        'Unlabelled notice',
      );
    },
  );
}
