import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/core/services/app_settings_service.dart';
import 'package:travel_archive/core/services/app_theme_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences preferences;
  late _FailingSettings settings;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    settings = _FailingSettings(preferences);
    container = ProviderContainer(
      overrides: [appSettingsServiceProvider.overrideWithValue(settings)],
    );
  });

  tearDown(() => container.dispose());

  test(
    'locale persistence failure rolls in-memory provider back and retries',
    () async {
      expect(
        container.read(appLocalePreferenceProvider),
        AppLocalePreference.system,
      );
      await expectLater(
        container
            .read(appLocalePreferenceProvider.notifier)
            .update(AppLocalePreference.turkish),
        throwsA(isA<StateError>()),
      );
      expect(
        container.read(appLocalePreferenceProvider),
        AppLocalePreference.system,
      );

      settings.failWrites = false;
      await container
          .read(appLocalePreferenceProvider.notifier)
          .update(AppLocalePreference.turkish);
      expect(
        container.read(appLocalePreferenceProvider),
        AppLocalePreference.turkish,
      );
      expect(
        AppSettingsService(preferences).loadLocalePreference(),
        AppLocalePreference.turkish,
      );
    },
  );

  test(
    'theme and Nearby persistence failures do not leave false state',
    () async {
      await expectLater(
        container.read(appThemeModeProvider.notifier).update(AppThemeMode.dark),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        container
            .read(nearbyMapDimensionProvider.notifier)
            .update(NearbyMapDimensionPreference.twoDimensional),
        throwsA(isA<StateError>()),
      );
      expect(container.read(appThemeModeProvider), AppThemeMode.system);
      expect(
        container.read(nearbyMapDimensionProvider),
        NearbyMapDimensionPreference.adaptive3d,
      );

      settings.failWrites = false;
      await container
          .read(appThemeModeProvider.notifier)
          .update(AppThemeMode.dark);
      await container
          .read(nearbyMapDimensionProvider.notifier)
          .update(NearbyMapDimensionPreference.twoDimensional);
      expect(
        AppSettingsService(preferences).loadThemeMode(),
        AppThemeMode.dark,
      );
      expect(
        AppSettingsService(preferences).loadNearbyMapDimensionPreference(),
        NearbyMapDimensionPreference.twoDimensional,
      );
    },
  );

  test(
    'opened-book persistence failure rolls back without duplicate entry',
    () async {
      await expectLater(
        container
            .read(openedTravelBookProjectIdsProvider.notifier)
            .markOpened('book-1'),
        throwsA(isA<StateError>()),
      );
      expect(container.read(openedTravelBookProjectIdsProvider), isEmpty);

      settings.failWrites = false;
      await container
          .read(openedTravelBookProjectIdsProvider.notifier)
          .markOpened('book-1');
      expect(container.read(openedTravelBookProjectIdsProvider), {'book-1'});
      expect(AppSettingsService(preferences).loadOpenedTravelBookProjectIds(), {
        'book-1',
      });
    },
  );
}

class _FailingSettings extends AppSettingsService {
  _FailingSettings(super.preferences);

  bool failWrites = true;

  Future<void> _write(Future<void> Function() save) {
    if (failWrites) {
      return Future<void>.error(StateError('injected save failure'));
    }
    return save();
  }

  @override
  Future<void> saveLocalePreference(AppLocalePreference preference) =>
      _write(() => super.saveLocalePreference(preference));

  @override
  Future<void> saveThemeMode(AppThemeMode mode) =>
      _write(() => super.saveThemeMode(mode));

  @override
  Future<void> saveNearbyMapDimensionPreference(
    NearbyMapDimensionPreference preference,
  ) => _write(() => super.saveNearbyMapDimensionPreference(preference));

  @override
  Future<void> saveOpenedTravelBookProjectIds(Set<String> ids) =>
      _write(() => super.saveOpenedTravelBookProjectIds(ids));
}
