/// Release metadata shown in Settings > About.
///
/// Public product links and contact details shown in Settings > About.
class AppReleaseInfo {
  static const String appName = 'Travel Archive';
  static const String version = String.fromEnvironment(
    'TRAVEL_ARCHIVE_VERSION_NAME',
    defaultValue: '1.0.0',
  );
  static const String buildNumber = String.fromEnvironment(
    'TRAVEL_ARCHIVE_BUILD_NUMBER',
    defaultValue: '1',
  );
  static const String websiteUrl = String.fromEnvironment(
    'TRAVEL_ARCHIVE_WEBSITE_URL',
    defaultValue: 'https://travelarchive.app/',
  );
  static const String privacyEmail = String.fromEnvironment(
    'TRAVEL_ARCHIVE_PRIVACY_EMAIL',
    defaultValue: 'privacy@travelarchive.app',
  );
  static const String supportEmail = String.fromEnvironment(
    'TRAVEL_ARCHIVE_SUPPORT_EMAIL',
    defaultValue: 'support@travelarchive.app',
  );

  const AppReleaseInfo._();

  static String get privacyPolicyUrl =>
      Uri.parse(websiteUrl).resolve('/privacy/').toString();

  static String get versionLabel => '$version ($buildNumber)';
}
