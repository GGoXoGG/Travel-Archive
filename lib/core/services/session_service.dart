import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../map_engine/scene/map_scene.dart';
import '../map_engine/scene/map_scene_restoration.dart';
import 'provider_log_sanitizer.dart';

const Object _sessionFieldUnchanged = Object();

/// Represents a snapshot of the user's app session state.
class AppSession {
  final String lastActiveTab; // home/globe/memories/nearby
  final String? lastCountryId;
  final String? lastPlaceId;
  final double? lastMapLat;
  final double? lastMapLon;
  final double? lastMapZoom;
  final String? lastOpenedMemoryId;
  final bool hasDraftMemory;
  final int updatedAt; // epoch ms

  const AppSession({
    this.lastActiveTab = 'home',
    this.lastCountryId,
    this.lastPlaceId,
    this.lastMapLat,
    this.lastMapLon,
    this.lastMapZoom,
    this.lastOpenedMemoryId,
    this.hasDraftMemory = false,
    required this.updatedAt,
  });

  /// Check if this session is still valid (within 30-day TTL)
  bool get isValid => isValidAt(DateTime.now());

  /// Checks the TTL against the caller's clock. SessionService uses this so
  /// startup validation and deterministic tests share the same time source.
  bool isValidAt(DateTime now) {
    const ttlMs = 30 * 24 * 60 * 60 * 1000; // 30 days
    return (now.millisecondsSinceEpoch - updatedAt) < ttlMs;
  }

  /// Check if map coordinates are valid for restore
  bool get hasValidMapPosition {
    if (lastMapLat == null || lastMapLon == null) return false;
    return lastMapLat! >= -90 &&
        lastMapLat! <= 90 &&
        lastMapLon! >= -180 &&
        lastMapLon! <= 180;
  }

  /// Copy with explicit nullable-field semantics. Passing `null` clears a
  /// field; omitting it keeps the previous value.
  AppSession copyWith({
    String? lastActiveTab,
    Object? lastCountryId = _sessionFieldUnchanged,
    Object? lastPlaceId = _sessionFieldUnchanged,
    Object? lastMapLat = _sessionFieldUnchanged,
    Object? lastMapLon = _sessionFieldUnchanged,
    Object? lastMapZoom = _sessionFieldUnchanged,
    Object? lastOpenedMemoryId = _sessionFieldUnchanged,
    bool? hasDraftMemory,
    int? updatedAt,
  }) {
    return AppSession(
      lastActiveTab: lastActiveTab ?? this.lastActiveTab,
      lastCountryId: identical(lastCountryId, _sessionFieldUnchanged)
          ? this.lastCountryId
          : lastCountryId as String?,
      lastPlaceId: identical(lastPlaceId, _sessionFieldUnchanged)
          ? this.lastPlaceId
          : lastPlaceId as String?,
      lastMapLat: identical(lastMapLat, _sessionFieldUnchanged)
          ? this.lastMapLat
          : lastMapLat as double?,
      lastMapLon: identical(lastMapLon, _sessionFieldUnchanged)
          ? this.lastMapLon
          : lastMapLon as double?,
      lastMapZoom: identical(lastMapZoom, _sessionFieldUnchanged)
          ? this.lastMapZoom
          : lastMapZoom as double?,
      lastOpenedMemoryId: identical(lastOpenedMemoryId, _sessionFieldUnchanged)
          ? this.lastOpenedMemoryId
          : lastOpenedMemoryId as String?,
      hasDraftMemory: hasDraftMemory ?? this.hasDraftMemory,
      updatedAt: updatedAt ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'schemaVersion': 2,
    'lastActiveTab': lastActiveTab,
    'lastCountryId': lastCountryId,
    'lastPlaceId': lastPlaceId,
    'lastMapLat': lastMapLat,
    'lastMapLon': lastMapLon,
    'lastMapZoom': lastMapZoom,
    'lastOpenedMemoryId': lastOpenedMemoryId,
    'hasDraftMemory': hasDraftMemory,
    'updatedAt': updatedAt,
  };

  static AppSession? fromJson(Object? value) {
    if (value is! Map) return null;
    final json = Map<String, Object?>.from(value);
    final version = json['schemaVersion'];
    final updatedAt = json['updatedAt'];
    final activeTab = json['lastActiveTab'];
    if (version != 2 || updatedAt is! int || activeTab is! String) return null;
    double? readDouble(String key) {
      final raw = json[key];
      return switch (raw) {
        double value => value,
        int value => value.toDouble(),
        _ => null,
      };
    }

    return AppSession(
      lastActiveTab: activeTab,
      lastCountryId: json['lastCountryId'] as String?,
      lastPlaceId: json['lastPlaceId'] as String?,
      lastMapLat: readDouble('lastMapLat'),
      lastMapLon: readDouble('lastMapLon'),
      lastMapZoom: readDouble('lastMapZoom'),
      lastOpenedMemoryId: json['lastOpenedMemoryId'] as String?,
      hasDraftMemory: json['hasDraftMemory'] as bool? ?? false,
      updatedAt: updatedAt,
    );
  }
}

class AppMapCameraPosition {
  final double lat;
  final double lon;
  final double zoom;

  const AppMapCameraPosition({
    required this.lat,
    required this.lon,
    required this.zoom,
  });

  bool get isValid =>
      lat.isFinite &&
      lon.isFinite &&
      zoom.isFinite &&
      lat >= -90 &&
      lat <= 90 &&
      lon >= -180 &&
      lon <= 180;
}

/// Manages app session persistence via SharedPreferences.
///
/// Rules:
/// - Save throttling: max 1 write per 2 seconds
/// - Session TTL: 30 days (stale sessions are ignored)
/// - updatedAt is required for session validity
class SessionService {
  final SharedPreferences _prefs;
  final DateTime Function() _now;
  final Duration restoreCacheWindow;
  final Duration validationCacheWindow;

  // Keep high-frequency camera snapshots isolated from broader session writes.
  int _lastSaveTime = 0;
  final Map<String, int> _lastMapSaveTimes = <String, int>{};
  static const _throttleMs = 2000; // 2 seconds

  // Prefix for all session keys. The versioned envelope is authoritative;
  // legacy keys are maintained only for backward compatibility.
  static const _prefix = 'session_';
  static const _envelopeKey = '${_prefix}envelopeV2';

  Future<AppSession?>? _restoreSessionInFlight;
  Future<void>? _validateSessionInFlight;
  AppSession? _restoreSessionCache;
  DateTime? _restoreSessionCacheAt;
  var _hasRestoreSessionCache = false;
  DateTime? _lastValidationCompletedAt;
  Future<void> _sessionWriteQueue = Future<void>.value();
  Future<void> _mapWriteQueue = Future<void>.value();

  SessionService(
    this._prefs, {
    DateTime Function()? now,
    this.restoreCacheWindow = const Duration(seconds: 10),
    this.validationCacheWindow = const Duration(seconds: 10),
  }) : _now = now ?? DateTime.now;

  /// Save one versioned session snapshot. Nullable values are authoritative
  /// and therefore remove stale legacy keys instead of resurrecting them.
  Future<void> saveSession(AppSession session, {bool force = false}) async {
    final now = _nowMs();
    if (!force && (now - _lastSaveTime) < _throttleMs) return;
    _lastSaveTime = now;
    final savedSession = session.copyWith(updatedAt: now);

    try {
      await _enqueueSessionWrite(() => _persistSessionSnapshot(savedSession));
      _cacheRestoreSession(savedSession);
      _lastValidationCompletedAt = null;
      PrivacyDiagnostics.event('session_saved');
    } catch (_) {
      PrivacyDiagnostics.event('session_save_failed');
    }
  }

  /// Restore session from SharedPreferences.
  /// Returns null if no session or session expired (30-day TTL).
  Future<AppSession?> restoreSession() {
    final existing = _restoreSessionInFlight;
    if (existing != null) return existing;
    if (_hasFreshRestoreSessionCache) {
      return Future<AppSession?>.value(_restoreSessionCache);
    }

    late final Future<AppSession?> tracked;
    tracked = _restoreSession()
        .then((session) {
          _cacheRestoreSession(session);
          return session;
        })
        .whenComplete(() {
          if (identical(_restoreSessionInFlight, tracked)) {
            _restoreSessionInFlight = null;
          }
        });
    _restoreSessionInFlight = tracked;
    return tracked;
  }

  Future<AppSession?> _restoreSession() async {
    try {
      final session = _readEnvelopeSession() ?? _readLegacySession();
      if (session == null) return null;
      if (!session.isValidAt(_now())) {
        PrivacyDiagnostics.event('session_expired');
        await clearSession();
        return null;
      }
      PrivacyDiagnostics.event('session_restored');
      return session;
    } catch (_) {
      PrivacyDiagnostics.event('session_restore_failed');
      return null;
    }
  }

  /// Update a single field without full session save.
  /// Still throttled.
  Future<void> updateTab(String tab, {bool force = false}) async {
    final now = _nowMs();
    if (!force && (now - _lastSaveTime) < _throttleMs) return;
    _lastSaveTime = now;
    await _mutateSession(
      (session) => session.copyWith(lastActiveTab: tab, updatedAt: now),
    );
  }

  Future<void> updateMapPosition(
    double lat,
    double lon,
    double zoom, {
    String? mapKey,
    bool force = false,
  }) async {
    final normalizedMapKey = _normalizedMapWriteKey(mapKey);
    final now = _nowMs();
    final lastSave = _lastMapSaveTimes[normalizedMapKey] ?? 0;
    if (!force && (now - lastSave) < _throttleMs) return;
    _lastMapSaveTimes[normalizedMapKey] = now;

    await _enqueueMapWrite(() async {
      await _prefs.setDouble('${_prefix}lastMapLat', lat);
      await _prefs.setDouble('${_prefix}lastMapLon', lon);
      await _prefs.setDouble('${_prefix}lastMapZoom', zoom);
      if (mapKey != null && mapKey.trim().isNotEmpty) {
        final key = _mapCameraKey(mapKey);
        await _prefs.setDouble('${key}lat', lat);
        await _prefs.setDouble('${key}lon', lon);
        await _prefs.setDouble('${key}zoom', zoom);
      }
      await _mutateSession(
        (session) => session.copyWith(
          lastMapLat: lat,
          lastMapLon: lon,
          lastMapZoom: zoom,
          updatedAt: now,
        ),
      );
    });
  }

  AppMapCameraPosition? restoreMapPositionFor(String mapKey) {
    final key = _mapCameraKey(mapKey);
    final lat = _prefs.getDouble('${key}lat');
    final lon = _prefs.getDouble('${key}lon');
    final zoom = _prefs.getDouble('${key}zoom');
    if (lat == null || lon == null || zoom == null) return null;
    final position = AppMapCameraPosition(lat: lat, lon: lon, zoom: zoom);
    return position.isValid ? position : null;
  }

  /// Persists the complete scene contract independently for each map surface.
  /// Existing center/zoom keys are also updated for backward compatibility.
  Future<void> updateMapScene(
    String mapKey,
    MapSceneRestorationSnapshot snapshot, {
    bool force = false,
  }) async {
    final normalizedKey = mapKey.trim();
    if (normalizedKey.isEmpty) return;
    final now = _nowMs();
    final lastSave = _lastMapSaveTimes[normalizedKey] ?? 0;
    if (!force && (now - lastSave) < _throttleMs) return;
    _lastMapSaveTimes[normalizedKey] = now;

    await _enqueueMapWrite(() async {
      final key = _mapCameraKey(normalizedKey);
      final camera = snapshot.camera;
      await _prefs.setString('${key}scene', jsonEncode(snapshot.toJson()));
      await _prefs.setDouble('${key}lat', camera.center.latitude);
      await _prefs.setDouble('${key}lon', camera.center.longitude);
      await _prefs.setDouble('${key}zoom', camera.zoom);
      await _mutateSession((session) => session.copyWith(updatedAt: now));
    });
  }

  MapSceneRestorationSnapshot? restoreMapSceneFor(
    String mapKey, {
    required MapSceneKind fallbackScene,
  }) {
    final normalizedKey = mapKey.trim();
    if (normalizedKey.isEmpty) return null;
    final key = _mapCameraKey(normalizedKey);
    final encoded = _prefs.getString('${key}scene');
    if (encoded != null && encoded.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(encoded);
        if (decoded is Map) {
          final snapshot = MapSceneRestorationSnapshot.fromJson(
            Map<String, dynamic>.from(decoded),
            fallbackScene: fallbackScene,
            now: _now().toUtc(),
          );
          if (!snapshot.isStale(_now())) return snapshot;
        }
      } catch (_) {
        // Fall through to the legacy center/zoom payload.
      }
    }

    final legacy = restoreMapPositionFor(normalizedKey);
    if (legacy == null) return null;
    return MapSceneRestorationSnapshot.fromJson(
      <String, dynamic>{
        'schemaVersion': 1,
        'scene': fallbackScene.name,
        'lat': legacy.lat,
        'lon': legacy.lon,
        'zoom': legacy.zoom,
        'timestamp': _now().toUtc().toIso8601String(),
      },
      fallbackScene: fallbackScene,
      now: _now().toUtc(),
    );
  }

  Future<void> updateLocation({
    required String countryId,
    required String placeId,
  }) {
    final now = _nowMs();
    return _mutateSession(
      (session) => session.copyWith(
        lastCountryId: countryId,
        lastPlaceId: placeId,
        updatedAt: now,
      ),
    );
  }

  Future<void> updateLastCountry(String countryId) {
    final now = _nowMs();
    return _mutateSession(
      (session) => session.copyWith(lastCountryId: countryId, updatedAt: now),
    );
  }

  Future<void> updateLastPlace(String placeId) {
    final now = _nowMs();
    return _mutateSession(
      (session) => session.copyWith(lastPlaceId: placeId, updatedAt: now),
    );
  }

  String _mapCameraKey(String mapKey) {
    return '${_prefix}mapCamera_${Uri.encodeComponent(mapKey)}_';
  }

  Future<void> updateDraftMemoryFlag(bool hasDraft) {
    final now = _nowMs();
    return _mutateSession(
      (session) => session.copyWith(hasDraftMemory: hasDraft, updatedAt: now),
    );
  }

  /// Clear invalid session fields (e.g. deleted place/country).
  Future<void> clearField(String field) {
    final now = _nowMs();
    return _mutateSession((session) {
      return switch (field) {
        'lastCountryId' => session.copyWith(
          lastCountryId: null,
          updatedAt: now,
        ),
        'lastPlaceId' => session.copyWith(lastPlaceId: null, updatedAt: now),
        'lastMapLat' => session.copyWith(lastMapLat: null, updatedAt: now),
        'lastMapLon' => session.copyWith(lastMapLon: null, updatedAt: now),
        'lastMapZoom' => session.copyWith(lastMapZoom: null, updatedAt: now),
        'lastOpenedMemoryId' => session.copyWith(
          lastOpenedMemoryId: null,
          updatedAt: now,
        ),
        _ => session.copyWith(updatedAt: now),
      };
    });
  }

  /// Clear all session data after all earlier session writes have drained.
  Future<void> clearSession() async {
    await _enqueueSessionWrite(() async {
      final keys = _prefs.getKeys().where((key) => key.startsWith(_prefix));
      for (final key in keys.toList(growable: false)) {
        await _prefs.remove(key);
      }
    });
    _clearSessionCaches();
    PrivacyDiagnostics.event('session_cleared');
  }

  /// Check that the saved session still refers to existing rows.
  /// Auto-clears invalid fields silently. NO crash allowed.
  Future<void> validateSession(AppDatabase db) {
    final existing = _validateSessionInFlight;
    if (existing != null) return existing;
    if (_hasFreshValidation) return Future<void>.value();

    late final Future<void> tracked;
    tracked = _validateSession(db)
        .then((success) {
          if (success) _lastValidationCompletedAt = _now();
        })
        .whenComplete(() {
          if (identical(_validateSessionInFlight, tracked)) {
            _validateSessionInFlight = null;
          }
        });
    _validateSessionInFlight = tracked;
    return tracked;
  }

  Future<bool> _validateSession(AppDatabase db) async {
    try {
      var clearedSessionField = false;

      // Geographic ids live in the immutable VNext package, not AppDatabase.
      // Session restoration therefore treats those ids as opaque here; the
      // destination/country providers validate them against the active geo
      // generation when the target screen is actually restored. This keeps
      // clean startup free of obsolete user-DB reference-table probes.
      final lat = _prefs.getDouble('${_prefix}lastMapLat');
      final lon = _prefs.getDouble('${_prefix}lastMapLon');
      if (lat != null && lon != null) {
        if (lat < -90 || lat > 90 || lon < -180 || lon > 180) {
          await clearField('lastMapLat');
          await clearField('lastMapLon');
          await clearField('lastMapZoom');
          clearedSessionField = true;
          PrivacyDiagnostics.event('session_invalid_coordinates_cleared');
        }
      }

      if (clearedSessionField) _clearRestoreSessionCache();
      PrivacyDiagnostics.event('session_validation_completed');
      return true;
    } catch (_) {
      PrivacyDiagnostics.event('session_validation_failed');
      return false;
    }
  }

  Future<void> _mutateSession(AppSession Function(AppSession current) update) {
    return _enqueueSessionWrite(() async {
      final current =
          _readEnvelopeSession() ??
          _readLegacySession() ??
          AppSession(updatedAt: _nowMs());
      final next = update(current);
      await _persistSessionSnapshot(next);
      _cacheRestoreSession(next);
      _lastValidationCompletedAt = null;
    });
  }

  Future<void> _enqueueSessionWrite(Future<void> Function() write) {
    final operation = _sessionWriteQueue.then((_) => write());
    _sessionWriteQueue = operation.catchError((Object _, StackTrace _) {
      PrivacyDiagnostics.event('session_write_failed');
    });
    return operation;
  }

  Future<void> _enqueueMapWrite(Future<void> Function() write) {
    final operation = _mapWriteQueue.then((_) => write());
    _mapWriteQueue = operation.catchError((Object _, StackTrace _) {
      PrivacyDiagnostics.event('session_map_write_failed');
    });
    return operation;
  }

  String _normalizedMapWriteKey(String? mapKey) {
    final normalized = mapKey?.trim();
    return normalized == null || normalized.isEmpty ? '__legacy__' : normalized;
  }

  AppSession? _readEnvelopeSession() {
    final encoded = _prefs.getString(_envelopeKey);
    if (encoded == null || encoded.trim().isEmpty) return null;
    try {
      return AppSession.fromJson(jsonDecode(encoded));
    } catch (_) {
      PrivacyDiagnostics.event('session_envelope_invalid');
      return null;
    }
  }

  AppSession? _readLegacySession() {
    final updatedAt = _prefs.getInt('${_prefix}updatedAt');
    if (updatedAt == null) return null;
    return AppSession(
      lastActiveTab: _prefs.getString('${_prefix}lastActiveTab') ?? 'home',
      lastCountryId: _prefs.getString('${_prefix}lastCountryId'),
      lastPlaceId: _prefs.getString('${_prefix}lastPlaceId'),
      lastMapLat: _prefs.getDouble('${_prefix}lastMapLat'),
      lastMapLon: _prefs.getDouble('${_prefix}lastMapLon'),
      lastMapZoom: _prefs.getDouble('${_prefix}lastMapZoom'),
      lastOpenedMemoryId: _prefs.getString('${_prefix}lastOpenedMemoryId'),
      hasDraftMemory: _prefs.getBool('${_prefix}hasDraftMemory') ?? false,
      updatedAt: updatedAt,
    );
  }

  Future<void> _persistSessionSnapshot(AppSession session) async {
    // One SharedPreferences value is the authoritative commit point. A process
    // interruption can therefore reveal either the old complete snapshot or
    // the new complete snapshot, never a mixture of both.
    await _prefs.setString(_envelopeKey, jsonEncode(session.toJson()));
    await _prefs.setString('${_prefix}lastActiveTab', session.lastActiveTab);
    await _prefs.setInt('${_prefix}updatedAt', session.updatedAt);
    await _prefs.setBool('${_prefix}hasDraftMemory', session.hasDraftMemory);
    await _setOrRemoveString('${_prefix}lastCountryId', session.lastCountryId);
    await _setOrRemoveString('${_prefix}lastPlaceId', session.lastPlaceId);
    await _setOrRemoveDouble('${_prefix}lastMapLat', session.lastMapLat);
    await _setOrRemoveDouble('${_prefix}lastMapLon', session.lastMapLon);
    await _setOrRemoveDouble('${_prefix}lastMapZoom', session.lastMapZoom);
    await _setOrRemoveString(
      '${_prefix}lastOpenedMemoryId',
      session.lastOpenedMemoryId,
    );
  }

  Future<void> _setOrRemoveString(String key, String? value) async {
    if (value == null) {
      await _prefs.remove(key);
    } else {
      await _prefs.setString(key, value);
    }
  }

  Future<void> _setOrRemoveDouble(String key, double? value) async {
    if (value == null) {
      await _prefs.remove(key);
    } else {
      await _prefs.setDouble(key, value);
    }
  }

  int _nowMs() => _now().millisecondsSinceEpoch;

  bool get _hasFreshRestoreSessionCache {
    if (!_hasRestoreSessionCache) return false;
    final cachedAt = _restoreSessionCacheAt;
    if (cachedAt == null) return false;
    return _now().difference(cachedAt) < restoreCacheWindow;
  }

  bool get _hasFreshValidation {
    final completedAt = _lastValidationCompletedAt;
    if (completedAt == null) return false;
    return _now().difference(completedAt) < validationCacheWindow;
  }

  void _cacheRestoreSession(AppSession? session) {
    if (session == null) {
      _clearRestoreSessionCache();
      return;
    }
    _restoreSessionCache = session;
    _restoreSessionCacheAt = _now();
    _hasRestoreSessionCache = true;
  }

  void _clearRestoreSessionCache() {
    _restoreSessionCache = null;
    _restoreSessionCacheAt = null;
    _hasRestoreSessionCache = false;
  }

  void _clearSessionCaches() {
    _clearRestoreSessionCache();
    _lastValidationCompletedAt = null;
  }
}
