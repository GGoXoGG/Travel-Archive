/// Maps provider-style kind tags onto Travel Archive's canonical POI taxonomy.
class PoiKindClassifier {
  const PoiKindClassifier._();

  static String classify(String kinds) {
    if (kinds.contains('world_heritage') || kinds.contains('unesco')) {
      return 'heritage_site';
    }
    if (kinds.contains('museum')) return 'museum';
    if (kinds.contains('art_gallery') || kinds.contains('gallery')) {
      return 'arts_culture';
    }
    if (kinds.contains('castle') || kinds.contains('fortification')) {
      return 'castle';
    }
    if (kinds.contains('theatre') || kinds.contains('opera')) return 'theatre';
    if (kinds.contains('viewpoint') || kinds.contains('observation')) {
      return 'viewpoint';
    }
    if (kinds.contains('stadium') || kinds.contains('arena')) return 'activity';
    if (kinds.contains('religion') ||
        kinds.contains('mosque') ||
        kinds.contains('church') ||
        kinds.contains('synagogue') ||
        kinds.contains('temple') ||
        kinds.contains('cathedral')) {
      return 'religious';
    }
    if (kinds.contains('archaeological') || kinds.contains('ruins')) {
      return 'archaeological_site';
    }
    if (kinds.contains('monument') || kinds.contains('memorial')) {
      return 'monument';
    }
    if (kinds.contains('historic')) return 'historic_site';
    if (kinds.contains('square') || kinds.contains('fountain')) {
      return 'public_square';
    }
    if (kinds.contains('park') || kinds.contains('garden')) return 'park';
    if (kinds.contains('natural') ||
        kinds.contains('beach') ||
        kinds.contains('lake')) {
      return 'natural_site';
    }
    if (kinds.contains('restaurant') ||
        kinds.contains('cafe') ||
        kinds.contains('foods')) {
      return 'food';
    }
    if (kinds.contains('market')) return 'market';
    return 'other';
  }
}
