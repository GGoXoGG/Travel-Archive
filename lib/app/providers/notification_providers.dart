import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/on_this_day_notification_service.dart';
import '../../core/services/app_settings_service.dart';
import 'dashboard_providers.dart';
import 'settings_providers.dart';

/// Feature-owned local preference. The shared settings backend remains in the
/// app composition root, while reminder policy stays outside unrelated UI
/// providers.
class OnThisDayReminderSettingsNotifier
    extends Notifier<OnThisDayReminderSettings> {
  @override
  OnThisDayReminderSettings build() {
    return ref.read(appSettingsServiceProvider).loadOnThisDayReminderSettings();
  }

  Future<void> update(OnThisDayReminderSettings settings) async {
    final previous = state;
    state = settings;
    try {
      await ref
          .read(appSettingsServiceProvider)
          .saveOnThisDayReminderSettings(settings);
    } catch (_) {
      if (state == settings) state = previous;
      rethrow;
    }
  }
}

final onThisDayReminderSettingsProvider =
    NotifierProvider<
      OnThisDayReminderSettingsNotifier,
      OnThisDayReminderSettings
    >(OnThisDayReminderSettingsNotifier.new);

class OnThisDayReminderEffectiveStateNotifier
    extends Notifier<OnThisDayReminderEffectiveState> {
  @override
  OnThisDayReminderEffectiveState build() => ref
      .read(appSettingsServiceProvider)
      .loadOnThisDayReminderEffectiveState();

  Future<void> update(OnThisDayReminderEffectiveState next) async {
    final previous = state;
    state = next;
    try {
      await ref
          .read(appSettingsServiceProvider)
          .saveOnThisDayReminderEffectiveState(next);
    } catch (_) {
      if (state == next) state = previous;
      rethrow;
    }
  }

  /// Native reconciliation has already persisted its revision-guarded result.
  /// This only reflects that durable value in the current provider scope and
  /// must not perform a second, unguarded preference write.
  void synchronize(OnThisDayReminderEffectiveState next) {
    state = next;
  }
}

final onThisDayReminderEffectiveStateProvider =
    NotifierProvider<
      OnThisDayReminderEffectiveStateNotifier,
      OnThisDayReminderEffectiveState
    >(OnThisDayReminderEffectiveStateNotifier.new);

final localNotificationServiceProvider = Provider<LocalNotificationService>(
  (ref) => LocalNotificationService(FlutterLocalNotificationsPlugin()),
);

final onThisDayNotificationReconcilerProvider =
    Provider<OnThisDayNotificationReconciler>((ref) {
      final onThisDay = ref.watch(onThisDayServiceProvider);
      return OnThisDayNotificationReconciler(
        notifications: ref.watch(localNotificationServiceProvider),
        planner: OnThisDayNotificationPlanner(),
        eligibility: onThisDay,
        contentLoader: (referenceDate) async {
          final memories = await onThisDay.getOnThisDayMemories(
            referenceDate: referenceDate,
            limit: 1,
          );
          return memories.isEmpty
              ? null
              : OnThisDayNotificationContent.fromMemory(memories.first);
        },
      );
    });

final onThisDayNotificationCoordinatorProvider =
    Provider<OnThisDayNotificationCoordinator>((ref) {
      final coordinator = OnThisDayNotificationCoordinator(
        settings: ref.watch(appSettingsServiceProvider),
        reconciler: ref.watch(onThisDayNotificationReconcilerProvider),
        notifications: ref.watch(localNotificationServiceProvider),
      );
      ref.onDispose(coordinator.dispose);
      return coordinator;
    });
