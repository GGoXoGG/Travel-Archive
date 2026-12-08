import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/settings/application/app_release_info.dart';

void main() {
  test('About links to the canonical privacy page', () {
    expect(
      AppReleaseInfo.privacyPolicyUrl,
      'https://travelarchive.app/privacy/',
    );
  });

  test('About uses the supplied site and contact addresses', () {
    expect(AppReleaseInfo.websiteUrl, 'https://travelarchive.app/');
    expect(AppReleaseInfo.privacyEmail, 'privacy@travelarchive.app');
    expect(AppReleaseInfo.supportEmail, 'support@travelarchive.app');
  });
}
