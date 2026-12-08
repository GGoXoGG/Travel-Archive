import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme_mode.dart';

enum AppLocalePreference {
  system('system', null, 'System'),
  english('en', Locale('en'), 'English'),
  spanish('es', Locale('es'), 'Espa\u00f1ol'),
  french('fr', Locale('fr'), 'Fran\u00e7ais'),
  german('de', Locale('de'), 'Deutsch'),
  italian('it', Locale('it'), 'Italiano'),
  portuguese('pt', Locale('pt'), 'Portugu\u00eas'),
  russian('ru', Locale('ru'), '\u0420\u0443\u0441\u0441\u043a\u0438\u0439'),
  turkish('tr', Locale('tr'), 'T\u00fcrk\u00e7e'),
  chinese('zh', Locale('zh'), '\u7b80\u4f53\u4e2d\u6587'),
  japanese('ja', Locale('ja'), '\u65e5\u672c\u8a9e'),
  korean('ko', Locale('ko'), '\ud55c\uad6d\uc5b4');

  const AppLocalePreference(this.storageValue, this.locale, this.autonym);

  final String storageValue;
  final Locale? locale;
  final String autonym;
}

enum NearbyMapDimensionPreference { adaptive3d, twoDimensional }

enum OnThisDayReminderEffectiveState {
  inactive,
  active,
  pending,
  permissionDenied,
  unknown,
}

/// Native scheduler work that has not yet been proven complete.  This is
/// deliberately separate from the user's desired setting: a failed cancel
/// must not make a live OS notification look disabled in Settings.
enum OnThisDayReminderPendingAction { none, schedule, cancel }

/// Durable, revision-guarded reminder state.  The legacy `enabled` setting is
/// retained as the desired preference for backwards compatibility; the rest
/// of this value records only what the app can prove about its own managed
/// native notification IDs.
class OnThisDayReminderPersistentState {
  const OnThisDayReminderPersistentState({
    required this.desiredEnabled,
    required this.effectiveState,
    required this.pendingAction,
    required this.operationRevision,
    required this.migrationVersion,
    this.lastAttemptAt,
  });

  final bool desiredEnabled;
  final OnThisDayReminderEffectiveState effectiveState;
  final OnThisDayReminderPendingAction pendingAction;
  final int operationRevision;
  final int migrationVersion;
  final DateTime? lastAttemptAt;

  OnThisDayReminderPersistentState copyWith({
    bool? desiredEnabled,
    OnThisDayReminderEffectiveState? effectiveState,
    OnThisDayReminderPendingAction? pendingAction,
    int? operationRevision,
    int? migrationVersion,
    DateTime? lastAttemptAt,
    bool clearLastAttemptAt = false,
  }) => OnThisDayReminderPersistentState(
    desiredEnabled: desiredEnabled ?? this.desiredEnabled,
    effectiveState: effectiveState ?? this.effectiveState,
    pendingAction: pendingAction ?? this.pendingAction,
    operationRevision: operationRevision ?? this.operationRevision,
    migrationVersion: migrationVersion ?? this.migrationVersion,
    lastAttemptAt: clearLastAttemptAt
        ? null
        : (lastAttemptAt ?? this.lastAttemptAt),
  );
}

extension AppLocalePreferenceX on AppLocalePreference {
  static AppLocalePreference fromStorage(String? value) {
    return AppLocalePreference.values.firstWhere(
      (preference) => preference.storageValue == value,
      orElse: () => AppLocalePreference.system,
    );
  }
}

class AppSettingsService {
  static const _localePreferenceKey = 'app.locale_preference';
  static const _nearbyMapDimensionKey = 'app.nearby_map_dimension';
  static const _themeModeKey = 'app.theme_mode';
  static const _onThisDayEnabledKey = 'on_this_day.reminder_enabled';
  static const _onThisDayStateBlobKey = 'on_this_day.reminder_state_v1';
  static const _onThisDayEffectiveStateKey =
      'on_this_day.reminder_effective_state';
  static const _onThisDayPendingActionKey =
      'on_this_day.reminder_pending_action';
  static const _onThisDayOperationRevisionKey =
      'on_this_day.reminder_operation_revision';
  static const _onThisDayMigrationVersionKey =
      'on_this_day.reminder_migration_version';
  static const _onThisDayLastAttemptAtKey =
      'on_this_day.reminder_last_attempt_at';
  static const _onThisDayStateMigrationVersion = 1;
  static const _openedTravelBookProjectIdsKey =
      'travel_book.opened_project_ids';
  // Kept only as one-release migration inputs. These were never part of a
  // public release, but accepting them makes local development installs safe.
  static const _onThisDayModeKey = 'on_this_day.reminder_mode';

  final SharedPreferences _preferences;
  Future<void> _onThisDayStateQueue = Future<void>.value();
  final Map<String, Future<void>> _preferenceWriteQueues =
      <String, Future<void>>{};

  AppSettingsService(this._preferences);

  AppLocalePreference loadLocalePreference() {
    final rawValue = _preferences.getString(_localePreferenceKey);
    return AppLocalePreferenceX.fromStorage(rawValue);
  }

  Future<void> saveLocalePreference(AppLocalePreference preference) =>
      _serializePreferenceWrite(
        _localePreferenceKey,
        () => _requireSaved(
          _preferences.setString(_localePreferenceKey, preference.storageValue),
        ),
      );

  AppThemeMode loadThemeMode() {
    return AppThemeMode.fromStorage(_preferences.getString(_themeModeKey));
  }

  Future<void> saveThemeMode(AppThemeMode mode) => _serializePreferenceWrite(
    _themeModeKey,
    () =>
        _requireSaved(_preferences.setString(_themeModeKey, mode.storageValue)),
  );

  OnThisDayReminderSettings loadOnThisDayReminderSettings() {
    return OnThisDayReminderSettings(
      enabled: loadOnThisDayReminderPersistentState().desiredEnabled,
    );
  }

  Future<void> saveOnThisDayReminderSettings(
    OnThisDayReminderSettings settings,
  ) => setOnThisDayReminderPreference(settings.enabled);

  OnThisDayReminderEffectiveState loadOnThisDayReminderEffectiveState() {
    return loadOnThisDayReminderPersistentState().effectiveState;
  }

  Future<void> saveOnThisDayReminderEffectiveState(
    OnThisDayReminderEffectiveState state,
  ) => _serializeOnThisDayState(() async {
    final current = await _ensureOnThisDayReminderStateMigratedUnlocked();
    await _saveOnThisDayReminderPersistentStateUnlocked(
      current.copyWith(effectiveState: state),
    );
  });

  /// Performs the one-time upgrade from the former desired/effective pair.
  /// A legacy disabled preference is deliberately *not* assumed to have
  /// cancelled native schedules: it starts as `unknown + cancel` until the
  /// managed IDs are observed absent.
  Future<OnThisDayReminderPersistentState>
  ensureOnThisDayReminderStateMigrated() =>
      _serializeOnThisDayState(_ensureOnThisDayReminderStateMigratedUnlocked);

  Future<OnThisDayReminderPersistentState>
  _ensureOnThisDayReminderStateMigratedUnlocked() async {
    final stored = _loadOnThisDayReminderStateBlob();
    if (stored != null &&
        stored.migrationVersion >= _onThisDayStateMigrationVersion) {
      return stored;
    }
    final desired = _legacyOnThisDayDesiredEnabled();
    final migrated = OnThisDayReminderPersistentState(
      desiredEnabled: desired,
      effectiveState: OnThisDayReminderEffectiveState.unknown,
      pendingAction: desired
          ? OnThisDayReminderPendingAction.schedule
          : OnThisDayReminderPendingAction.cancel,
      operationRevision:
          _preferences.getInt(_onThisDayOperationRevisionKey) ?? 0,
      migrationVersion: _onThisDayStateMigrationVersion,
    );
    await _saveOnThisDayReminderPersistentStateUnlocked(migrated);
    return migrated;
  }

  OnThisDayReminderPersistentState loadOnThisDayReminderPersistentState() {
    final stored = _loadOnThisDayReminderStateBlob();
    if (stored != null) return stored;
    final migrated =
        (_preferences.getInt(_onThisDayMigrationVersionKey) ?? 0) >=
        _onThisDayStateMigrationVersion;
    final desired = _legacyOnThisDayDesiredEnabled();
    if (!migrated) {
      return OnThisDayReminderPersistentState(
        desiredEnabled: desired,
        effectiveState: OnThisDayReminderEffectiveState.unknown,
        pendingAction: desired
            ? OnThisDayReminderPendingAction.schedule
            : OnThisDayReminderPendingAction.cancel,
        operationRevision:
            _preferences.getInt(_onThisDayOperationRevisionKey) ?? 0,
        migrationVersion: 0,
      );
    }
    return OnThisDayReminderPersistentState(
      desiredEnabled: desired,
      effectiveState: OnThisDayReminderEffectiveState.values.firstWhere(
        (state) =>
            state.name == _preferences.getString(_onThisDayEffectiveStateKey),
        orElse: () => OnThisDayReminderEffectiveState.unknown,
      ),
      pendingAction: OnThisDayReminderPendingAction.values.firstWhere(
        (action) =>
            action.name == _preferences.getString(_onThisDayPendingActionKey),
        orElse: () => desired
            ? OnThisDayReminderPendingAction.schedule
            : OnThisDayReminderPendingAction.cancel,
      ),
      operationRevision:
          _preferences.getInt(_onThisDayOperationRevisionKey) ?? 0,
      migrationVersion: _preferences.getInt(_onThisDayMigrationVersionKey) ?? 0,
      lastAttemptAt: _dateFromMilliseconds(
        _preferences.getInt(_onThisDayLastAttemptAtKey),
      ),
    );
  }

  /// Stores a new user intent before native work starts.  Each choice gets a
  /// monotonically increasing revision so late native completion cannot
  /// overwrite a newer choice.
  Future<OnThisDayReminderPersistentState> setOnThisDayReminderPreference(
    bool enabled,
  ) => _serializeOnThisDayState(() async {
    final current = await _ensureOnThisDayReminderStateMigratedUnlocked();
    final next = current.copyWith(
      desiredEnabled: enabled,
      pendingAction: enabled
          ? OnThisDayReminderPendingAction.schedule
          : OnThisDayReminderPendingAction.cancel,
      operationRevision: current.operationRevision + 1,
    );
    await _saveOnThisDayReminderPersistentStateUnlocked(next);
    return next;
  });

  /// Publishes native reconciliation only when it still belongs to the same
  /// user operation. Returns false for stale native completions.
  Future<bool> publishOnThisDayNativeResult({
    required int expectedRevision,
    required OnThisDayReminderEffectiveState effectiveState,
    required OnThisDayReminderPendingAction pendingAction,
    DateTime? attemptedAt,
  }) => _serializeOnThisDayState(() async {
    final current = loadOnThisDayReminderPersistentState();
    if (current.operationRevision != expectedRevision) return false;
    await _saveOnThisDayReminderPersistentStateUnlocked(
      current.copyWith(
        effectiveState: effectiveState,
        pendingAction: pendingAction,
        lastAttemptAt: attemptedAt ?? DateTime.now(),
      ),
    );
    return true;
  });

  bool _legacyOnThisDayDesiredEnabled() {
    final explicit = _preferences.getBool(_onThisDayEnabledKey);
    return explicit ??
        (_preferences.getString(_onThisDayModeKey) != null &&
            _preferences.getString(_onThisDayModeKey) != 'off');
  }

  DateTime? _dateFromMilliseconds(int? value) =>
      value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);

  OnThisDayReminderPersistentState? _loadOnThisDayReminderStateBlob() {
    final raw = _preferences.getString(_onThisDayStateBlobKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final desired = decoded['desiredEnabled'];
      final effective = decoded['effectiveState'];
      final pending = decoded['pendingAction'];
      final revision = decoded['operationRevision'];
      final migrationVersion = decoded['migrationVersion'];
      if (desired is! bool ||
          effective is! String ||
          pending is! String ||
          revision is! int ||
          migrationVersion is! int) {
        return null;
      }
      return OnThisDayReminderPersistentState(
        desiredEnabled: desired,
        effectiveState: OnThisDayReminderEffectiveState.values.firstWhere(
          (state) => state.name == effective,
          orElse: () => OnThisDayReminderEffectiveState.unknown,
        ),
        pendingAction: OnThisDayReminderPendingAction.values.firstWhere(
          (action) => action.name == pending,
          orElse: () => desired
              ? OnThisDayReminderPendingAction.schedule
              : OnThisDayReminderPendingAction.cancel,
        ),
        operationRevision: revision,
        migrationVersion: migrationVersion,
        lastAttemptAt: _dateFromMilliseconds(decoded['lastAttemptAt'] as int?),
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> _saveOnThisDayReminderPersistentStateUnlocked(
    OnThisDayReminderPersistentState state,
  ) async {
    final saved = await _preferences.setString(
      _onThisDayStateBlobKey,
      jsonEncode(<String, Object?>{
        'desiredEnabled': state.desiredEnabled,
        'effectiveState': state.effectiveState.name,
        'pendingAction': state.pendingAction.name,
        'operationRevision': state.operationRevision,
        'migrationVersion': state.migrationVersion,
        'lastAttemptAt': state.lastAttemptAt?.millisecondsSinceEpoch,
      }),
    );
    if (!saved) {
      throw StateError('The reminder preference could not be saved.');
    }
    // The blob above is the single source of truth. Legacy keys remain only as
    // best-effort migration compatibility and can never tear the durable state.
    for (final compatibilityWrite in <Future<bool>>[
      _preferences.setBool(_onThisDayEnabledKey, state.desiredEnabled),
      _preferences.remove(_onThisDayEffectiveStateKey),
      _preferences.remove(_onThisDayPendingActionKey),
      _preferences.remove(_onThisDayOperationRevisionKey),
      _preferences.remove(_onThisDayMigrationVersionKey),
      _preferences.remove(_onThisDayLastAttemptAtKey),
      _preferences.remove(_onThisDayModeKey),
    ]) {
      try {
        await compatibilityWrite;
      } catch (_) {
        // The canonical state blob is already durable. Compatibility cleanup
        // must not turn a successful atomic save into a user-visible failure.
      }
    }
  }

  Future<T> _serializeOnThisDayState<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _onThisDayStateQueue = _onThisDayStateQueue.catchError((_) {}).then((
      _,
    ) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  /// Home uses this small, device-local reading history only to decide whether
  /// a book should introduce itself with its cover or with one of its pages.
  /// It is deliberately not part of a Travel Book project: opening a book is
  /// personal UI state, not an edit to content that should affect exports,
  /// sharing, backups, or another device.
  Set<String> loadOpenedTravelBookProjectIds() {
    final stored = _preferences.getStringList(_openedTravelBookProjectIdsKey);
    if (stored == null) return <String>{};
    return stored.map((id) => id.trim()).where((id) => id.isNotEmpty).toSet();
  }

  Future<void> saveOpenedTravelBookProjectIds(Set<String> ids) {
    // Keep the preference bounded even if someone creates and later removes a
    // very large number of books. IDs are only a presentation hint.
    final normalized = ids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .take(256)
        .toList(growable: false);
    return _serializePreferenceWrite(
      _openedTravelBookProjectIdsKey,
      () => _requireSaved(
        _preferences.setStringList(_openedTravelBookProjectIdsKey, normalized),
      ),
    );
  }

  NearbyMapDimensionPreference loadNearbyMapDimensionPreference() {
    switch (_preferences.getString(_nearbyMapDimensionKey)) {
      case '2d':
        return NearbyMapDimensionPreference.twoDimensional;
      case 'adaptive3d':
      default:
        return NearbyMapDimensionPreference.adaptive3d;
    }
  }

  Future<void> saveNearbyMapDimensionPreference(
    NearbyMapDimensionPreference preference,
  ) => _serializePreferenceWrite(
    _nearbyMapDimensionKey,
    () => _requireSaved(
      _preferences.setString(_nearbyMapDimensionKey, switch (preference) {
        NearbyMapDimensionPreference.adaptive3d => 'adaptive3d',
        NearbyMapDimensionPreference.twoDimensional => '2d',
      }),
    ),
  );

  Future<void> _serializePreferenceWrite(
    String key,
    Future<void> Function() write,
  ) {
    final previous = _preferenceWriteQueues[key] ?? Future<void>.value();
    final operation = previous
        .catchError((Object _, StackTrace _) {})
        .then((_) => write());
    // The caller still receives this operation's failure, while later writes
    // continue after it and preserve invocation order.
    _preferenceWriteQueues[key] = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }

  Future<void> _requireSaved(Future<bool> write) async {
    if (!await write) {
      throw StateError('The setting could not be persisted.');
    }
  }
}

class OnThisDayReminderSettings {
  static const scheduledHour = 9;
  static const scheduledMinute = 0;

  final bool enabled;

  const OnThisDayReminderSettings({this.enabled = false});

  OnThisDayReminderSettings copyWith({bool? enabled}) {
    return OnThisDayReminderSettings(enabled: enabled ?? this.enabled);
  }
}
