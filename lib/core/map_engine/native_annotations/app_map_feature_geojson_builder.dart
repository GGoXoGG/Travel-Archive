import 'app_map_feature.dart';

const int appMapNativeAnnotationDefaultLimit = 160;
const String appMapNativePoiAppIdPrefix = 'poi:';

String? nativePoiDomainIdFromAppId(Object? rawAppId) {
  if (rawAppId is! String) return null;
  final appId = rawAppId.trim();
  if (!appId.startsWith(appMapNativePoiAppIdPrefix)) return null;
  final domainId = appId.substring(appMapNativePoiAppIdPrefix.length).trim();
  return domainId.isEmpty ? null : domainId;
}

class AppMapRenderedFeatureIdentity {
  final String appId;
  final String kind;
  final String? domainId;

  const AppMapRenderedFeatureIdentity({
    required this.appId,
    required this.kind,
    this.domainId,
  });
}

abstract final class AppMapFeatureGeoJsonBuilder {
  static Map<String, dynamic> buildFeatureCollection(
    Iterable<AppMapFeature> features, {
    int limit = appMapNativeAnnotationDefaultLimit,
  }) {
    return <String, dynamic>{
      'type': 'FeatureCollection',
      'features': <Map<String, dynamic>>[
        for (final feature in semanticFeatures(features, limit: limit))
          _featureJson(feature),
      ],
    };
  }

  static List<AppMapFeature> semanticFeatures(
    Iterable<AppMapFeature> features, {
    int limit = appMapNativeAnnotationDefaultLimit,
  }) {
    final effectiveLimit = limit < 0 ? 0 : limit;
    final bestFeatureByAppId = <String, AppMapFeature>{};
    for (final feature in features) {
      if (!_isUsableFeature(feature)) continue;
      final previous = bestFeatureByAppId[feature.appId];
      if (previous == null ||
          _compareFeaturesForNativeCollision(feature, previous) < 0) {
        bestFeatureByAppId[feature.appId] = feature;
      }
    }

    final sortedFeatures = bestFeatureByAppId.values.toList(growable: false)
      ..sort(_compareFeaturesForNativeCollision);
    return sortedFeatures.take(effectiveLimit).toList(growable: false);
  }

  static String? appIdFromRenderedFeatures(Iterable<Object?> features) {
    return renderedFeatureIdentityFromFeatures(features)?.appId;
  }

  static String? appIdFromRenderedFeature(Object? feature) {
    return renderedFeatureIdentityFromFeature(feature)?.appId;
  }

  static AppMapRenderedFeatureIdentity? renderedFeatureIdentityFromFeatures(
    Iterable<Object?> features,
  ) {
    for (final feature in features) {
      final identity = renderedFeatureIdentityFromFeature(feature);
      if (identity != null) return identity;
    }
    return null;
  }

  static AppMapRenderedFeatureIdentity? renderedFeatureIdentityFromFeature(
    Object? feature,
  ) {
    if (feature is! Map) return null;
    final properties = feature['properties'];
    if (properties is! Map) return null;

    final rawAppId = properties['appId'];
    if (rawAppId is! String) return null;
    final appId = rawAppId.trim();
    if (appId.isEmpty) return null;

    final rawKind = properties['kind'];
    if (rawKind is! String) return null;
    final kind = rawKind.trim();
    if (kind.isEmpty) return null;

    final rawDomainId = properties['domainId'];
    final domainId = rawDomainId is String && rawDomainId.trim().isNotEmpty
        ? rawDomainId.trim()
        : null;

    return AppMapRenderedFeatureIdentity(
      appId: appId,
      kind: kind,
      domainId: domainId,
    );
  }

  static AppMapRenderedFeatureIdentity? renderedPoiFeatureIdentityFromFeatures(
    Iterable<Object?> features,
  ) {
    for (final feature in features) {
      final identity = renderedPoiFeatureIdentityFromFeature(feature);
      if (identity != null) return identity;
    }
    return null;
  }

  static AppMapRenderedFeatureIdentity? renderedPoiFeatureIdentityFromFeature(
    Object? feature,
  ) {
    if (feature is! Map) return null;
    final properties = feature['properties'];
    final propertiesMap = properties is Map ? properties : null;

    final rawAppId = _firstRenderedFeatureValue(
      feature,
      propertiesMap,
      const <String>['appId', 'app_id', 'id'],
    );
    if (rawAppId != null) {
      final domainId = nativePoiDomainIdFromAppId(rawAppId);
      if (domainId == null) return null;
      final appId = (rawAppId as String).trim();
      return AppMapRenderedFeatureIdentity(
        appId: appId,
        kind: AppMapFeatureKind.poi,
        domainId: domainId,
      );
    }

    final kind = _stringRenderedFeatureValue(
      feature,
      propertiesMap,
      const <String>['kind'],
    );
    if (kind != null && kind != AppMapFeatureKind.poi) return null;

    final rawDomainId = _firstRenderedFeatureValue(
      feature,
      propertiesMap,
      const <String>['domainId', 'domain_id', 'poiId', 'poi_id'],
    );
    if (rawDomainId is! String) return null;
    final domainId = rawDomainId.trim();
    if (domainId.isEmpty) return null;
    if (domainId.startsWith('temp:') || domainId.startsWith('cluster:')) {
      return null;
    }

    return AppMapRenderedFeatureIdentity(
      appId: '$appMapNativePoiAppIdPrefix$domainId',
      kind: AppMapFeatureKind.poi,
      domainId: domainId,
    );
  }

  static bool _isUsableFeature(AppMapFeature feature) {
    return feature.hasUsableIdentity && feature.hasUsableCoordinates;
  }

  static int _compareFeaturesForNativeCollision(
    AppMapFeature left,
    AppMapFeature right,
  ) {
    final priorityCompare = right.priority.compareTo(left.priority);
    if (priorityCompare != 0) return priorityCompare;
    return left.appId.compareTo(right.appId);
  }

  static Map<String, dynamic> _featureJson(AppMapFeature feature) {
    return <String, dynamic>{
      'type': 'Feature',
      'id': feature.appId,
      'geometry': <String, dynamic>{
        'type': 'Point',
        'coordinates': <double>[feature.lon, feature.lat],
      },
      'properties': <String, dynamic>{
        'appId': feature.appId,
        'domainId': feature.domainId,
        'title': feature.title,
        'kind': feature.kind,
        'status': feature.status,
        'selected': feature.selected,
        'userCreated': feature.userCreated,
        'category': feature.category,
        'categoryFamily': feature.categoryFamily,
        'glyph': feature.glyph,
        'markerStyle': feature.markerStyle,
        'disclosureClass': feature.disclosureClass,
        'overviewLabelEligible': feature.overviewLabelEligible,
        'editorialRank': feature.editorialRank,
        'filterMatch': feature.filterMatch,
        'filterActive': feature.filterActive,
        if (feature.semanticIconImage != null)
          'semanticIconImage': feature.semanticIconImage,
        if (feature.semanticLabelImage != null)
          'semanticLabelImage': feature.semanticLabelImage,
        'visualScale': feature.visualScale,
        'priority': feature.priority,
        'collisionRank': feature.collisionRank,
        'labelMode': feature.labelMode,
        if (feature.minZoom != null) 'minZoom': feature.minZoom,
        if (feature.iconMinZoom != null) 'iconMinZoom': feature.iconMinZoom,
        if (feature.iconOrder != null) 'iconOrder': feature.iconOrder,
        if (feature.maxZoom != null) 'maxZoom': feature.maxZoom,
        if (feature.clusterCount != null) 'clusterCount': feature.clusterCount,
      },
    };
  }

  static Object? _firstRenderedFeatureValue(
    Map feature,
    Map? properties,
    List<String> keys,
  ) {
    for (final key in keys) {
      if (properties != null && properties.containsKey(key)) {
        return properties[key];
      }
      if (feature.containsKey(key)) return feature[key];
    }
    return null;
  }

  static String? _stringRenderedFeatureValue(
    Map feature,
    Map? properties,
    List<String> keys,
  ) {
    final raw = _firstRenderedFeatureValue(feature, properties, keys);
    if (raw is! String) return null;
    final value = raw.trim();
    return value.isEmpty ? null : value;
  }
}
