class MapEngineStableHash {
  static const int _fnvOffset = 0xcbf29ce484222325;
  static const int _fnvPrime = 0x100000001b3;
  static const int _mask64 = 0xffffffffffffffff;

  static String hashString(String input) {
    var hash = _fnvOffset;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * _fnvPrime) & _mask64;
    }
    return hash.toRadixString(16).padLeft(16, '0');
  }

  static String hashStringList(Iterable<String> values, {bool sort = true}) {
    final stableValues = values.toList(growable: false);
    if (sort) stableValues.sort();
    return hashString(stableValues.join('\u{1f}'));
  }

  // POI source payload equivalence is ordered because the GeoJSON feature list
  // sent to MapLibre is ordered.
  static String hashPoiFeatureKeys(Iterable<String> values) {
    return hashStringList(values, sort: false);
  }

  /// Ordered incremental FNV hash for large map payload signatures. Unlike
  /// [hashStringList], this does not allocate one joined mega-string.
  static String hashOrderedParts(Iterable<String> values) {
    final accumulator = MapEngineStableHashAccumulator();
    for (final value in values) {
      accumulator.add(value);
    }
    return accumulator.finish();
  }

  static String hashSelectedPoiId(String? id) {
    return hashString(id?.trim() ?? '<none>');
  }

  static String hashStatusMap(Map<String, String?> values) {
    final keys = values.keys.toList(growable: false)..sort();
    return hashString(
      keys.map((key) => '$key=${values[key]?.trim() ?? ''}').join('\u{1e}'),
    );
  }
}

/// Small reusable sink for hot-path semantic signatures. It keeps only the
/// running 64-bit FNV state, so callers can fingerprint map features without
/// building a parallel String list or a second serialized GeoJSON payload.
class MapEngineStableHashAccumulator {
  var _hash = MapEngineStableHash._fnvOffset;

  void add(String value) {
    for (final unit in value.codeUnits) {
      _hash ^= unit;
      _hash =
          (_hash * MapEngineStableHash._fnvPrime) & MapEngineStableHash._mask64;
    }
    _hash ^= 0x1f;
    _hash =
        (_hash * MapEngineStableHash._fnvPrime) & MapEngineStableHash._mask64;
  }

  String finish() => _hash.toRadixString(16).padLeft(16, '0');
}

class MapEngineDiffResult {
  final bool changed;
  final String reason;
  final String? oldHash;
  final String? newHash;

  const MapEngineDiffResult({
    required this.changed,
    required this.reason,
    this.oldHash,
    this.newHash,
  });
}

class MapEngineUpdateGate {
  String? _poiSourceKey;
  String? _selectedKey;
  String? _statusKey;
  String? _cameraPolicyKey;
  int _styleGeneration = 0;

  int get styleGeneration => _styleGeneration;

  MapEngineDiffResult evaluatePoiSource({
    required int styleGeneration,
    required String sourceId,
    required String payloadHash,
  }) {
    final key = _sourceKey(styleGeneration, sourceId, payloadHash);
    return _evaluate(
      previous: _poiSourceKey,
      next: key,
      sameReason: 'same-poi-source-hash',
      changedReason: 'poi-source-hash-changed',
    );
  }

  MapEngineDiffResult shouldUpdatePoiSource({
    required int styleGeneration,
    required String sourceId,
    required String payloadHash,
  }) {
    final result = evaluatePoiSource(
      styleGeneration: styleGeneration,
      sourceId: sourceId,
      payloadHash: payloadHash,
    );
    if (result.changed) _poiSourceKey = result.newHash;
    return result;
  }

  void markPoiSourceApplied({
    required int styleGeneration,
    required String sourceId,
    required String payloadHash,
  }) {
    _poiSourceKey = _sourceKey(styleGeneration, sourceId, payloadHash);
  }

  MapEngineDiffResult evaluateSelected({
    required int styleGeneration,
    required String selectedHash,
  }) {
    final key = _targetKey(styleGeneration, 'selected', selectedHash);
    return _evaluate(
      previous: _selectedKey,
      next: key,
      sameReason: 'same-selected-id',
      changedReason: 'selected-id-changed',
    );
  }

  MapEngineDiffResult shouldUpdateSelected({
    required int styleGeneration,
    required String selectedHash,
  }) {
    final result = evaluateSelected(
      styleGeneration: styleGeneration,
      selectedHash: selectedHash,
    );
    if (result.changed) _selectedKey = result.newHash;
    return result;
  }

  void markSelectedApplied({
    required int styleGeneration,
    required String selectedHash,
  }) {
    _selectedKey = _targetKey(styleGeneration, 'selected', selectedHash);
  }

  MapEngineDiffResult evaluateStatus({
    required int styleGeneration,
    required String statusHash,
  }) {
    final key = _targetKey(styleGeneration, 'status', statusHash);
    return _evaluate(
      previous: _statusKey,
      next: key,
      sameReason: 'same-status-hash',
      changedReason: 'status-hash-changed',
    );
  }

  MapEngineDiffResult shouldUpdateStatus({
    required int styleGeneration,
    required String statusHash,
  }) {
    final result = evaluateStatus(
      styleGeneration: styleGeneration,
      statusHash: statusHash,
    );
    if (result.changed) _statusKey = result.newHash;
    return result;
  }

  void markStatusApplied({
    required int styleGeneration,
    required String statusHash,
  }) {
    _statusKey = _targetKey(styleGeneration, 'status', statusHash);
  }

  MapEngineDiffResult shouldUpdateCameraPolicy(String policyHash) {
    final result = _evaluate(
      previous: _cameraPolicyKey,
      next: policyHash,
      sameReason: 'same-camera-policy-hash',
      changedReason: 'camera-policy-hash-changed',
    );
    if (result.changed) _cameraPolicyKey = result.newHash;
    return result;
  }

  void resetForStyleGeneration(int generation) {
    if (_styleGeneration == generation) return;
    _styleGeneration = generation;
    _poiSourceKey = null;
    _selectedKey = null;
    _statusKey = null;
    _cameraPolicyKey = null;
  }

  void resetAll() {
    _styleGeneration = 0;
    _poiSourceKey = null;
    _selectedKey = null;
    _statusKey = null;
    _cameraPolicyKey = null;
  }

  static MapEngineDiffResult _evaluate({
    required String? previous,
    required String next,
    required String sameReason,
    required String changedReason,
  }) {
    if (previous == next) {
      return MapEngineDiffResult(
        changed: false,
        reason: sameReason,
        oldHash: previous,
        newHash: next,
      );
    }
    return MapEngineDiffResult(
      changed: true,
      reason: changedReason,
      oldHash: previous,
      newHash: next,
    );
  }

  static String _sourceKey(int styleGeneration, String sourceId, String hash) {
    return '$styleGeneration|$sourceId|$hash';
  }

  static String _targetKey(int styleGeneration, String target, String hash) {
    return '$styleGeneration|$target|$hash';
  }
}
