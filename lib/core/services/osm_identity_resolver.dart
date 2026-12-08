enum OsmElementType { node, way, relation }

enum OsmIdentitySource { explicit, tileFeatureDecoded }

class OsmIdentity {
  final OsmElementType osmType;
  final int osmId;
  final OsmIdentitySource source;

  const OsmIdentity({
    required this.osmType,
    required this.osmId,
    required this.source,
  });

  String get persistentOsmKey {
    final prefix = switch (osmType) {
      OsmElementType.node => 'N',
      OsmElementType.way => 'W',
      OsmElementType.relation => 'R',
    };
    return '$prefix$osmId';
  }

  bool get isBuildingHighlightEligible =>
      osmType == OsmElementType.way || osmType == OsmElementType.relation;

  @override
  bool operator ==(Object other) =>
      other is OsmIdentity &&
      other.osmType == osmType &&
      other.osmId == osmId &&
      other.source == source;

  @override
  int get hashCode => Object.hash(osmType, osmId, source);
}

class OpenFreeMapFeatureIdCodec {
  const OpenFreeMapFeatureIdCodec._();

  static int? encode(OsmIdentity identity) {
    if (identity.osmId <= 0) return null;
    final suffix = switch (identity.osmType) {
      OsmElementType.node => 1,
      OsmElementType.way => 2,
      OsmElementType.relation => 3,
    };
    return identity.osmId * 10 + suffix;
  }

  static OsmIdentity? decodeFeatureId(
    Object? featureId, {
    OsmIdentitySource source = OsmIdentitySource.tileFeatureDecoded,
  }) {
    final encoded = _parseIntegerFeatureId(featureId);
    if (encoded == null || encoded <= 10) return null;
    final suffix = encoded % 10;
    final osmId = (encoded - suffix) ~/ 10;
    if (osmId <= 0) return null;
    final type = switch (suffix) {
      1 => OsmElementType.node,
      2 => OsmElementType.way,
      3 => OsmElementType.relation,
      _ => null,
    };
    return type == null
        ? null
        : OsmIdentity(osmType: type, osmId: osmId, source: source);
  }

  static int? _parseIntegerFeatureId(Object? featureId) {
    if (featureId is int) return featureId;
    if (featureId is String && RegExp(r'^[1-9][0-9]*$').hasMatch(featureId)) {
      return int.tryParse(featureId);
    }
    return null;
  }
}

class OpenFreeMapLayerIdentityResult {
  final String layerId;
  final OsmIdentity? identity;
  final bool matchingEnabled;
  final String? note;

  const OpenFreeMapLayerIdentityResult._({
    required this.layerId,
    required this.identity,
    required this.matchingEnabled,
    required this.note,
  });

  const OpenFreeMapLayerIdentityResult.matched({
    required String layerId,
    required OsmIdentity identity,
  }) : this._(
         layerId: layerId,
         identity: identity,
         matchingEnabled: true,
         note: null,
       );

  const OpenFreeMapLayerIdentityResult.passWithNotes({
    required String layerId,
    required String note,
  }) : this._(
         layerId: layerId,
         identity: null,
         matchingEnabled: false,
         note: note,
       );

  bool get passWithNotes => note != null;
}

class OpenFreeMapFeatureIdentityGuard {
  final Set<String> _disabledLayers = <String>{};
  final Map<String, String> _notesByLayer = <String, String>{};

  bool canMatchLayer(String layerId) => !_disabledLayers.contains(layerId);
  Map<String, String> get notesByLayer => Map.unmodifiable(_notesByLayer);

  OpenFreeMapLayerIdentityResult decodeForLayer({
    required String layerId,
    required Object? featureId,
  }) {
    final normalizedLayerId = layerId.trim();
    if (normalizedLayerId.isEmpty) {
      return const OpenFreeMapLayerIdentityResult.passWithNotes(
        layerId: '',
        note: 'PASS WITH NOTES: empty layer id cannot be identity matched.',
      );
    }
    if (_disabledLayers.contains(normalizedLayerId)) {
      return OpenFreeMapLayerIdentityResult.passWithNotes(
        layerId: normalizedLayerId,
        note:
            _notesByLayer[normalizedLayerId] ??
            'PASS WITH NOTES: identity matching is disabled for this layer.',
      );
    }
    final identity = OpenFreeMapFeatureIdCodec.decodeFeatureId(featureId);
    if (identity == null) {
      final note =
          'PASS WITH NOTES: disabled identity matching for layer '
          '$normalizedLayerId because feature id "$featureId" could not be '
          'safely decoded.';
      _disabledLayers.add(normalizedLayerId);
      _notesByLayer[normalizedLayerId] = note;
      return OpenFreeMapLayerIdentityResult.passWithNotes(
        layerId: normalizedLayerId,
        note: note,
      );
    }
    return OpenFreeMapLayerIdentityResult.matched(
      layerId: normalizedLayerId,
      identity: identity,
    );
  }
}

class TapToAddOsmIdentityContext {
  final OsmIdentity? identity;

  const TapToAddOsmIdentityContext._(this.identity);
  static const none = TapToAddOsmIdentityContext._(null);

  factory TapToAddOsmIdentityContext.fromTappedFeature(OsmIdentity? identity) {
    final persistentValue = OsmIdentityResolver.persistentKeyForTileIdentity(
      identity,
    );
    return persistentValue == null
        ? none
        : TapToAddOsmIdentityContext._(identity);
  }

  TapToAddOsmIdentityContext clearForManualCoordinateChange() => none;
}

/// Pure identity helper retained by the map layer.
///
/// VNext reference identities stay in the geographic package; user POIs store
/// explicit OSM type/id fields when a native map feature provides them.
class OsmIdentityResolver {
  const OsmIdentityResolver();

  static OsmIdentity? identityFromExplicitFields({
    required String? osmType,
    required int? osmId,
    OsmIdentitySource source = OsmIdentitySource.explicit,
  }) {
    if (osmId == null || osmId <= 0) return null;
    final parsedType = parseOsmElementType(osmType);
    return parsedType == null
        ? null
        : OsmIdentity(osmType: parsedType, osmId: osmId, source: source);
  }

  static OsmElementType? parseOsmElementType(String? value) =>
      switch (value?.trim().toLowerCase()) {
        'node' || 'n' => OsmElementType.node,
        'way' || 'w' => OsmElementType.way,
        'relation' || 'r' => OsmElementType.relation,
        _ => null,
      };

  static String? persistentKeyForTileIdentity(OsmIdentity? identity) {
    if (identity == null ||
        identity.source != OsmIdentitySource.tileFeatureDecoded ||
        identity.osmId <= 0) {
      return null;
    }
    return identity.persistentOsmKey;
  }

  static bool isBuildingHighlightEligible(OsmIdentity? identity) =>
      identity?.isBuildingHighlightEligible ?? false;
}
