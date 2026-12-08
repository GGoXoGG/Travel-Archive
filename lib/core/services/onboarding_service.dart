import 'package:shared_preferences/shared_preferences.dart';

/// Intro acknowledgement is separate from successful memory creation.
/// Preserve the legacy flag so established users never repeat onboarding.
class OnboardingService {
  final SharedPreferences _prefs;
  static const _key = 'has_seen_onboarding';

  OnboardingService(this._prefs);

  bool hasSeenOnboarding() => _prefs.getBool(_key) ?? false;
  int get introStep =>
      (_prefs.getInt('onboarding_product_step') ?? 0).clamp(0, 2);

  Future<void> saveIntroStep(int step) async {
    if (!await _prefs.setInt('onboarding_product_step', step.clamp(0, 2))) {
      throw StateError('Could not persist introduction progress');
    }
  }

  Future<void> markCompleted() async {
    if (!await _prefs.setBool(_key, true)) {
      throw StateError('Could not persist onboarding completion');
    }
  }
}
