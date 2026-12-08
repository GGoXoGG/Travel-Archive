import 'package:flutter/material.dart';

import '../../app/design/app_design.dart';
import '../map_engine/style/map_visual_tokens.dart';
import 'poi_category_catalog.dart';

IconData poiCategoryIcon(String type, {bool outlined = false}) =>
    PoiCategoryCatalog.iconFor(type, outlined: outlined);

Color poiCategoryColor(BuildContext context, String type) {
  final colors = AppColorTokens.of(context);
  return switch (MapVisualTokens.categoryFamilyFor(type)) {
    MapPoiCategoryColorFamily.neutral => colors.textMuted,
    MapPoiCategoryColorFamily.history => colors.accentWarm,
    MapPoiCategoryColorFamily.culture => colors.planned,
    // Religious places own a category tone; they must never inherit the
    // wishlist/status gold merely because both used to share a UI token.
    MapPoiCategoryColorFamily.religious => const Color(0xFF7A5C9E),
    MapPoiCategoryColorFamily.nature => colors.visited,
    MapPoiCategoryColorFamily.activity => colors.warning,
  };
}
