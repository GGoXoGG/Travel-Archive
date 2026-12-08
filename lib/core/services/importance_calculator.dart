import 'dart:math';

/// Importance scoring for TravelPlaces.
/// Score determines display priority and filtering.
class ImportanceCalculator {
  /// Calculate importance score for a TravelPlace.
  /// Higher score = more important = shown first.
  static double calculate({
    required int population,
    required bool isCapital,
    required String featureCode,
    int adminLevel = 0,
    bool isVisited = false,
    bool isUserPromoted = false,
    int poiCount = 0,
  }) {
    double score = 0;
    final normalizedFeatureCode = featureCode.trim().toUpperCase();

    // Capital bonus
    if (isCapital || normalizedFeatureCode == 'PPLC') {
      score += 50;
    }

    // Admin level bonus
    switch (normalizedFeatureCode) {
      case 'PPLA':
      case 'ADM1':
        score += 30;
        break;
      case 'PPLA2':
      case 'ADM2':
        score += 18;
        break;
      case 'PPLA3':
        score += 10;
        break;
      case 'PPLA4':
        score += 6;
        break;
      default:
        if (adminLevel == 1) {
          score += 24;
        } else if (adminLevel == 2) {
          score += 10;
        }
    }

    // Population bonus (log scale)
    if (population > 0) {
      score +=
          log(population) / ln10 * 8; // ~48 for 1M, ~40 for 100K, ~32 for 10K
    }

    // Tourism density bonus
    if (poiCount > 0) {
      score += min(poiCount.toDouble(), 20); // max 20 bonus from POIs
    }

    // User interaction bonuses
    if (isVisited) score += 20;
    if (isUserPromoted) score += 100; // Always show promoted places

    return score;
  }
}
