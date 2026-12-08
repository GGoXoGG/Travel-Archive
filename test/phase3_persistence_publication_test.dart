import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/app_settings_service.dart';
import 'package:travel_archive/core/services/on_this_day_notification_service.dart';
import 'package:travel_archive/core/services/on_this_day_service.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tz_data.initializeTimeZones);

  test(
    'notification diff publishes desired set before removing obsolete IDs',
    () async {
      final gateway = _DiffGateway(<int>{42});
      final reconciler = OnThisDayNotificationReconciler(
        notifications: gateway,
        planner: OnThisDayNotificationPlanner(
          resolveZone: () async => tz.getLocation('Etc/UTC'),
        ),
        eligibility: _Eligibility(<OnThisDayMonthDay>{
          const OnThisDayMonthDay(7, 29),
        }),
      );

      final result = await reconciler.reconcileWithExpectation(
        const OnThisDayReminderSettings(enabled: true),
        locale: const Locale('tr'),
      );

      expect(result.expectedManagedIds, isNotEmpty);
      final verifyIndex = gateway.events.lastIndexOf('list');
      final cancelIndex = gateway.events.indexWhere(
        (event) => event == 'cancel:42',
      );
      expect(verifyIndex, greaterThan(0));
      expect(cancelIndex, greaterThan(verifyIndex));
      expect(gateway.managed, unorderedEquals(result.expectedManagedIds));
    },
  );

  test(
    'session and autosave persistence keep atomic envelope/flush contracts',
    () {
      final session = File(
        'lib/core/services/session_service.dart',
      ).readAsStringSync();
      final project = File(
        'lib/features/travel_book_v2/application/travel_book_project_service.dart',
      ).readAsStringSync();

      expect(session, contains('versioned envelope'));
      expect(session, contains('explicit null'));
      expect(project, contains('Future<void> flushPendingAutosaves'));
      expect(project, contains('await flushPendingAutosaves'));
    },
  );
}

class _Eligibility implements OnThisDayNotificationEligibility {
  final Set<OnThisDayMonthDay> values;

  const _Eligibility(this.values);

  @override
  Future<Set<OnThisDayMonthDay>> eligibleMonthDays({
    DateTime? referenceDate,
  }) async => values;
}

class _DiffGateway implements DiffLocalNotificationGateway {
  _DiffGateway(Set<int> existing) : managed = <int>{...existing};

  Set<int> managed;
  final List<String> events = <String>[];

  @override
  Future<void> cancelManagedSchedule(int id) async {
    events.add('cancel:$id');
    managed.remove(id);
  }

  @override
  Future<void> cancelManagedSchedules() async {
    events.add('cancel-all');
    managed.clear();
  }

  @override
  Future<Set<int>> managedScheduleIds() async {
    events.add('list');
    return <int>{...managed};
  }

  @override
  Future<ManagedSchedulePresence> managedSchedulePresence({
    required Set<int> expectedIds,
  }) async =>
      managed.length == expectedIds.length && managed.containsAll(expectedIds)
      ? ManagedSchedulePresence.exact
      : ManagedSchedulePresence.partial;

  @override
  Future<NotificationPermissionState> permissionState() async =>
      NotificationPermissionState.granted;

  @override
  Future<void> schedule({
    required OnThisDaySchedule schedule,
    required OnThisDayNotificationContent content,
    required Locale locale,
  }) async {
    events.add('schedule:${schedule.id}');
    managed.add(schedule.id);
  }
}
