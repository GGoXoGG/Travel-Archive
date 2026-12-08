/// Entity classes may intentionally use different missing-name behavior, but
/// all map text resolves through this policy so fallback order cannot drift.
enum MapNameEntityKind { providerContext, providerPoi, memoryMapPoi }

abstract final class MapNamePolicy {
  static const fallbackLocale = 'en';

  static const supportedLocales = <String>{
    'de',
    'en',
    'es',
    'fr',
    'it',
    'ja',
    'ko',
    'pt',
    'ru',
    'tr',
    'zh',
  };

  static String normalizeLocale(String? locale) {
    final trimmed = locale?.trim();
    if (trimmed == null || trimmed.isEmpty) return fallbackLocale;
    final language = trimmed.split(RegExp('[-_]')).first.toLowerCase();
    return supportedLocales.contains(language) ? language : fallbackLocale;
  }

  /// OpenMapTiles-compatible provider names prefer the requested language,
  /// then the feature's native/local name, then English. The generic name is
  /// deliberately before English so a Turkish road on a Japanese map does
  /// not become English merely because its Japanese translation is absent.
  static List<Object> providerExpression(String? locale) {
    final fields = providerFieldPriority(locale);
    return <Object>[
      'coalesce',
      for (final field in fields) <Object>['get', field],
    ];
  }

  static List<String> providerFieldPriority(String? locale) {
    final language = normalizeLocale(locale);
    final fields = <String>['name:$language', 'name_$language', 'name'];
    if (language != fallbackLocale) {
      fields.addAll(const <String>['name:en', 'name_en']);
    } else {
      fields.add('name_en');
    }
    return List<String>.unmodifiable(fields);
  }

  static String? providerName(Map properties, String? locale) {
    for (final field in providerFieldPriority(locale)) {
      final value = properties[field];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  /// Travel Archive POIs are localized in the domain/database pipeline before
  /// rendering. Missing custom names remain missing; provider fields must not
  /// silently replace a curated domain label.
  static String memoryMapPoiName(String? resolvedDomainName) =>
      resolvedDomainName?.trim() ?? '';
}
