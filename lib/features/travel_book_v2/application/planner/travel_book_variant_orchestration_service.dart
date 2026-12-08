import '../../domain/travel_book_types.dart';
import 'travel_book_planner_models.dart';

class TravelBookPhotoCandidate {
  final String photoId;
  final PhotoOrientation orientation;
  final double heroScore;
  final double supportingScore;
  final double qualityScore;
  final double relevanceScore;
  final bool lowContext;

  const TravelBookPhotoCandidate({
    required this.photoId,
    required this.orientation,
    required this.heroScore,
    required this.supportingScore,
    required this.qualityScore,
    required this.relevanceScore,
    required this.lowContext,
  });
}

class TravelBookVariantOrchestrationService {
  const TravelBookVariantOrchestrationService();

  TravelBookPageDecision orchestrate({
    required String chapterKey,
    required TravelBookMemoryPlan memoryPlan,
    required List<TravelBookPhotoCandidate> photoCandidates,
  }) {
    final reasons = <TravelBookDecisionReason>[
      TravelBookDecisionReason(
        stage: TravelBookDecisionStage.role,
        ruleId: 'planner_role',
        before: 'unplanned',
        after: memoryPlan.primaryRole.name,
        details:
            'Planner role ${memoryPlan.primaryRole.name} drives the page intent.',
      ),
    ];

    final family = _resolveFamily(
      preferredFamily: memoryPlan.preferredFamily,
      allowedFamilies: memoryPlan.allowedFamilies,
      candidateCount: photoCandidates.length,
      reasons: reasons,
    );
    final ranked = _rankPhotos(photoCandidates, family, reasons);
    final templateId = _templateForFamily(family);
    final layoutVariant = _selectVariant(
      family: family,
      role: memoryPlan.primaryRole,
      textTreatment: memoryPlan.textTreatment,
      photos: ranked,
      preferredVisualWeight: memoryPlan.preferredVisualWeight,
      sequenceAdjusted: memoryPlan.sequenceAdjusted,
      reasons: reasons,
    );

    return TravelBookPageDecision(
      role: memoryPlan.primaryRole,
      chapterKey: chapterKey,
      memoryId: memoryPlan.memoryId,
      family: family,
      templateId: _overrideTemplateForText(
        baseTemplateId: templateId,
        family: family,
        role: memoryPlan.primaryRole,
        textTreatment: memoryPlan.textTreatment,
        reasons: reasons,
      ),
      layoutVariant: layoutVariant,
      selectedPhotoIds: [for (final photo in ranked) photo.photoId],
      visualWeight: memoryPlan.preferredVisualWeight,
      textMode: memoryPlan.textTreatment.mode,
      reasonTrail: reasons,
      debugLabel: memoryPlan.debugLabel,
    );
  }

  TravelBookPageFamily _resolveFamily({
    required TravelBookPageFamily preferredFamily,
    required List<TravelBookPageFamily> allowedFamilies,
    required int candidateCount,
    required List<TravelBookDecisionReason> reasons,
  }) {
    final resolved = switch (candidateCount) {
      >= 4 =>
        allowedFamilies.contains(preferredFamily)
            ? preferredFamily
            : TravelBookPageFamily.quad,
      3 =>
        allowedFamilies.contains(TravelBookPageFamily.trio)
            ? TravelBookPageFamily.trio
            : allowedFamilies.first,
      2 =>
        allowedFamilies.contains(TravelBookPageFamily.duo)
            ? TravelBookPageFamily.duo
            : allowedFamilies.first,
      _ => TravelBookPageFamily.single,
    };
    reasons.add(
      TravelBookDecisionReason(
        stage: TravelBookDecisionStage.familyEligibility,
        ruleId: 'family_lock',
        before: preferredFamily.name,
        after: resolved.name,
        details: 'Family-lock resolved against available photo count.',
      ),
    );
    return resolved;
  }

  List<TravelBookPhotoCandidate> _rankPhotos(
    List<TravelBookPhotoCandidate> candidates,
    TravelBookPageFamily family,
    List<TravelBookDecisionReason> reasons,
  ) {
    final sorted = [...candidates]
      ..sort((a, b) {
        final byLowContext = a.lowContext == b.lowContext
            ? 0
            : (a.lowContext ? 1 : -1);
        if (byLowContext != 0) return byLowContext;
        final byScore = b.supportingScore.compareTo(a.supportingScore);
        if (byScore != 0) return byScore;
        return b.heroScore.compareTo(a.heroScore);
      });
    final count = switch (family) {
      TravelBookPageFamily.single => 1,
      TravelBookPageFamily.duo => 2,
      TravelBookPageFamily.trio => 3,
      TravelBookPageFamily.quad => 4,
    };
    final selected = sorted.take(count).toList(growable: false);
    reasons.add(
      TravelBookDecisionReason(
        stage: TravelBookDecisionStage.ranking,
        ruleId: 'quality_relevance_ranking',
        before: '${candidates.length}_candidates',
        after: '${selected.length}_selected',
        details:
            'Quality, relevance, and low-context penalties ranked the selected photos.',
      ),
    );
    return selected;
  }

  TravelBookLayoutVariant? _selectVariant({
    required TravelBookPageFamily family,
    required TravelBookPageRole role,
    required TravelBookTextTreatment textTreatment,
    required List<TravelBookPhotoCandidate> photos,
    required TravelBookVisualWeight preferredVisualWeight,
    required bool sequenceAdjusted,
    required List<TravelBookDecisionReason> reasons,
  }) {
    TravelBookLayoutVariant? variant;
    switch (family) {
      case TravelBookPageFamily.single:
        if (role == TravelBookPageRole.chapterStory &&
            textTreatment.bodyEligible) {
          if (sequenceAdjusted && textTreatment.prefersCompactLayout) {
            variant = TravelBookLayoutVariant.heroCaptionCompact;
          } else {
            variant = textTreatment.mode == TravelBookTextMode.story
                ? TravelBookLayoutVariant.heroCaptionStory
                : TravelBookLayoutVariant.heroCaptionEditorial;
          }
        } else if (role == TravelBookPageRole.chapterTransition ||
            textTreatment.prefersCompactLayout) {
          variant = TravelBookLayoutVariant.heroCaptionCompact;
        } else if (textTreatment.promotesStoryLayout &&
            textTreatment.bodyEligible) {
          variant = TravelBookLayoutVariant.heroCaptionStory;
        } else if (textTreatment.suppressesHero || sequenceAdjusted) {
          variant = TravelBookLayoutVariant.heroCaptionEditorial;
        }
      case TravelBookPageFamily.duo:
        final bothPortrait =
            photos.length >= 2 &&
            photos[0].orientation == PhotoOrientation.portrait &&
            photos[1].orientation == PhotoOrientation.portrait;
        final bothLandscape =
            photos.length >= 2 &&
            _isLandscapeLike(photos[0].orientation) &&
            _isLandscapeLike(photos[1].orientation);
        final strongPortraitPair =
            bothPortrait &&
            photos[0].supportingScore >= 62 &&
            photos[1].supportingScore >= 58 &&
            (photos[0].supportingScore - photos[1].supportingScore).abs() <= 12;
        final storyLikeDuo =
            textTreatment.bodyEligible &&
            !textTreatment.prefersCompactLayout &&
            (role == TravelBookPageRole.chapterStory ||
                textTreatment.mode == TravelBookTextMode.story ||
                (role != TravelBookPageRole.chapterPeak &&
                    textTreatment.promotesStoryLayout &&
                    textTreatment.excerptLengthClass == 'long'));
        if (role == TravelBookPageRole.chapterPeak && bothLandscape) {
          variant = TravelBookLayoutVariant.duoStacked;
        } else if (role == TravelBookPageRole.chapterPeak &&
            (strongPortraitPair || bothPortrait)) {
          variant = TravelBookLayoutVariant.duoSideBySide;
        } else if (role == TravelBookPageRole.chapterPeak &&
            photos.length >= 2 &&
            (photos[0].supportingScore - photos[1].supportingScore).abs() >=
                8) {
          variant = TravelBookLayoutVariant.duoAsymmetric;
        } else if (bothLandscape &&
            !storyLikeDuo &&
            preferredVisualWeight != TravelBookVisualWeight.low) {
          variant = TravelBookLayoutVariant.duoStacked;
        } else if ((strongPortraitPair || bothPortrait) &&
            !storyLikeDuo &&
            preferredVisualWeight != TravelBookVisualWeight.low) {
          variant = TravelBookLayoutVariant.duoSideBySide;
        } else if (storyLikeDuo) {
          variant = TravelBookLayoutVariant.duoPhotoCaption;
        } else if (role == TravelBookPageRole.chapterStory &&
            textTreatment.bodyEligible) {
          final keepStoryCaption =
              !textTreatment.prefersCompactLayout &&
              (textTreatment.mode == TravelBookTextMode.story ||
                  textTreatment.mode == TravelBookTextMode.editorial ||
                  textTreatment.promotesStoryLayout);
          if (keepStoryCaption) {
            variant = TravelBookLayoutVariant.duoPhotoCaption;
          } else if (sequenceAdjusted ||
              preferredVisualWeight == TravelBookVisualWeight.low) {
            if (strongPortraitPair || bothPortrait) {
              variant = TravelBookLayoutVariant.duoSideBySide;
            } else if (photos.length >= 2 &&
                _isLandscapeLike(photos[0].orientation) &&
                _isLandscapeLike(photos[1].orientation)) {
              variant = TravelBookLayoutVariant.duoStacked;
            } else {
              variant = TravelBookLayoutVariant.duoBalanced;
            }
          } else {
            variant = TravelBookLayoutVariant.duoPhotoCaption;
          }
        } else if (bothLandscape) {
          variant = TravelBookLayoutVariant.duoStacked;
        } else if (strongPortraitPair || bothPortrait) {
          variant = TravelBookLayoutVariant.duoSideBySide;
        } else if (photos.length >= 2 &&
            (photos[0].supportingScore - photos[1].supportingScore).abs() >=
                8) {
          variant = TravelBookLayoutVariant.duoAsymmetric;
        } else {
          variant = TravelBookLayoutVariant.duoBalanced;
        }
      case TravelBookPageFamily.trio:
        final storyLikeTrio =
            textTreatment.bodyEligible &&
            !textTreatment.prefersCompactLayout &&
            (role == TravelBookPageRole.chapterStory ||
                textTreatment.mode == TravelBookTextMode.story ||
                (role != TravelBookPageRole.chapterPeak &&
                    textTreatment.promotesStoryLayout &&
                    textTreatment.excerptLengthClass == 'long'));
        if (role == TravelBookPageRole.chapterPeak &&
            photos.length >= 3 &&
            photos[0].orientation == PhotoOrientation.portrait) {
          variant = TravelBookLayoutVariant.trioHeroLeft;
        } else if (role == TravelBookPageRole.chapterPeak &&
            photos.length >= 3 &&
            _isLandscapeLike(photos[0].orientation)) {
          variant = TravelBookLayoutVariant.trioHeroTop;
        } else if (storyLikeTrio) {
          final keepTextAssist =
              !textTreatment.prefersCompactLayout &&
              (textTreatment.mode == TravelBookTextMode.story ||
                  textTreatment.mode == TravelBookTextMode.editorial ||
                  textTreatment.promotesStoryLayout);
          variant = keepTextAssist
              ? TravelBookLayoutVariant.trioTextAssist
              : sequenceAdjusted ||
                    preferredVisualWeight == TravelBookVisualWeight.low
              ? TravelBookLayoutVariant.trioBalanced
              : TravelBookLayoutVariant.trioTextAssist;
        } else if (sequenceAdjusted ||
            preferredVisualWeight == TravelBookVisualWeight.low) {
          variant = TravelBookLayoutVariant.trioBalanced;
        } else if (photos.length >= 3 &&
            photos[0].orientation == PhotoOrientation.portrait) {
          variant = TravelBookLayoutVariant.trioHeroLeft;
        } else if (photos.length >= 3 &&
            _isLandscapeLike(photos[0].orientation)) {
          variant = TravelBookLayoutVariant.trioHeroTop;
        } else {
          variant = TravelBookLayoutVariant.trioBalanced;
        }
      case TravelBookPageFamily.quad:
        final storyLikeQuad =
            textTreatment.bodyEligible &&
            !textTreatment.prefersCompactLayout &&
            (role == TravelBookPageRole.chapterStory ||
                textTreatment.mode == TravelBookTextMode.story ||
                (role != TravelBookPageRole.chapterPeak &&
                    textTreatment.promotesStoryLayout &&
                    textTreatment.excerptLengthClass == 'long'));
        if (role == TravelBookPageRole.chapterPeak &&
            photos.length >= 2 &&
            (_quadLeadGap(photos) >= 8 ||
                _quadQualityLead(photos) >= 5 ||
                _quadRelevanceLead(photos) >= 5)) {
          variant = TravelBookLayoutVariant.quadHeroPlus3;
        } else if (role == TravelBookPageRole.chapterPeak &&
            photos.length >= 4 &&
            _quadSpread(photos) <= 12 &&
            _hasQuadDiversity(photos)) {
          variant = TravelBookLayoutVariant.quadBalanced;
        } else if (storyLikeQuad) {
          final keepCuratedStory =
              !textTreatment.prefersCompactLayout &&
              (textTreatment.mode == TravelBookTextMode.story ||
                  textTreatment.mode == TravelBookTextMode.editorial ||
                  textTreatment.promotesStoryLayout);
          variant = keepCuratedStory
              ? TravelBookLayoutVariant.quadCurated
              : sequenceAdjusted ||
                    preferredVisualWeight == TravelBookVisualWeight.low
              ? (photos.length >= 4 &&
                        _quadSpread(photos) <= 12 &&
                        _hasQuadDiversity(photos)
                    ? TravelBookLayoutVariant.quadBalanced
                    : TravelBookLayoutVariant.quadDense)
              : TravelBookLayoutVariant.quadCurated;
        } else if (sequenceAdjusted ||
            preferredVisualWeight == TravelBookVisualWeight.low) {
          variant =
              photos.length >= 4 &&
                  _quadSpread(photos) <= 12 &&
                  _hasQuadDiversity(photos)
              ? TravelBookLayoutVariant.quadBalanced
              : TravelBookLayoutVariant.quadDense;
        } else if (photos.length >= 2 &&
            (_quadLeadGap(photos) >= 8 ||
                _quadQualityLead(photos) >= 5 ||
                _quadRelevanceLead(photos) >= 5)) {
          variant = TravelBookLayoutVariant.quadHeroPlus3;
        } else if (photos.length >= 4 &&
            _quadSpread(photos) <= 12 &&
            _hasQuadDiversity(photos)) {
          variant = TravelBookLayoutVariant.quadBalanced;
        } else if (photos.length >= 2 &&
            photos[0].supportingScore - photos[1].supportingScore >= 12) {
          variant = TravelBookLayoutVariant.quadHeroPlus3;
        } else {
          variant = TravelBookLayoutVariant.quadBalanced;
        }
    }
    reasons.add(
      TravelBookDecisionReason(
        stage: TravelBookDecisionStage.textOverride,
        ruleId: 'planner_variant',
        before: family.name,
        after: variant?.name ?? 'legacy',
        details:
            'Role, text mode, and sequence state selected the within-family variant.',
      ),
    );
    return variant;
  }

  TravelBookTemplateId _overrideTemplateForText({
    required TravelBookTemplateId baseTemplateId,
    required TravelBookPageFamily family,
    required TravelBookPageRole role,
    required TravelBookTextTreatment textTreatment,
    required List<TravelBookDecisionReason> reasons,
  }) {
    if (family == TravelBookPageFamily.single) {
      if (role == TravelBookPageRole.chapterPeak &&
          !textTreatment.suppressesHero &&
          !textTreatment.promotesStoryLayout) {
        reasons.add(
          const TravelBookDecisionReason(
            stage: TravelBookDecisionStage.textOverride,
            ruleId: 'keep_full_bleed_peak',
            before: 'single_candidate',
            after: 'memoryFullBleed',
            details:
                'Peak page kept full-bleed treatment because text did not suppress hero treatment.',
          ),
        );
        return TravelBookTemplateId.memoryFullBleed;
      }
      reasons.add(
        TravelBookDecisionReason(
          stage: TravelBookDecisionStage.textOverride,
          ruleId: 'single_to_caption_family',
          before: baseTemplateId.name,
          after: TravelBookTemplateId.memoryHeroCaption.name,
          details:
              'Single-photo planner preferred an editorial caption family for the selected text treatment.',
        ),
      );
      return TravelBookTemplateId.memoryHeroCaption;
    }
    return baseTemplateId;
  }

  TravelBookTemplateId _templateForFamily(TravelBookPageFamily family) {
    return switch (family) {
      TravelBookPageFamily.single => TravelBookTemplateId.memoryFullBleed,
      TravelBookPageFamily.duo => TravelBookTemplateId.memoryDuo,
      TravelBookPageFamily.trio => TravelBookTemplateId.memoryTrio,
      TravelBookPageFamily.quad => TravelBookTemplateId.memoryQuad,
    };
  }

  bool _isLandscapeLike(PhotoOrientation orientation) {
    return orientation == PhotoOrientation.landscape ||
        orientation == PhotoOrientation.panorama;
  }

  double _quadLeadGap(List<TravelBookPhotoCandidate> photos) {
    if (photos.length < 2) return 0;
    return photos[0].supportingScore - photos[1].supportingScore;
  }

  double _quadSpread(List<TravelBookPhotoCandidate> photos) {
    if (photos.length < 4) return 0;
    return photos[0].supportingScore - photos[3].supportingScore;
  }

  double _quadQualityLead(List<TravelBookPhotoCandidate> photos) {
    if (photos.length < 2) return 0;
    return photos[0].qualityScore - photos[1].qualityScore;
  }

  double _quadRelevanceLead(List<TravelBookPhotoCandidate> photos) {
    if (photos.length < 2) return 0;
    return photos[0].relevanceScore - photos[1].relevanceScore;
  }

  bool _hasQuadDiversity(List<TravelBookPhotoCandidate> photos) {
    final orientations = photos.map((photo) => photo.orientation).toSet();
    return orientations.length >= 2;
  }
}
