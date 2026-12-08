import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/app_settings_service.dart';
import 'package:travel_archive/core/services/app_theme_mode.dart';
import 'package:travel_archive/core/services/on_this_day_notification_service.dart';
import 'package:travel_archive/core/services/on_this_day_service.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tz_data.initializeTimeZones);

  test('NOTIF-001 kanal metinleri etkin uygulama diliyle çözülür', () {
    final strings = lookupMemoryMapLocalizations(const Locale('tr'));

    expect(strings.notificationChannelName, 'Travel Archive anı bildirimleri');
    expect(
      strings.notificationChannelDescription,
      'Bu cihazdaki özel anı bildirimleri',
    );
  });

  test('OTD-002 model kullanıcı arayüzü için İngilizce fallback üretmez', () {
    final memory = OnThisDayMemory(
      id: 'untitled',
      entryDateTime: DateTime(2025, 7, 29),
      yearsAgo: 1,
      photoCount: 0,
    );

    expect(memory.displayTitle, isEmpty);
  });

  group('tema ve bildirim tercihleri', () {
    test('bilinmeyen tema değeri güvenli sistem varsayılanına döner', () {
      expect(AppThemeMode.fromStorage(null), AppThemeMode.system);
      expect(AppThemeMode.fromStorage('unknown'), AppThemeMode.system);
      expect(AppThemeMode.fromStorage('dark'), AppThemeMode.dark);
    });

    test('On This Day varsayılanı kapalıdır ve tek bir tercihtir', () async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettingsService(
        await SharedPreferences.getInstance(),
      );

      expect(settings.loadOnThisDayReminderSettings().enabled, isFalse);
      await settings.saveOnThisDayReminderSettings(
        const OnThisDayReminderSettings(enabled: true),
      );

      expect(settings.loadOnThisDayReminderSettings().enabled, isTrue);
      expect(OnThisDayReminderSettings.scheduledHour, 9);
      expect(OnThisDayReminderSettings.scheduledMinute, 0);
    });

    test('eski açık tercih, tek anahtarlı tercihe güvenle taşınır', () async {
      SharedPreferences.setMockInitialValues({
        'on_this_day.reminder_mode': 'everyMatchingDay',
      });
      final settings = AppSettingsService(
        await SharedPreferences.getInstance(),
      );

      expect(settings.loadOnThisDayReminderSettings().enabled, isTrue);
    });

    test(
      'istenen ve etkili bildirim durumları yeniden başlatmada ayrıdır',
      () async {
        SharedPreferences.setMockInitialValues({});
        final settings = AppSettingsService(
          await SharedPreferences.getInstance(),
        );

        await settings.saveOnThisDayReminderSettings(
          const OnThisDayReminderSettings(enabled: true),
        );
        await settings.saveOnThisDayReminderEffectiveState(
          OnThisDayReminderEffectiveState.permissionDenied,
        );

        final restarted = AppSettingsService(
          await SharedPreferences.getInstance(),
        );
        expect(restarted.loadOnThisDayReminderSettings().enabled, isTrue);
        expect(
          restarted.loadOnThisDayReminderEffectiveState(),
          OnThisDayReminderEffectiveState.permissionDenied,
        );
      },
    );
  });

  group('On This Day planlayıcısı', () {
    late OnThisDayNotificationPlanner planner;

    setUp(() {
      planner = OnThisDayNotificationPlanner(
        resolveZone: () async => tz.getLocation('Etc/UTC'),
      );
    });

    test('eşleşen günleri 09:00 yerel saatte kararlı kimlikle kurar', () async {
      final schedules = await planner.plan(
        eligibleDays: {OnThisDayMonthDay(6, 3), OnThisDayMonthDay(6, 9)},
        settings: const OnThisDayReminderSettings(enabled: true),
        now: DateTime.utc(2027, 6, 1, 9),
      );

      expect(schedules.take(2).map((item) => item.localDate), [
        '2027-06-03',
        '2027-06-09',
      ]);
      expect(schedules.first.at.hour, 9);
      expect(schedules.first.at.minute, 0);
      expect(
        schedules.first.id,
        OnThisDayNotificationPlanner.stableIdFor(2027, 6, 3),
      );
    });

    test('artık gün yalnızca artık yılda planlanır', () async {
      final schedules = await planner.plan(
        eligibleDays: {const OnThisDayMonthDay(2, 29)},
        settings: const OnThisDayReminderSettings(enabled: true),
        now: DateTime.utc(2027, 1, 1),
      );

      expect(schedules, isNotEmpty);
      expect(schedules.first.localDate, '2028-02-29');
    });

    test('planlama en fazla otuz iki yerel bildirimle sınırlıdır', () async {
      final dates = <OnThisDayMonthDay>{};
      for (var day = 1; day <= 31; day++) {
        dates.add(OnThisDayMonthDay(1, day));
        dates.add(OnThisDayMonthDay(3, day));
      }
      final schedules = await planner.plan(
        eligibleDays: dates,
        settings: const OnThisDayReminderSettings(enabled: true),
        now: DateTime.utc(2027, 1, 1),
      );

      expect(schedules.length, OnThisDayNotificationPlanner.maximumSchedules);
    });

    test(
      'kapalı veya izin reddedilmiş durumda yalnızca kendi planlarını siler',
      () async {
        final notifications = _FakeNotificationGateway();
        final reconciler = OnThisDayNotificationReconciler(
          notifications: notifications,
          planner: planner,
          eligibility: _FakeEligibility({const OnThisDayMonthDay(7, 3)}),
        );

        await reconciler.reconcile(
          const OnThisDayReminderSettings(),
          locale: const Locale('tr'),
        );
        expect(notifications.cancelCalls, 1);
        expect(notifications.schedules, isEmpty);

        notifications.permission = NotificationPermissionState.denied;
        await reconciler.reconcile(
          const OnThisDayReminderSettings(enabled: true),
          locale: const Locale('tr'),
        );
        expect(notifications.cancelCalls, 2);
        expect(notifications.schedules, isEmpty);
      },
    );

    test('izin reddi etkin yerel durum olarak bildirilir', () async {
      final notifications = _FakeNotificationGateway()
        ..permission = NotificationPermissionState.denied;
      final reconciler = OnThisDayNotificationReconciler(
        notifications: notifications,
        planner: planner,
        eligibility: _FakeEligibility({const OnThisDayMonthDay(7, 3)}),
      );

      final result = await reconciler.reconcile(
        const OnThisDayReminderSettings(enabled: true),
        locale: const Locale('tr'),
      );
      expect(result, NotificationPermissionState.denied);
      expect(notifications.cancelCalls, 1);
      expect(notifications.schedules, isEmpty);
    });

    test(
      'schedule failure propagates so effective state remains pending',
      () async {
        final notifications = _FakeNotificationGateway()
          ..throwOnSchedule = true;
        final reconciler = OnThisDayNotificationReconciler(
          notifications: notifications,
          planner: planner,
          eligibility: _FakeEligibility({const OnThisDayMonthDay(7, 3)}),
        );

        await expectLater(
          reconciler.reconcile(
            const OnThisDayReminderSettings(enabled: true),
            locale: const Locale('tr'),
          ),
          throwsA(isA<StateError>()),
        );
      },
    );

    test('açık tercih içerikli yerel bildirimleri planlar', () async {
      final notifications = _FakeNotificationGateway();
      final reconciler = OnThisDayNotificationReconciler(
        notifications: notifications,
        planner: planner,
        eligibility: _FakeEligibility({const OnThisDayMonthDay(7, 3)}),
        contentLoader: (_) async => const OnThisDayNotificationContent(
          memoryTitle: 'Tokyo gecesi',
          note: 'Shibuya ışıkları altında unutulmaz bir akşam.',
          yearsAgo: 3,
          imagePath: '/memory/tokyo.jpg',
        ),
      );

      await reconciler.reconcile(
        const OnThisDayReminderSettings(enabled: true),
        locale: const Locale('ja'),
      );

      expect(notifications.cancelCalls, 1);
      expect(notifications.schedules, isNotEmpty);
      expect(notifications.schedules.first.locale.languageCode, 'ja');
      expect(notifications.schedules.first.content.memoryTitle, 'Tokyo gecesi');
      expect(notifications.schedules.first.content.yearsAgo, 3);
      expect(
        notifications.schedules.first.schedule.localDate,
        matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')),
      );
    });
  });

  test('bildirim sunumu başlık, hikâye ve yerel fallback üretir', () {
    final strings = lookupMemoryMapLocalizations(const Locale('tr'));
    final rich = OnThisDayNotificationPresentation.resolve(
      const OnThisDayNotificationContent(
        memoryTitle: 'Kapadokya gün doğumu',
        note: 'Balonlarla başlayan sakin bir sabah.',
        yearsAgo: 2,
      ),
      strings,
    );

    expect(rich.title, 'Tarihte Bugün');
    expect(rich.subtitle, '2 yıl önce');
    expect(rich.body, '2 yıl önce · Kapadokya gün doğumu');
    expect(rich.expandedText, contains('Balonlarla başlayan'));

    final fallback = OnThisDayNotificationPresentation.resolve(
      const OnThisDayNotificationContent(),
      strings,
    );
    expect(fallback.title, 'Tarihte Bugün');
    expect(fallback.body, 'Anı');
    expect(fallback.body, isNotEmpty);
  });

  group('kalıcı bildirim uzlaştırması', () {
    late OnThisDayNotificationPlanner planner;

    setUp(() {
      planner = OnThisDayNotificationPlanner(
        resolveZone: () async => tz.getLocation('Etc/UTC'),
      );
    });

    Future<
      ({
        AppSettingsService settings,
        _FakeNotificationGateway gateway,
        OnThisDayNotificationCoordinator coordinator,
      })
    >
    subject({Map<String, Object>? initial}) async {
      SharedPreferences.setMockInitialValues(initial ?? const {});
      final settings = AppSettingsService(
        await SharedPreferences.getInstance(),
      );
      final gateway = _FakeNotificationGateway();
      final coordinator = OnThisDayNotificationCoordinator(
        settings: settings,
        notifications: gateway,
        reconciler: OnThisDayNotificationReconciler(
          notifications: gateway,
          planner: planner,
          eligibility: _FakeEligibility({const OnThisDayMonthDay(7, 3)}),
        ),
      );
      return (settings: settings, gateway: gateway, coordinator: coordinator);
    }

    test('NOTIF-01/02/03 eski tercih tek seferde güvenli taşınır', () async {
      final value = await subject(
        initial: {'on_this_day.reminder_enabled': false},
      );

      final migrated = await value.settings
          .ensureOnThisDayReminderStateMigrated();
      expect(migrated.desiredEnabled, isFalse);
      expect(migrated.effectiveState, OnThisDayReminderEffectiveState.unknown);
      expect(migrated.pendingAction, OnThisDayReminderPendingAction.cancel);
      final restarted = AppSettingsService(
        await SharedPreferences.getInstance(),
      );
      final repeated = await restarted.ensureOnThisDayReminderStateMigrated();
      expect(repeated.migrationVersion, migrated.migrationVersion);
      expect(repeated.operationRevision, migrated.operationRevision);
    });

    test(
      'NOTIF-04/06 etkinleştirme ve doğrulanmış kapatma kalıcıdır',
      () async {
        final value = await subject();
        await value.settings.setOnThisDayReminderPreference(true);
        final enabled = await value.coordinator.reconcile(
          locale: const Locale('tr'),
        );
        expect(enabled.effectiveState, OnThisDayReminderEffectiveState.active);
        expect(enabled.pendingAction, OnThisDayReminderPendingAction.none);

        await value.settings.setOnThisDayReminderPreference(false);
        final disabled = await value.coordinator.reconcile(
          locale: const Locale('tr'),
        );
        expect(
          disabled.effectiveState,
          OnThisDayReminderEffectiveState.inactive,
        );
        expect(disabled.pendingAction, OnThisDayReminderPendingAction.none);
      },
    );

    test('NOTIF-05 zamanlama hatası bekleyen işi korur', () async {
      final value = await subject();
      value.gateway.throwOnSchedule = true;
      await value.settings.setOnThisDayReminderPreference(true);

      final state = await value.coordinator.reconcile(
        locale: const Locale('tr'),
      );
      expect(state.effectiveState, OnThisDayReminderEffectiveState.unknown);
      expect(state.pendingAction, OnThisDayReminderPendingAction.schedule);
    });

    test('NOTIF-06B eksik native plan seti active sayılmaz', () async {
      final value = await subject();
      await value.settings.setOnThisDayReminderPreference(true);
      value.gateway.managedIdsOverride = <int>{1};

      final state = await value.coordinator.reconcile(
        locale: const Locale('tr'),
      );

      expect(value.gateway.lastExpectedIds, isNotEmpty);
      expect(state.effectiveState, OnThisDayReminderEffectiveState.unknown);
      expect(state.pendingAction, OnThisDayReminderPendingAction.schedule);
    });

    test('NOTIF-06C boş beklenen plan seti kararlı etkin durumdur', () async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettingsService(
        await SharedPreferences.getInstance(),
      );
      final gateway = _FakeNotificationGateway();
      final coordinator = OnThisDayNotificationCoordinator(
        settings: settings,
        notifications: gateway,
        reconciler: OnThisDayNotificationReconciler(
          notifications: gateway,
          planner: planner,
          eligibility: const _FakeEligibility(<OnThisDayMonthDay>{}),
        ),
      );
      await settings.setOnThisDayReminderPreference(true);

      final state = await coordinator.reconcile(locale: const Locale('tr'));

      expect(gateway.lastExpectedIds, isEmpty);
      expect(state.effectiveState, OnThisDayReminderEffectiveState.active);
      expect(state.pendingAction, OnThisDayReminderPendingAction.none);
    });

    test(
      'NOTIF-07/08 başarısız veya doğrulanamayan iptal beklemede kalır',
      () async {
        final value = await subject();
        await value.settings.ensureOnThisDayReminderStateMigrated();
        value.gateway.throwOnCancel = true;
        final failed = await value.coordinator.reconcile(
          locale: const Locale('tr'),
        );
        expect(failed.pendingAction, OnThisDayReminderPendingAction.cancel);

        value.gateway.throwOnCancel = false;
        value.gateway.presenceOverride = ManagedSchedulePresence.unknown;
        final unknown = await value.coordinator.reconcile(
          locale: const Locale('tr'),
        );
        expect(unknown.effectiveState, OnThisDayReminderEffectiveState.unknown);
        expect(unknown.pendingAction, OnThisDayReminderPendingAction.cancel);
      },
    );

    test(
      'NOTIF-09/10 yeniden başlatma ve ön-plan uzlaştırması idempotenttir',
      () async {
        final value = await subject();
        await value.settings.setOnThisDayReminderPreference(true);
        await value.coordinator.reconcile(locale: const Locale('tr'));
        final firstSchedules = value.gateway.schedules.length;
        await value.coordinator.reconcile(locale: const Locale('tr'));
        expect(value.gateway.schedules.length, firstSchedules);
        expect(value.gateway.cancelCalls, greaterThanOrEqualTo(2));
      },
    );

    test('NOTIF-11/13 geç iptal sonucu yeni etkinleştirmeyi ezemez', () async {
      final value = await subject();
      await value.settings.ensureOnThisDayReminderStateMigrated();
      final gate = Completer<void>();
      value.gateway.cancelGate = gate;
      final staleCancel = value.coordinator.reconcile(
        locale: const Locale('tr'),
      );
      await value.gateway.cancelStarted.future;
      await value.settings.setOnThisDayReminderPreference(true);
      gate.complete();
      final state = await staleCancel;
      expect(state.desiredEnabled, isTrue);
      expect(state.effectiveState, OnThisDayReminderEffectiveState.active);
      expect(state.pendingAction, OnThisDayReminderPendingAction.none);
    });

    test('NOTIF-12/14 yeni kapatma geç zamanlama sonucunu ezer', () async {
      final value = await subject();
      await value.settings.setOnThisDayReminderPreference(true);
      final gate = Completer<void>();
      value.gateway.scheduleGate = gate;
      final staleSchedule = value.coordinator.reconcile(
        locale: const Locale('tr'),
      );
      await value.gateway.scheduleStarted.future;
      await value.settings.setOnThisDayReminderPreference(false);
      gate.complete();
      final state = await staleSchedule;
      expect(state.desiredEnabled, isFalse);
      expect(state.effectiveState, OnThisDayReminderEffectiveState.inactive);
      expect(state.pendingAction, OnThisDayReminderPendingAction.none);
    });

    test('NOTIF-15/16 en son tercih kazanır ve çift plan oluşmaz', () async {
      final value = await subject();
      await value.settings.setOnThisDayReminderPreference(true);
      await value.settings.setOnThisDayReminderPreference(false);
      final state = await value.coordinator.reconcile(
        locale: const Locale('tr'),
      );
      expect(state.desiredEnabled, isFalse);
      expect(value.gateway.schedules, isEmpty);
    });

    test(
      'NOTIF-17 yalnızca uygulamanın yönetilen planları hedeflenir',
      () async {
        final value = await subject();
        value.gateway.unrelatedScheduleCount = 1;
        await value.settings.ensureOnThisDayReminderStateMigrated();
        await value.coordinator.reconcile(locale: const Locale('tr'));
        expect(value.gateway.unrelatedScheduleCount, 1);
      },
    );

    test('NOTIF-18 dispose geç yerel durum yayınını engeller', () async {
      final value = await subject();
      await value.settings.ensureOnThisDayReminderStateMigrated();
      final gate = Completer<void>();
      value.gateway.cancelGate = gate;
      final future = value.coordinator.reconcile(locale: const Locale('tr'));
      await value.gateway.cancelStarted.future;
      value.coordinator.dispose();
      gate.complete();
      final state = await future;
      expect(state.pendingAction, OnThisDayReminderPendingAction.cancel);
    });
  });
}

class _FakeNotificationGateway implements LocalNotificationGateway {
  NotificationPermissionState permission = NotificationPermissionState.granted;
  int cancelCalls = 0;
  bool throwOnSchedule = false;
  bool throwOnCancel = false;
  ManagedSchedulePresence? presenceOverride;
  Set<int>? managedIdsOverride;
  Set<int> lastExpectedIds = const <int>{};
  Completer<void>? cancelGate;
  Completer<void>? scheduleGate;
  final Completer<void> cancelStarted = Completer<void>();
  final Completer<void> scheduleStarted = Completer<void>();
  int unrelatedScheduleCount = 0;
  final List<_ScheduledCall> schedules = <_ScheduledCall>[];

  @override
  Future<void> cancelManagedSchedules() async {
    cancelCalls += 1;
    if (!cancelStarted.isCompleted) cancelStarted.complete();
    await cancelGate?.future;
    if (throwOnCancel) throw StateError('injected cancellation failure');
    schedules.clear();
  }

  @override
  Future<ManagedSchedulePresence> managedSchedulePresence({
    required Set<int> expectedIds,
  }) async {
    lastExpectedIds = Set<int>.unmodifiable(expectedIds);
    final override = presenceOverride;
    if (override != null) return override;
    final managedIds =
        managedIdsOverride ?? schedules.map((call) => call.schedule.id).toSet();
    if (managedIds.isEmpty) {
      return expectedIds.isEmpty
          ? ManagedSchedulePresence.exact
          : ManagedSchedulePresence.absent;
    }
    if (managedIds.length == expectedIds.length &&
        managedIds.containsAll(expectedIds)) {
      return ManagedSchedulePresence.exact;
    }
    return ManagedSchedulePresence.partial;
  }

  @override
  Future<NotificationPermissionState> permissionState() async => permission;

  @override
  Future<void> schedule({
    required OnThisDaySchedule schedule,
    required OnThisDayNotificationContent content,
    required Locale locale,
  }) async {
    if (throwOnSchedule) throw StateError('injected scheduling failure');
    if (!scheduleStarted.isCompleted) scheduleStarted.complete();
    await scheduleGate?.future;
    schedules.add(_ScheduledCall(schedule, content, locale));
  }
}

class _ScheduledCall {
  const _ScheduledCall(this.schedule, this.content, this.locale);

  final OnThisDaySchedule schedule;
  final OnThisDayNotificationContent content;
  final Locale locale;
}

class _FakeEligibility implements OnThisDayNotificationEligibility {
  const _FakeEligibility(this.days);

  final Set<OnThisDayMonthDay> days;

  @override
  Future<Set<OnThisDayMonthDay>> eligibleMonthDays({
    DateTime? referenceDate,
  }) async => days;
}
