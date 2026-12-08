import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const locales = <String>[
    'en',
    'tr',
    'de',
    'es',
    'fr',
    'it',
    'ja',
    'ko',
    'pt',
    'ru',
    'zh',
  ];
  const requiredKeys = <String>[
    'aboutTitle',
    'aboutEyebrow',
    'aboutHeroTitle',
    'aboutHeroBody',
    'aboutPromiseBody',
    'aboutTrustSectionTitle',
    'aboutNoAccountTitle',
    'aboutNoAccountBody',
    'aboutNoTrackingTitle',
    'aboutNoTrackingBody',
    'aboutOfflineFirstTitle',
    'aboutOfflineFirstBody',
    'aboutDataStorageTitle',
    'aboutDataStorageBody',
    'aboutBackupTitle',
    'aboutBackupBody',
    'aboutRecoveryNoteTitle',
    'aboutRecoveryNoteBody',
    'aboutInformationSectionTitle',
    'aboutWebsite',
    'aboutPrivacyRequests',
    'aboutPrivacyPolicy',
    'aboutTerms',
    'aboutOpenSourceLicenses',
    'aboutSupport',
    'aboutLegalNotConfigured',
    'aboutLegalUnavailableBadge',
    'aboutSupportUnavailableTitle',
    'aboutSupportUnavailableMessage',
    'aboutVersionBuild',
  ];
  const narrativeKeys = <String>[
    'aboutEyebrow',
    'aboutHeroTitle',
    'aboutHeroBody',
    'aboutPromiseBody',
    'aboutNoAccountBody',
    'aboutNoTrackingBody',
    'aboutOfflineFirstBody',
    'aboutDataStorageBody',
    'aboutBackupBody',
    'aboutRecoveryNoteBody',
  ];

  test('About copy is complete and localized in every supported language', () {
    final resources = <String, Map<String, Object?>>{
      for (final locale in locales)
        locale:
            jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
                as Map<String, Object?>,
    };
    final english = resources['en']!;

    for (final locale in locales) {
      final resource = resources[locale]!;
      for (final key in requiredKeys) {
        expect(
          resource[key],
          isA<String>().having((value) => value.trim(), 'text', isNotEmpty),
          reason: '$locale is missing $key',
        );
      }
      expect(resource['aboutVersionBuild'], contains('{version}'));
      expect(resource['aboutVersionBuild'], contains('{build}'));
      if (locale != 'en') {
        for (final key in narrativeKeys) {
          expect(
            resource[key],
            isNot(english[key]),
            reason: '$locale still uses the English $key copy',
          );
        }
      }
    }
  });

  test('About copy is generated from ARB instead of the patch extension', () {
    final extensionSource = File(
      'lib/l10n/app_localizations.dart',
    ).readAsStringSync();

    expect(extensionSource, isNot(contains('String get aboutTitle')));
    expect(extensionSource, isNot(contains('String get aboutHeroTitle')));
  });
}
