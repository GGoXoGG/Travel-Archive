import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/app_settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test(
    'Nearby defaults to adaptive 3D and persists an explicit 2D choice',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final service = AppSettingsService(preferences);

      expect(
        service.loadNearbyMapDimensionPreference(),
        NearbyMapDimensionPreference.adaptive3d,
      );

      await service.saveNearbyMapDimensionPreference(
        NearbyMapDimensionPreference.twoDimensional,
      );

      expect(
        AppSettingsService(preferences).loadNearbyMapDimensionPreference(),
        NearbyMapDimensionPreference.twoDimensional,
      );
    },
  );
}
