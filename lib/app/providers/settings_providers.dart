import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/app_settings_service.dart';
import '../../core/services/app_theme_mode.dart';
import '../../core/services/atlas_quality_service.dart';
import '../../core/services/onboarding_service.dart';
import '../../core/services/search_history_service.dart';
import '../../core/services/session_service.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Must be overridden in main.dart');
});

final appSettingsServiceProvider = Provider<AppSettingsService>((ref) {
  return AppSettingsService(ref.watch(sharedPreferencesProvider));
});

final atlasQualityServiceProvider = Provider<AtlasQualityService>((ref) {
  return AtlasQualityService(ref.watch(sharedPreferencesProvider));
});

/// Device-local reading history for the Home Travel Books module. A project is
/// content; whether this device has opened it is merely presentation state.
class OpenedTravelBookProjectsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    return ref
        .read(appSettingsServiceProvider)
        .loadOpenedTravelBookProjectIds();
  }

  Future<void> markOpened(String projectId) async {
    final normalized = projectId.trim();
    if (normalized.isEmpty || state.contains(normalized)) return;
    final previous = state;
    final next = {...state, normalized};
    state = next;
    try {
      await ref
          .read(appSettingsServiceProvider)
          .saveOpenedTravelBookProjectIds(next);
    } catch (_) {
      if (state == next) state = previous;
      rethrow;
    }
  }
}

final openedTravelBookProjectIdsProvider =
    NotifierProvider<OpenedTravelBookProjectsNotifier, Set<String>>(
      OpenedTravelBookProjectsNotifier.new,
    );

class AppLocalePreferenceNotifier extends Notifier<AppLocalePreference> {
  @override
  AppLocalePreference build() {
    return ref.read(appSettingsServiceProvider).loadLocalePreference();
  }

  Future<void> update(AppLocalePreference preference) async {
    final previous = state;
    state = preference;
    try {
      await ref
          .read(appSettingsServiceProvider)
          .saveLocalePreference(preference);
    } catch (_) {
      if (state == preference) state = previous;
      rethrow;
    }
  }
}

final appLocalePreferenceProvider =
    NotifierProvider<AppLocalePreferenceNotifier, AppLocalePreference>(
      AppLocalePreferenceNotifier.new,
    );

final appLocaleProvider = Provider<Locale?>((ref) {
  return ref.watch(appLocalePreferenceProvider).locale;
});

class AppThemeModeNotifier extends Notifier<AppThemeMode> {
  @override
  AppThemeMode build() {
    return ref.read(appSettingsServiceProvider).loadThemeMode();
  }

  Future<void> update(AppThemeMode mode) async {
    if (state == mode) return;
    final previous = state;
    state = mode;
    try {
      await ref.read(appSettingsServiceProvider).saveThemeMode(mode);
    } catch (_) {
      if (state == mode) state = previous;
      rethrow;
    }
  }
}

final appThemeModeProvider =
    NotifierProvider<AppThemeModeNotifier, AppThemeMode>(
      AppThemeModeNotifier.new,
    );

final resolvedAppLocaleProvider = Provider<Locale>((ref) {
  return ref.watch(appLocaleProvider) ??
      WidgetsBinding.instance.platformDispatcher.locale;
});

class NearbyMapDimensionNotifier
    extends Notifier<NearbyMapDimensionPreference> {
  @override
  NearbyMapDimensionPreference build() {
    return ref
        .read(appSettingsServiceProvider)
        .loadNearbyMapDimensionPreference();
  }

  Future<void> update(NearbyMapDimensionPreference preference) async {
    final previous = state;
    state = preference;
    try {
      await ref
          .read(appSettingsServiceProvider)
          .saveNearbyMapDimensionPreference(preference);
    } catch (_) {
      if (state == preference) state = previous;
      rethrow;
    }
  }
}

final nearbyMapDimensionProvider =
    NotifierProvider<NearbyMapDimensionNotifier, NearbyMapDimensionPreference>(
      NearbyMapDimensionNotifier.new,
    );

final onboardingServiceProvider = Provider<OnboardingService>((ref) {
  return OnboardingService(ref.watch(sharedPreferencesProvider));
});

/// The app supplies persistent, on-device history at startup. Isolated widget
/// tests use the in-memory history unless they override this provider.
final searchHistoryServiceProvider = Provider<SearchHistoryService>((ref) {
  return SearchHistoryService.inMemory();
});

final sessionServiceProvider = Provider<SessionService>((ref) {
  return SessionService(ref.watch(sharedPreferencesProvider));
});

/// Loads session once at startup. Returns null if no session or expired.
final sessionProvider = FutureProvider<AppSession?>((ref) async {
  return ref.read(sessionServiceProvider).restoreSession();
});

class CurrentTabNotifier extends Notifier<String> {
  @override
  String build() => 'home';

  void update(String tab) => state = tab;
}

final currentTabProvider = NotifierProvider<CurrentTabNotifier, String>(
  CurrentTabNotifier.new,
);

/// Compatibility bridge for dashboard-only state that is not persisted in
/// Drift (for example draft/session metadata). Database-backed dashboard data
/// must react to watched queries instead of depending on this signal.
class HomeDashboardRefreshSignalNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void notify() => state++;
}

final homeDashboardRefreshSignalProvider =
    NotifierProvider<HomeDashboardRefreshSignalNotifier, int>(
      HomeDashboardRefreshSignalNotifier.new,
    );
