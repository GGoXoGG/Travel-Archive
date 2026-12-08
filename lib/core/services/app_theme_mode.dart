import 'package:flutter/material.dart';

/// Persisted appearance preference. System mode follows live platform
/// brightness so the app reflects changes while it is running.
enum AppThemeMode {
  system('system', ThemeMode.system),
  light('light', ThemeMode.light),
  dark('dark', ThemeMode.dark);

  const AppThemeMode(this.storageValue, this.themeMode);

  final String storageValue;
  final ThemeMode themeMode;

  static AppThemeMode fromStorage(String? value) {
    return AppThemeMode.values.firstWhere(
      (mode) => mode.storageValue == value,
      orElse: () => AppThemeMode.system,
    );
  }
}
