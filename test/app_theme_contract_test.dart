import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_colors.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/services/app_theme_mode.dart';

void main() {
  test('light and dark themes expose distinct complete semantic palettes', () {
    final light = AppTheme.lightTheme;
    final dark = AppTheme.darkTheme;
    final lightTokens = light.extension<AppColorTokens>();
    final darkTokens = dark.extension<AppColorTokens>();

    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(lightTokens, isNotNull);
    expect(darkTokens, isNotNull);
    expect(dark.scaffoldBackgroundColor, darkTokens!.appBackground);
    expect(light.scaffoldBackgroundColor, lightTokens!.appBackground);
    expect(darkTokens.textPrimary, isNot(lightTokens.textPrimary));
    expect(darkTokens.surface, isNot(lightTokens.surface));
    expect(
      dark.filledButtonTheme.style?.minimumSize?.resolve({}),
      const Size(48, 48),
    );
    expect(dark.bottomSheetTheme.modalBackgroundColor, darkTokens.surface);
  });

  test(
    'persisted theme choices are reversible and unknown values fail safe',
    () {
      expect(AppThemeMode.fromStorage('system'), AppThemeMode.system);
      expect(AppThemeMode.fromStorage('light'), AppThemeMode.light);
      expect(AppThemeMode.fromStorage('dark'), AppThemeMode.dark);
      expect(AppThemeMode.fromStorage('anything-else'), AppThemeMode.system);
      expect(AppThemeMode.dark.themeMode, ThemeMode.dark);
    },
  );
}
