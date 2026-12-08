import '../utils/search_normalizer.dart';
import '../poi/poi_category_catalog.dart';

enum PoiSurfaceVisibility { surface, searchOnly, hidden }

class PoiQualityDecision {
  final PoiSurfaceVisibility visibility;
  final String type;
  final String reason;

  const PoiQualityDecision({
    required this.visibility,
    required this.type,
    required this.reason,
  });

  bool get isSurface => visibility == PoiSurfaceVisibility.surface;
}

class PoiQualityClassifier {
  PoiQualityClassifier._();

  static PoiQualityDecision evaluate({
    required String name,
    required String type,
    required String placeName,
    String? alternateName,
    String? wikidataId,
  }) {
    final normalizedType = _normalizeType(type);
    final nameNorm = SearchNormalizer.normalize(name);
    final altNorm = SearchNormalizer.normalize(alternateName ?? '');
    final placeNorm = SearchNormalizer.normalize(placeName);
    final effectiveNorm = nameNorm.isNotEmpty ? nameNorm : altNorm;

    if (effectiveNorm.isEmpty) {
      return const PoiQualityDecision(
        visibility: PoiSurfaceVisibility.hidden,
        type: 'other',
        reason: 'empty_name',
      );
    }

    final correctedType = correctedTypeForName(name, normalizedType);
    if (normalizedType != 'other') {
      return PoiQualityDecision(
        visibility: PoiSurfaceVisibility.surface,
        type: correctedType,
        reason: 'typed',
      );
    }

    if (_hasStrongLandmarkSignal(effectiveNorm)) {
      return PoiQualityDecision(
        visibility: PoiSurfaceVisibility.surface,
        type: correctedType,
        reason: 'landmark_keyword',
      );
    }

    // Skip admin check for POIs with a strong corrected type — these are
    // real landmarks that may share tokens with the city name
    // (e.g. "İstanbul Arkeoloji Müzeleri" in İstanbul).
    final isStrongCorrectedType = const {
      'museum',
      'monument',
      'religious',
      'park',
      'viewpoint',
    }.contains(correctedType);
    if (!isStrongCorrectedType &&
        _isAdministrativeName(effectiveNorm, placeNorm)) {
      return PoiQualityDecision(
        visibility: PoiSurfaceVisibility.hidden,
        type: correctedType,
        reason: 'admin_or_neighborhood_name',
      );
    }

    final hasStableIdentity = (wikidataId ?? '').trim().isNotEmpty;
    if (hasStableIdentity && effectiveNorm.split(' ').length > 2) {
      return PoiQualityDecision(
        visibility: PoiSurfaceVisibility.searchOnly,
        type: correctedType,
        reason: 'weak_other_with_identity',
      );
    }

    return PoiQualityDecision(
      visibility: PoiSurfaceVisibility.hidden,
      type: correctedType,
      reason: 'weak_other',
    );
  }

  static String correctedTypeForName(String name, String type) {
    final normalizedType = _normalizeType(type);
    if (normalizedType != 'other') {
      return normalizedType;
    }

    final normalizedName = SearchNormalizer.normalize(name);
    if (_containsAny(normalizedName, _religiousKeywords)) return 'religious';
    if (_containsAny(normalizedName, _parkKeywords)) return 'park';
    if (_containsAny(normalizedName, _viewpointKeywords)) return 'viewpoint';
    if (_containsAny(normalizedName, _monumentKeywords)) return 'monument';
    return normalizedType;
  }

  static String _normalizeType(String type) {
    return PoiCategoryCatalog.canonicalize(type);
  }

  static bool _hasStrongLandmarkSignal(String normalizedName) {
    return _containsAny(normalizedName, _religiousKeywords) ||
        _containsAny(normalizedName, _parkKeywords) ||
        _containsAny(normalizedName, _viewpointKeywords) ||
        _containsAny(normalizedName, _monumentKeywords);
  }

  static bool _isAdministrativeName(String normalizedName, String placeName) {
    if (placeName.isNotEmpty && normalizedName == placeName) return true;
    if (_containsAny(normalizedName, _adminKeywords)) return true;

    final tokens = normalizedName
        .split(' ')
        .where((token) => token.trim().isNotEmpty)
        .toList(growable: false);
    if (tokens.isEmpty) return true;
    if (tokens.length == 1) return true;
    if (tokens.length <= 2 && placeName.isNotEmpty) {
      final placeTokens = placeName.split(' ').toSet();
      if (tokens.any(placeTokens.contains)) return true;
    }
    if (tokens.length == 2 && _bareLocalitySecondTokens.contains(tokens.last)) {
      return true;
    }
    return false;
  }

  static bool _containsAny(String value, Set<String> needles) {
    if (value.isEmpty) return false;
    final paddedValue = ' $value ';
    return needles.any((needle) {
      if (needle.contains(' ')) return value.contains(needle);
      if (needle.length <= 3) return paddedValue.contains(' $needle ');
      return value.contains(needle);
    });
  }

  static const _religiousKeywords = <String>{
    'cami',
    'camii',
    'mosque',
    'kilise',
    'church',
    'cathedral',
    'katedral',
    'synagogue',
    'sinagog',
    'temple',
    'tapinak',
    'turbe',
    'mausoleum',
  };

  static const _parkKeywords = <String>{
    'park',
    'kulturpark',
    'garden',
    'bahce',
  };

  static const _viewpointKeywords = <String>{
    'tepe',
    'tepesi',
    'viewpoint',
    'observatory',
    'gozlemevi',
  };

  static const _monumentKeywords = <String>{
    'kule',
    'kulesi',
    'tower',
    'minare',
    'minaret',
    'saat kulesi',
    'han',
    'hani',
    'hamam',
    'medrese',
    'mezarlik',
    'cemetery',
    'gar',
    'gari',
    'station',
    'aniti',
    'anit',
    'monument',
    'memorial',
  };

  static const _adminKeywords = <String>{
    'mahallesi',
    'mahalle',
    'neighborhood',
    'district',
    'ilcesi',
    'ilce',
    'county',
    'borough',
    'township',
  };

  static const _bareLocalitySecondTokens = <String>{
    'baglari',
    'mah',
    'mahallesi',
    'district',
  };
}
