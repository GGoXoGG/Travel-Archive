import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/memory_map_localizations.dart';
import 'app_settings_service.dart';
import 'on_this_day_service.dart';

/// Owns the platform notification boundary for local On This Day reminders.
///
/// It never sends information to a server. The opaque payload contains only
/// the destination date; user-facing title, story preview and optional local
/// photo are held by the OS as part of the scheduled local notification.
abstract interface class LocalNotificationGateway {
  Future<NotificationPermissionState> permissionState();
  Future<void> cancelManagedSchedules();
  Future<ManagedSchedulePresence> managedSchedulePresence({
    required Set<int> expectedIds,
  });
  Future<void> schedule({
    required OnThisDaySchedule schedule,
    required OnThisDayNotificationContent content,
    required Locale locale,
  });
}

abstract interface class DiffLocalNotificationGateway
    implements LocalNotificationGateway {
  Future<Set<int>> managedScheduleIds();

  Future<void> cancelManagedSchedule(int id);
}

/// Presence is deliberately tri-state.  A non-throwing platform `cancel` is
/// not evidence that a schedule is gone when the platform cannot enumerate
/// our managed IDs.
enum ManagedSchedulePresence { exact, partial, absent, unknown }

class LocalNotificationService implements DiffLocalNotificationGateway {
  static const channelId = 'memory_map_on_this_day';
  static const _payloadPrefix = 'on-this-day:';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  LocalNotificationService(this._plugin);

  bool get _supportsScheduling =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> initialize({
    required void Function(String payload) onTap,
    required Locale locale,
  }) async {
    if (_initialized || !_supportsScheduling) return;

    void handlePayload(String? payload) {
      if (payload != null && payload.startsWith(_payloadPrefix)) {
        onTap(payload);
      }
    }

    const settings = InitializationSettings(
      android: AndroidInitializationSettings(
        '@drawable/ic_memory_map_foreground',
      ),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) =>
          handlePayload(response.payload),
    );

    await _ensureAndroidChannel(locale);
    _initialized = true;

    // Taps that launched a terminated app do not trigger the in-process
    // response callback, so resolve them explicitly after the router exists.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      handlePayload(launch?.notificationResponse?.payload);
    }
  }

  @override
  Future<NotificationPermissionState> permissionState() async {
    if (!_supportsScheduling) return NotificationPermissionState.unavailable;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final androidEnabled = await android?.areNotificationsEnabled();
    if (androidEnabled == false) return NotificationPermissionState.denied;

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final iosPermissions = await ios?.checkPermissions();
    if (iosPermissions != null &&
        (!iosPermissions.isEnabled || !iosPermissions.isAlertEnabled)) {
      return NotificationPermissionState.denied;
    }
    return NotificationPermissionState.granted;
  }

  Future<bool> requestPermission() async {
    if (!_supportsScheduling) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final androidGranted = await android?.requestNotificationsPermission();
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final iosGranted = await ios?.requestPermissions(
      alert: true,
      sound: false,
      badge: false,
    );
    return androidGranted ?? iosGranted ?? true;
  }

  Future<List<PendingNotificationRequest>> pending() {
    if (!_supportsScheduling) return Future.value(const []);
    return _plugin.pendingNotificationRequests();
  }

  @override
  Future<ManagedSchedulePresence> managedSchedulePresence({
    required Set<int> expectedIds,
  }) async {
    if (!_supportsScheduling) return ManagedSchedulePresence.unknown;
    final managedIds = (await pending())
        .where((request) => request.payload?.startsWith(_payloadPrefix) == true)
        .map((request) => request.id)
        .toSet();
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
  Future<Set<int>> managedScheduleIds() async {
    if (!_supportsScheduling) return const <int>{};
    return (await pending())
        .where((request) => request.payload?.startsWith(_payloadPrefix) == true)
        .map((request) => request.id)
        .toSet();
  }

  @override
  Future<void> cancelManagedSchedule(int id) async {
    if (!_supportsScheduling) return;
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelManagedSchedules() async {
    for (final id in await managedScheduleIds()) {
      await cancelManagedSchedule(id);
    }
  }

  @override
  Future<void> schedule({
    required OnThisDaySchedule schedule,
    required OnThisDayNotificationContent content,
    required Locale locale,
  }) async {
    if (!_supportsScheduling) return;
    final strings = lookupMemoryMapLocalizations(locale);
    await _ensureAndroidChannel(locale);
    final presentation = OnThisDayNotificationPresentation.resolve(
      content,
      strings,
    );
    final imagePath = _existingImagePath(content.imagePath);
    final androidStyle = imagePath != null
        ? BigPictureStyleInformation(
            FilePathAndroidBitmap(imagePath),
            contentTitle: presentation.title,
            summaryText: presentation.expandedText,
            hideExpandedLargeIcon: true,
            showBigPictureWhenCollapsed: true,
          )
        : BigTextStyleInformation(
            presentation.expandedText,
            contentTitle: presentation.title,
          );
    await _plugin.zonedSchedule(
      id: schedule.id,
      title: presentation.title,
      body: presentation.body,
      scheduledDate: schedule.at,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          strings.notificationChannelName,
          channelDescription: strings.notificationChannelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          visibility: NotificationVisibility.private,
          playSound: false,
          enableVibration: false,
          icon: 'ic_memory_map_foreground',
          styleInformation: androidStyle,
          category: AndroidNotificationCategory.reminder,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: false,
          presentBadge: false,
          subtitle: presentation.subtitle,
          threadIdentifier: channelId,
          attachments: imagePath == null
              ? null
              : [DarwinNotificationAttachment(imagePath)],
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: '$_payloadPrefix${schedule.localDate}',
    );
  }

  static String? _existingImagePath(String? value) {
    final path = value?.trim();
    if (path == null || path.isEmpty) return null;
    return File(path).existsSync() ? path : null;
  }

  /// Recreating the channel lets Android refresh its user-visible name and
  /// description after an in-app language change. Android preserves its
  /// immutable delivery settings (importance, sound and vibration).
  Future<void> _ensureAndroidChannel(Locale locale) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final strings = lookupMemoryMapLocalizations(locale);
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        channelId,
        strings.notificationChannelName,
        description: strings.notificationChannelDescription,
        importance: Importance.defaultImportance,
        playSound: false,
        enableVibration: false,
      ),
    );
  }
}

enum NotificationPermissionState { granted, denied, unavailable }

class OnThisDayNotificationContent {
  const OnThisDayNotificationContent({
    this.memoryTitle,
    this.note,
    this.location,
    this.yearsAgo,
    this.imagePath,
  });

  final String? memoryTitle;
  final String? note;
  final String? location;
  final int? yearsAgo;
  final String? imagePath;

  factory OnThisDayNotificationContent.fromMemory(OnThisDayMemory memory) {
    return OnThisDayNotificationContent(
      memoryTitle: memory.displayTitle,
      note: memory.note,
      location: memory.locationString,
      yearsAgo: memory.yearsAgo,
      imagePath: memory.firstThumbnailPath ?? memory.firstPhotoPath,
    );
  }
}

class OnThisDayNotificationPresentation {
  const OnThisDayNotificationPresentation({
    required this.title,
    required this.subtitle,
    required this.body,
    required this.expandedText,
  });

  final String title;
  final String? subtitle;
  final String body;
  final String expandedText;

  static OnThisDayNotificationPresentation resolve(
    OnThisDayNotificationContent content,
    MemoryMapLocalizations strings,
  ) {
    final memoryTitle = _clean(content.memoryTitle, 90);
    final displayTitle = memoryTitle ?? strings.quickAddDefaultTitle;
    final years = content.yearsAgo;
    final subtitle = years == null
        ? null
        : strings.homeSuggestionOnThisDayHeadline(years);
    final lead = [?subtitle, displayTitle].join(' · ');
    final preview = _clean(content.note, 220) ?? _clean(content.location, 140);
    return OnThisDayNotificationPresentation(
      title: strings.onThisDayTitle,
      subtitle: subtitle,
      body: lead,
      expandedText: preview == null ? lead : '$lead\n$preview',
    );
  }

  static String? _clean(String? value, int maximumLength) {
    final normalized = value?.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized == null || normalized.isEmpty) return null;
    if (normalized.length <= maximumLength) return normalized;
    return '${normalized.substring(0, maximumLength - 1).trimRight()}…';
  }
}

class OnThisDaySchedule {
  final int id;
  final tz.TZDateTime at;
  final String localDate;

  const OnThisDaySchedule({
    required this.id,
    required this.at,
    required this.localDate,
  });
}

typedef OnThisDayZoneResolver = Future<tz.Location> Function();
typedef OnThisDayNotificationContentLoader =
    Future<OnThisDayNotificationContent?> Function(DateTime referenceDate);

/// Creates a bounded, deterministic rolling schedule. Leap-day memories are
/// scheduled only in leap years. The product deliberately sends one private,
/// local reminder for each matching day; frequency and content are no longer
/// a settings decision.
class OnThisDayNotificationPlanner {
  static const maximumSchedules = 32;

  final OnThisDayZoneResolver _resolveZone;

  OnThisDayNotificationPlanner({OnThisDayZoneResolver? resolveZone})
    : _resolveZone = resolveZone ?? _platformLocalZone;

  Future<List<OnThisDaySchedule>> plan({
    required Set<OnThisDayMonthDay> eligibleDays,
    required OnThisDayReminderSettings settings,
    DateTime? now,
  }) async {
    final zone = await _resolveZone();
    final localNow = tz.TZDateTime.from(now ?? DateTime.now(), zone);
    final candidates = <tz.TZDateTime>[];
    for (
      var offset = 0;
      offset < 800 && candidates.length < maximumSchedules * 4;
      offset++
    ) {
      final date = tz.TZDateTime(
        zone,
        localNow.year,
        localNow.month,
        localNow.day + offset,
        OnThisDayReminderSettings.scheduledHour,
        OnThisDayReminderSettings.scheduledMinute,
      );
      if (!date.isAfter(localNow) ||
          !eligibleDays.contains(OnThisDayMonthDay(date.month, date.day))) {
        continue;
      }
      candidates.add(date);
    }
    return candidates
        .take(maximumSchedules)
        .map(
          (date) => OnThisDaySchedule(
            id: stableIdFor(date.year, date.month, date.day),
            at: date,
            localDate: _dateString(date),
          ),
        )
        .toList(growable: false);
  }

  static int stableIdFor(int year, int month, int day) =>
      700000000 + (year * 10000) + (month * 100) + day;

  static String _dateString(tz.TZDateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static Future<tz.Location> _platformLocalZone() async {
    tz_data.initializeTimeZones();
    final identifier = (await FlutterTimezone.getLocalTimezone()).identifier;
    try {
      return tz.getLocation(identifier);
    } on tz.LocationNotFoundException {
      // timezone 0.11 no longer exposes the legacy `UTC` alias. Native
      // platforms can still report it, so retain a deterministic fallback
      // rather than disabling the reminder scheduler on those devices.
      return tz.getLocation('Etc/UTC');
    }
  }
}

/// Single-flight and coalescing reconciliation. A settings change that lands
/// during an active native scheduling call is processed immediately afterwards
/// rather than being silently lost.
class OnThisDayNotificationReconciler {
  final LocalNotificationGateway notifications;
  final OnThisDayNotificationPlanner planner;
  final OnThisDayNotificationEligibility eligibility;
  final OnThisDayNotificationContentLoader? contentLoader;

  Future<OnThisDayNotificationReconcileResult>? _inFlight;
  _OnThisDayReconcileRequest? _queuedRequest;

  OnThisDayNotificationReconciler({
    required this.notifications,
    required this.planner,
    required this.eligibility,
    this.contentLoader,
  });

  Future<NotificationPermissionState> reconcile(
    OnThisDayReminderSettings settings, {
    required Locale locale,
  }) async {
    return (await reconcileWithExpectation(
      settings,
      locale: locale,
    )).permission;
  }

  Future<OnThisDayNotificationReconcileResult> reconcileWithExpectation(
    OnThisDayReminderSettings settings, {
    required Locale locale,
  }) {
    _queuedRequest = _OnThisDayReconcileRequest(settings, locale);
    return _inFlight ??= _drain().whenComplete(() => _inFlight = null);
  }

  Future<OnThisDayNotificationReconcileResult> _drain() async {
    var result = const OnThisDayNotificationReconcileResult(
      permission: NotificationPermissionState.unavailable,
      expectedManagedIds: <int>{},
    );
    while (_queuedRequest != null) {
      final request = _queuedRequest!;
      _queuedRequest = null;
      result = await _reconcile(request.settings, locale: request.locale);
    }
    return result;
  }

  Future<OnThisDayNotificationReconcileResult> _reconcile(
    OnThisDayReminderSettings settings, {
    required Locale locale,
  }) async {
    final permission = await notifications.permissionState();
    if (!settings.enabled ||
        permission != NotificationPermissionState.granted) {
      await notifications.cancelManagedSchedules();
      return OnThisDayNotificationReconcileResult(
        permission: permission,
        expectedManagedIds: const <int>{},
      );
    }

    final schedules = await planner.plan(
      eligibleDays: await eligibility.eligibleMonthDays(),
      settings: settings,
    );
    final desiredIds = schedules.map((schedule) => schedule.id).toSet();
    final diffGateway = notifications is DiffLocalNotificationGateway
        ? notifications as DiffLocalNotificationGateway
        : null;

    if (diffGateway == null) {
      await notifications.cancelManagedSchedules();
      for (final schedule in schedules) {
        final content = await _contentFor(schedule);
        await notifications.schedule(
          schedule: schedule,
          content: content,
          locale: locale,
        );
      }
    } else {
      final existingIds = await diffGateway.managedScheduleIds();
      // Schedule or replace desired IDs first. A process death at this point can
      // leave extra obsolete notifications, but never loses the new desired set.
      for (final schedule in schedules) {
        final content = await _contentFor(schedule);
        await notifications.schedule(
          schedule: schedule,
          content: content,
          locale: locale,
        );
      }
      final afterSchedule = await diffGateway.managedScheduleIds();
      if (!afterSchedule.containsAll(desiredIds)) {
        throw StateError('Native notification publication is incomplete.');
      }
      for (final obsoleteId in existingIds.difference(desiredIds)) {
        await diffGateway.cancelManagedSchedule(obsoleteId);
      }
    }
    return OnThisDayNotificationReconcileResult(
      permission: permission,
      expectedManagedIds: desiredIds,
    );
  }

  Future<OnThisDayNotificationContent> _contentFor(
    OnThisDaySchedule schedule,
  ) async {
    return await contentLoader?.call(schedule.at) ??
        const OnThisDayNotificationContent();
  }
}

class OnThisDayNotificationReconcileResult {
  const OnThisDayNotificationReconcileResult({
    required this.permission,
    required this.expectedManagedIds,
  });

  final NotificationPermissionState permission;
  final Set<int> expectedManagedIds;
}

/// Persists desired preference separately from the last native state that the
/// app can actually verify.  Native calls are serialized and guarded by the
/// durable operation revision so a late cancel/schedule result cannot undo a
/// newer Settings choice.
class OnThisDayNotificationCoordinator {
  OnThisDayNotificationCoordinator({
    required AppSettingsService settings,
    required OnThisDayNotificationReconciler reconciler,
    required LocalNotificationGateway notifications,
  }) : _settings = settings,
       _reconciler = reconciler,
       _notifications = notifications;

  final AppSettingsService _settings;
  final OnThisDayNotificationReconciler _reconciler;
  final LocalNotificationGateway _notifications;

  Future<OnThisDayReminderPersistentState>? _inFlight;
  bool _rerunRequested = false;
  bool _disposed = false;

  Future<OnThisDayReminderPersistentState> reconcile({required Locale locale}) {
    if (_disposed) {
      return Future.value(_settings.loadOnThisDayReminderPersistentState());
    }
    if (_inFlight != null) {
      _rerunRequested = true;
      return _inFlight!;
    }
    return _inFlight = _drain(locale).whenComplete(() => _inFlight = null);
  }

  /// Providers call this when their scope is destroyed.  The underlying
  /// platform client is not owned here; disposal only prevents late state
  /// publication from this coordinator.
  void dispose() {
    _disposed = true;
  }

  Future<OnThisDayReminderPersistentState> _drain(Locale locale) async {
    do {
      _rerunRequested = false;
      final captured = await _settings.ensureOnThisDayReminderStateMigrated();
      final result = await _reconcileCaptured(captured, locale);
      if (_disposed) return _settings.loadOnThisDayReminderPersistentState();
      final published = await _settings.publishOnThisDayNativeResult(
        expectedRevision: captured.operationRevision,
        effectiveState: result.effectiveState,
        pendingAction: result.pendingAction,
      );
      if (!published) {
        _rerunRequested = true;
      }
    } while (_rerunRequested && !_disposed);
    return _settings.loadOnThisDayReminderPersistentState();
  }

  Future<_OnThisDayNativeResult> _reconcileCaptured(
    OnThisDayReminderPersistentState captured,
    Locale locale,
  ) async {
    try {
      final reconciliation = await _reconciler.reconcileWithExpectation(
        OnThisDayReminderSettings(enabled: captured.desiredEnabled),
        locale: locale,
      );
      final presence = await _notifications.managedSchedulePresence(
        expectedIds: reconciliation.expectedManagedIds,
      );
      if (!captured.desiredEnabled) {
        return presence == ManagedSchedulePresence.exact
            ? const _OnThisDayNativeResult(
                OnThisDayReminderEffectiveState.inactive,
                OnThisDayReminderPendingAction.none,
              )
            : const _OnThisDayNativeResult(
                OnThisDayReminderEffectiveState.unknown,
                OnThisDayReminderPendingAction.cancel,
              );
      }
      if (reconciliation.permission != NotificationPermissionState.granted) {
        return const _OnThisDayNativeResult(
          OnThisDayReminderEffectiveState.permissionDenied,
          OnThisDayReminderPendingAction.schedule,
        );
      }
      return presence == ManagedSchedulePresence.exact
          ? const _OnThisDayNativeResult(
              OnThisDayReminderEffectiveState.active,
              OnThisDayReminderPendingAction.none,
            )
          : const _OnThisDayNativeResult(
              OnThisDayReminderEffectiveState.unknown,
              OnThisDayReminderPendingAction.schedule,
            );
    } catch (_) {
      return _OnThisDayNativeResult(
        OnThisDayReminderEffectiveState.unknown,
        captured.desiredEnabled
            ? OnThisDayReminderPendingAction.schedule
            : OnThisDayReminderPendingAction.cancel,
      );
    }
  }
}

class _OnThisDayNativeResult {
  const _OnThisDayNativeResult(this.effectiveState, this.pendingAction);

  final OnThisDayReminderEffectiveState effectiveState;
  final OnThisDayReminderPendingAction pendingAction;
}

class _OnThisDayReconcileRequest {
  final OnThisDayReminderSettings settings;
  final Locale locale;

  const _OnThisDayReconcileRequest(this.settings, this.locale);
}
