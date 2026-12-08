abstract final class AppMapFeatureKind {
  static const poi = 'poi';
  static const cluster = 'cluster';
  static const userLocation = 'userLocation';
  static const selected = 'selected';
}

abstract final class AppMapFeatureLabelMode {
  static const none = 'none';
  static const normal = 'normal';
  static const important = 'important';
  static const label = normal;
  static const selected = 'selected';
  static const selectedMemoryPreview = 'selectedMemoryPreview';
  static const count = 'count';
}

abstract final class AppMapFeatureCategory {
  static const contextualEnclaveCountry = 'contextualEnclaveCountry';
  static const contextualNeighborCountry = 'contextualNeighborCountry';
}

class AppMapFeature {
  final String appId;
  final String domainId;
  final String title;
  final String kind;
  final String status;
  final bool selected;
  final bool userCreated;
  final String category;
  final String categoryFamily;
  final String glyph;
  final String markerStyle;
  final String disclosureClass;
  final bool overviewLabelEligible;
  final int editorialRank;
  final bool filterMatch;
  final bool filterActive;
  final String? semanticIconImage;
  final String? semanticLabelImage;
  final double visualScale;
  final int priority;
  final int collisionRank;
  final String labelMode;
  final double lat;
  final double lon;
  final double? minZoom;
  final double? iconMinZoom;
  final int? iconOrder;
  final double? maxZoom;
  final int? clusterCount;

  const AppMapFeature({
    required this.appId,
    required this.domainId,
    required this.title,
    required this.kind,
    required this.status,
    required this.selected,
    this.userCreated = false,
    this.category = '',
    this.categoryFamily = 'neutral',
    this.glyph = 'star',
    this.markerStyle = 'dot',
    this.disclosureClass = 'discovery',
    this.overviewLabelEligible = false,
    this.editorialRank = 9999,
    this.filterMatch = false,
    this.filterActive = false,
    this.semanticIconImage,
    this.semanticLabelImage,
    this.visualScale = 1,
    required this.priority,
    int? collisionRank,
    this.labelMode = AppMapFeatureLabelMode.none,
    required this.lat,
    required this.lon,
    this.minZoom,
    this.iconMinZoom,
    this.iconOrder,
    this.maxZoom,
    this.clusterCount,
  }) : collisionRank = collisionRank ?? -priority;

  bool get hasUsableIdentity =>
      appId.trim().isNotEmpty && domainId.trim().isNotEmpty;

  bool get hasUsableTitle => title.trim().isNotEmpty;

  bool get hasUsableCoordinates =>
      lat.isFinite &&
      lon.isFinite &&
      lat >= -90 &&
      lat <= 90 &&
      lon >= -180 &&
      lon <= 180;
}
