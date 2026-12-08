import '../domain/travel_book_types.dart';

enum TripDensityProfile { small, medium, large }

class LayoutQualityAssessment {
  final double emptyPanelRisk;
  final double textDensityScore;
  final double visualFillScore;
  final bool failed;
  final String reason;

  const LayoutQualityAssessment({
    required this.emptyPanelRisk,
    required this.textDensityScore,
    required this.visualFillScore,
    required this.failed,
    required this.reason,
  });
}

class TravelBookLayoutQualityService {
  const TravelBookLayoutQualityService();

  LayoutQualityAssessment assessMemoryLayout({
    required TravelBookTemplateId templateId,
    required TravelBookLayoutVariant? layoutVariant,
    required int photoCount,
    required double primaryScore,
    required double secondaryScore,
    required double titleStrength,
    required double noteStrength,
    required bool weakTitle,
    required bool weakNote,
  }) {
    var emptyPanelRisk = 0.15;
    var textDensityScore =
        ((titleStrength * 0.35) + (noteStrength * 0.65)) / 100;
    var visualFillScore = ((primaryScore * 0.7) + (secondaryScore * 0.3)) / 100;
    var failed = false;
    var reason = 'ok';

    if (templateId == TravelBookTemplateId.memoryHeroCaption) {
      emptyPanelRisk = weakNote
          ? 0.88
          : noteStrength < 45
          ? 0.72
          : 0.32;
      visualFillScore = primaryScore / 100;
      if ((weakTitle && weakNote) || noteStrength < 30) {
        failed = true;
        reason = 'hero_caption_empty_panel';
      }
    } else if (templateId == TravelBookTemplateId.memoryDuo) {
      emptyPanelRisk = secondaryScore < 45 ? 0.78 : 0.28;
      visualFillScore = ((primaryScore + secondaryScore) / 2) / 100;
      if (secondaryScore < 45 && primaryScore - secondaryScore > 20) {
        failed = true;
        reason = 'duo_secondary_too_weak';
      }
      if (layoutVariant == TravelBookLayoutVariant.duoAsymmetric &&
          secondaryScore < 50) {
        failed = true;
        reason = 'duo_asymmetric_underfilled';
      }
    } else if (templateId == TravelBookTemplateId.memoryFullBleed) {
      emptyPanelRisk = 0.08;
      visualFillScore = primaryScore / 100;
    }

    textDensityScore = textDensityScore.clamp(0, 1).toDouble();
    visualFillScore = visualFillScore.clamp(0, 1).toDouble();
    emptyPanelRisk = emptyPanelRisk.clamp(0, 1).toDouble();

    return LayoutQualityAssessment(
      emptyPanelRisk: emptyPanelRisk,
      textDensityScore: textDensityScore,
      visualFillScore: visualFillScore,
      failed: failed,
      reason: reason,
    );
  }

  LayoutQualityAssessment assessSectionDivider({
    required TripDensityProfile densityProfile,
    required bool hasPhoto,
    required bool hasSummary,
    required bool hasStats,
    required int memoryCount,
  }) {
    final emptyPanelRisk = hasPhoto ? 0.18 : 0.76;
    final textDensityScore =
        ((hasSummary ? 0.45 : 0.0) +
                (hasStats ? 0.25 : 0.0) +
                (memoryCount >= 3 ? 0.2 : 0.0))
            .clamp(0, 1)
            .toDouble();
    final visualFillScore = ((hasPhoto ? 0.55 : 0.0) + textDensityScore * 0.45)
        .clamp(0, 1)
        .toDouble();
    final failed =
        densityProfile == TripDensityProfile.small || !hasPhoto || !hasSummary;
    return LayoutQualityAssessment(
      emptyPanelRisk: emptyPanelRisk,
      textDensityScore: textDensityScore,
      visualFillScore: visualFillScore,
      failed: failed,
      reason: failed ? 'section_divider_underfilled' : 'ok',
    );
  }
}
