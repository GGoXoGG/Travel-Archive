import 'package:flutter/widgets.dart';

import '../core/poi/poi_category_catalog.dart';
import 'memory_map_localizations.dart';

export 'memory_map_localizations.dart' show MemoryMapLocalizations;

typedef AppLocalizations = MemoryMapLocalizations;

extension AppLocalizationsBuildContextX on BuildContext {
  MemoryMapLocalizations get l10n => MemoryMapLocalizations.of(this);
}

extension MemoryMapLocalizationsX on MemoryMapLocalizations {
  String searchCountries(int count) => '$searchCountriesLabel ($count)';

  String searchDestinations(int count) => '$searchDestinationsLabel ($count)';

  String searchPois(int count) => '$searchPoisLabel ($count)';

  String importPhotosSelected(int count, {String? albumName}) {
    final suffix = (albumName ?? '').isEmpty
        ? ''
        : ' ${importAlbumSuffix(albumName!)}';
    return importPhotosSelectedLabel(count, suffix);
  }

  String poiTypeLabel(String type) {
    if (type == 'place_memory_anchor') return poiTypePlaceMemoryAnchor;
    return switch (PoiCategoryCatalog.canonicalize(type)) {
      'historic_site' => poiCategoryHistoricSite,
      'archaeological_site' => poiCategoryArchaeologicalSite,
      'monument' => poiCategoryMonument,
      'castle' => poiCategoryCastle,
      'heritage_site' => poiCategoryHeritageSite,
      'museum' => poiCategoryMuseum,
      'arts_culture' => poiCategoryArtsCulture,
      'theatre' => poiCategoryTheatre,
      'religious' => poiCategoryReligious,
      'natural_site' => poiCategoryNaturalSite,
      'park' => poiCategoryPark,
      'viewpoint' => poiCategoryViewpoint,
      'public_square' => poiCategoryPublicSquare,
      'landmark' => poiCategoryLandmark,
      'market' => poiCategoryMarket,
      'food' => poiCategoryFood,
      'activity' => poiCategoryActivity,
      'other' => poiCategoryOther,
      _ => poiCategoryOther,
    };
  }
}
