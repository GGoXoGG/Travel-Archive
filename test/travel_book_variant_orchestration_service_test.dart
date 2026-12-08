import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/planner/travel_book_planner_models.dart';
import 'package:travel_archive/features/travel_book_v2/application/planner/travel_book_variant_orchestration_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  group('TravelBookVariantOrchestrationService', () {
    const service = TravelBookVariantOrchestrationService();

    test('promotes strong story single into story caption variant', () {
      final decision = service.orchestrate(
        chapterKey: 'chapter-1',
        memoryPlan: _memoryPlan(
          role: TravelBookPageRole.chapterStory,
          family: TravelBookPageFamily.single,
          mode: TravelBookTextMode.story,
          bodyEligible: true,
          promotesStoryLayout: true,
          suppressesHero: true,
        ),
        photoCandidates: const [
          TravelBookPhotoCandidate(
            photoId: 'photo-1',
            orientation: PhotoOrientation.portrait,
            heroScore: 90,
            supportingScore: 82,
            qualityScore: 78,
            relevanceScore: 84,
            lowContext: false,
          ),
        ],
      );

      expect(decision.templateId, TravelBookTemplateId.memoryHeroCaption);
      expect(decision.layoutVariant, TravelBookLayoutVariant.heroCaptionStory);
    });

    test('keeps duo story pages in duo family with caption variant', () {
      final decision = service.orchestrate(
        chapterKey: 'chapter-1',
        memoryPlan: _memoryPlan(
          role: TravelBookPageRole.chapterStory,
          family: TravelBookPageFamily.duo,
          mode: TravelBookTextMode.editorial,
          bodyEligible: true,
          promotesStoryLayout: true,
        ),
        photoCandidates: const [
          TravelBookPhotoCandidate(
            photoId: 'photo-1',
            orientation: PhotoOrientation.landscape,
            heroScore: 84,
            supportingScore: 76,
            qualityScore: 76,
            relevanceScore: 78,
            lowContext: false,
          ),
          TravelBookPhotoCandidate(
            photoId: 'photo-2',
            orientation: PhotoOrientation.portrait,
            heroScore: 73,
            supportingScore: 68,
            qualityScore: 70,
            relevanceScore: 74,
            lowContext: false,
          ),
        ],
      );

      expect(decision.family, TravelBookPageFamily.duo);
      expect(decision.templateId, TravelBookTemplateId.memoryDuo);
      expect(decision.layoutVariant, TravelBookLayoutVariant.duoPhotoCaption);
    });

    test('keeps balanced quad for clustered diverse sequence adjustment', () {
      final decision = service.orchestrate(
        chapterKey: 'chapter-1',
        memoryPlan: _memoryPlan(
          role: TravelBookPageRole.chapterSupport,
          family: TravelBookPageFamily.quad,
          mode: TravelBookTextMode.caption,
          bodyEligible: false,
          preferredVisualWeight: TravelBookVisualWeight.low,
          sequenceAdjusted: true,
        ),
        photoCandidates: const [
          TravelBookPhotoCandidate(
            photoId: 'photo-1',
            orientation: PhotoOrientation.landscape,
            heroScore: 82,
            supportingScore: 75,
            qualityScore: 75,
            relevanceScore: 77,
            lowContext: false,
          ),
          TravelBookPhotoCandidate(
            photoId: 'photo-2',
            orientation: PhotoOrientation.portrait,
            heroScore: 80,
            supportingScore: 72,
            qualityScore: 74,
            relevanceScore: 76,
            lowContext: false,
          ),
          TravelBookPhotoCandidate(
            photoId: 'photo-3',
            orientation: PhotoOrientation.portrait,
            heroScore: 78,
            supportingScore: 70,
            qualityScore: 72,
            relevanceScore: 74,
            lowContext: false,
          ),
          TravelBookPhotoCandidate(
            photoId: 'photo-4',
            orientation: PhotoOrientation.landscape,
            heroScore: 76,
            supportingScore: 68,
            qualityScore: 70,
            relevanceScore: 72,
            lowContext: false,
          ),
        ],
      );

      expect(decision.family, TravelBookPageFamily.quad);
      expect(decision.layoutVariant, TravelBookLayoutVariant.quadBalanced);
    });

    test('picks dense quad after sequence adjustment without diversity', () {
      final decision = service.orchestrate(
        chapterKey: 'chapter-1',
        memoryPlan: _memoryPlan(
          role: TravelBookPageRole.chapterSupport,
          family: TravelBookPageFamily.quad,
          mode: TravelBookTextMode.caption,
          bodyEligible: false,
          preferredVisualWeight: TravelBookVisualWeight.low,
          sequenceAdjusted: true,
        ),
        photoCandidates: const [
          TravelBookPhotoCandidate(
            photoId: 'photo-1',
            orientation: PhotoOrientation.landscape,
            heroScore: 82,
            supportingScore: 75,
            qualityScore: 75,
            relevanceScore: 77,
            lowContext: false,
          ),
          TravelBookPhotoCandidate(
            photoId: 'photo-2',
            orientation: PhotoOrientation.landscape,
            heroScore: 80,
            supportingScore: 72,
            qualityScore: 74,
            relevanceScore: 76,
            lowContext: false,
          ),
          TravelBookPhotoCandidate(
            photoId: 'photo-3',
            orientation: PhotoOrientation.landscape,
            heroScore: 78,
            supportingScore: 70,
            qualityScore: 72,
            relevanceScore: 74,
            lowContext: false,
          ),
          TravelBookPhotoCandidate(
            photoId: 'photo-4',
            orientation: PhotoOrientation.landscape,
            heroScore: 76,
            supportingScore: 68,
            qualityScore: 70,
            relevanceScore: 72,
            lowContext: false,
          ),
        ],
      );

      expect(decision.family, TravelBookPageFamily.quad);
      expect(decision.layoutVariant, TravelBookLayoutVariant.quadDense);
    });

    test('uses compact single tone for softened story pages', () {
      final decision = service.orchestrate(
        chapterKey: 'chapter-1',
        memoryPlan:
            _memoryPlan(
              role: TravelBookPageRole.chapterStory,
              family: TravelBookPageFamily.single,
              mode: TravelBookTextMode.story,
              bodyEligible: true,
              promotesStoryLayout: true,
              suppressesHero: true,
              sequenceAdjusted: true,
            ).copyWith(
              textTreatment: _memoryPlan(
                role: TravelBookPageRole.chapterStory,
                family: TravelBookPageFamily.single,
                mode: TravelBookTextMode.story,
                bodyEligible: true,
                promotesStoryLayout: true,
                suppressesHero: true,
              ).textTreatment.copyWith(prefersCompactLayout: true),
            ),
        photoCandidates: const [
          TravelBookPhotoCandidate(
            photoId: 'photo-1',
            orientation: PhotoOrientation.portrait,
            heroScore: 90,
            supportingScore: 82,
            qualityScore: 78,
            relevanceScore: 84,
            lowContext: false,
          ),
        ],
      );

      expect(decision.templateId, TravelBookTemplateId.memoryHeroCaption);
      expect(
        decision.layoutVariant,
        TravelBookLayoutVariant.heroCaptionCompact,
      );
    });
  });
}

TravelBookMemoryPlan _memoryPlan({
  required TravelBookPageRole role,
  required TravelBookPageFamily family,
  required TravelBookTextMode mode,
  required bool bodyEligible,
  bool promotesStoryLayout = false,
  bool suppressesHero = false,
  TravelBookVisualWeight preferredVisualWeight = TravelBookVisualWeight.medium,
  bool sequenceAdjusted = false,
}) {
  return TravelBookMemoryPlan(
    memoryId: 'memory-1',
    primaryRole: role,
    textTreatment: TravelBookTextTreatment(
      displayTitle: 'Title',
      excerpt: 'Excerpt',
      bodyText: bodyEligible ? 'Body' : null,
      bodyEligible: bodyEligible,
      fallbackHeadingSource: 'raw_title',
      mode: mode,
      promotesStoryLayout: promotesStoryLayout,
      suppressesHero: suppressesHero,
      prefersCompactLayout: !bodyEligible,
      excerptLengthClass: 'medium',
    ),
    preferHeroPromotion: role == TravelBookPageRole.chapterPeak,
    preferredFamily: family,
    allowedFamilies: switch (family) {
      TravelBookPageFamily.quad => const [
        TravelBookPageFamily.quad,
        TravelBookPageFamily.trio,
        TravelBookPageFamily.duo,
        TravelBookPageFamily.single,
      ],
      TravelBookPageFamily.trio => const [
        TravelBookPageFamily.trio,
        TravelBookPageFamily.duo,
        TravelBookPageFamily.single,
      ],
      TravelBookPageFamily.duo => const [
        TravelBookPageFamily.duo,
        TravelBookPageFamily.single,
      ],
      TravelBookPageFamily.single => const [TravelBookPageFamily.single],
    },
    preferredVisualWeight: preferredVisualWeight,
    sequenceAdjusted: sequenceAdjusted,
    debugLabel: 'debug',
  );
}
