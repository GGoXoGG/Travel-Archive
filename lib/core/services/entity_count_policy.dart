abstract final class EntityCountPolicySql {
  static String realPoi(String alias) {
    return '''
      $alias.id IS NOT NULL
      AND COALESCE($alias.source, '') != 'anchor_stub'
      AND COALESCE($alias.type, '') != 'place_memory_anchor'
      AND $alias.id NOT LIKE 'place_anchor_%'
    ''';
  }

  static String realTravelPlace(String alias) {
    return '''
      $alias.id IS NOT NULL
      AND COALESCE($alias.source, '') != 'anchor_stub'
      AND $alias.id NOT LIKE 'country_anchor_place_%'
    ''';
  }

  static String realPoiIdCase(String alias) {
    return 'CASE WHEN ${realPoi(alias)} THEN $alias.id ELSE NULL END';
  }

  static String realTravelPlaceIdCase(String alias) {
    return 'CASE WHEN ${realTravelPlace(alias)} THEN $alias.id ELSE NULL END';
  }
}
