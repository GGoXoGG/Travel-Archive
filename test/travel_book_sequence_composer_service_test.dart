import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/planner/travel_book_planner_models.dart';
import 'package:travel_archive/features/travel_book_v2/application/planner/travel_book_sequence_composer_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_layout_quality_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  group('TravelBookSequenceComposerService', () {
    const service = TravelBookSequenceComposerService();

    test('softens repeated separate chapter entries', () {
      final plan = TravelBookBookPlan(
        includeIntro: false,
        includeMap: false,
        includeHighlights: false,
        chapters: [
          _chapterPlan(
            chapterKey: 'a',
            entryMode: TravelBookChapterEntryMode.separate,
            style: TravelBookChapterStyle.photoLed,
          ),
          _chapterPlan(
            chapterKey: 'b',
            entryMode: TravelBookChapterEntryMode.separate,
            style: TravelBookChapterStyle.photoLed,
          ),
          _chapterPlan(
            chapterKey: 'c',
            entryMode: TravelBookChapterEntryMode.separate,
            style: TravelBookChapterStyle.fastCompact,
          ),
        ],
        pageOutline: const [],
      );

      final composed = service.compose(plan: plan);
      expect(
        composed.chapters[2].storyDecision.entryMode,
        isNot(TravelBookChapterEntryMode.separate),
      );
    });

    test('reduces support page intensity after a heavy streak', () {
      final plan = TravelBookBookPlan(
        includeIntro: false,
        includeMap: false,
        includeHighlights: false,
        chapters: [
          _chapterPlan(
            chapterKey: 'a',
            entryMode: TravelBookChapterEntryMode.none,
            style: TravelBookChapterStyle.photoLed,
            roles: const [
              TravelBookPageRole.chapterPeak,
              TravelBookPageRole.chapterPeak,
              TravelBookPageRole.chapterSupport,
            ],
          ),
        ],
        pageOutline: const [],
      );

      final composed = service.compose(plan: plan);
      final support = composed.chapters.single.memoryPlans.last;
      expect(support.sequenceAdjusted, isTrue);
      expect(support.preferredVisualWeight, TravelBookVisualWeight.low);
    });

    test('reorders separate-entry chapters toward a stronger landing page', () {
      final plan = TravelBookBookPlan(
        includeIntro: false,
        includeMap: false,
        includeHighlights: false,
        chapters: [
          _chapterPlan(
            chapterKey: 'a',
            entryMode: TravelBookChapterEntryMode.separate,
            style: TravelBookChapterStyle.photoLed,
            roles: const [
              TravelBookPageRole.chapterSupport,
              TravelBookPageRole.chapterPeak,
              TravelBookPageRole.chapterSupport,
            ],
          ),
        ],
        pageOutline: const [],
      );

      final composed = service.compose(plan: plan);
      expect(
        composed.chapters.single.memoryPlans.first.primaryRole,
        TravelBookPageRole.chapterPeak,
      );
    });

    test(
      'gives first single support after opener a warmer landing treatment',
      () {
        final plan = TravelBookBookPlan(
          includeIntro: false,
          includeMap: false,
          includeHighlights: false,
          chapters: [
            _chapterPlan(
              chapterKey: 'a',
              entryMode: TravelBookChapterEntryMode.separate,
              style: TravelBookChapterStyle.reflective,
              roles: const [
                TravelBookPageRole.chapterSupport,
                TravelBookPageRole.chapterSupport,
              ],
            ),
          ],
          pageOutline: const [],
        );

        final composed = service.compose(plan: plan);
        final firstMemory = composed.chapters.single.memoryPlans.first;
        expect(firstMemory.sequenceAdjusted, isTrue);
        expect(
          firstMemory.preferredVisualWeight,
          TravelBookVisualWeight.medium,
        );
        expect(firstMemory.textTreatment.promotesStoryLayout, isTrue);
      },
    );

    test('softens caption-heavy single streaks without breaking family', () {
      final plan = TravelBookBookPlan(
        includeIntro: false,
        includeMap: false,
        includeHighlights: false,
        chapters: [
          _chapterPlan(
            chapterKey: 'a',
            entryMode: TravelBookChapterEntryMode.none,
            style: TravelBookChapterStyle.storyLed,
            roles: const [
              TravelBookPageRole.chapterStory,
              TravelBookPageRole.chapterStory,
              TravelBookPageRole.chapterSupport,
            ],
          ),
        ],
        pageOutline: const [],
      );

      final composed = service.compose(plan: plan);
      final softened = composed.chapters.single.memoryPlans.last;
      expect(softened.sequenceAdjusted, isTrue);
      expect(softened.preferredFamily, TravelBookPageFamily.single);
      expect(softened.textTreatment.suppressesHero, isTrue);
    });

    test('adds breathing room after dense trio and quad streaks', () {
      final plan = TravelBookBookPlan(
        includeIntro: false,
        includeMap: false,
        includeHighlights: false,
        chapters: [
          _chapterPlan(
            chapterKey: 'a',
            entryMode: TravelBookChapterEntryMode.none,
            style: TravelBookChapterStyle.denseTravelLog,
            roles: const [
              TravelBookPageRole.chapterSupport,
              TravelBookPageRole.chapterSupport,
              TravelBookPageRole.chapterSupport,
            ],
            family: TravelBookPageFamily.quad,
          ),
        ],
        pageOutline: const [],
      );

      final composed = service.compose(plan: plan);
      final softened = composed.chapters.single.memoryPlans.last;
      expect(softened.sequenceAdjusted, isTrue);
      expect(softened.preferredVisualWeight, TravelBookVisualWeight.low);
      expect(softened.preferredFamily, TravelBookPageFamily.quad);
    });
  });
}

TravelBookChapterPlan _chapterPlan({
  required String chapterKey,
  required TravelBookChapterEntryMode entryMode,
  required TravelBookChapterStyle style,
  TravelBookPageFamily family = TravelBookPageFamily.single,
  List<TravelBookPageRole> roles = const [
    TravelBookPageRole.chapterPeak,
    TravelBookPageRole.chapterSupport,
  ],
}) {
  final memories = [
    for (var i = 0; i < roles.length; i++)
      SourceMemory(
        id: '$chapterKey-memory-$i',
        title: 'Memory $i',
        note: 'Note $i',
        date: DateTime(2026, 1, i + 1),
        placeName: 'Place $chapterKey',
      ),
  ];
  return TravelBookChapterPlan(
    input: TravelBookChapterPlannerInput(
      chapterKey: chapterKey,
      chapterIndex: 0,
      totalChapters: 3,
      chapterName: 'Chapter $chapterKey',
      countryName: 'Country',
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2026, 1, 2),
      memories: memories,
      heroMemoryId: memories.first.id,
      heroPhotoId: 'hero-$chapterKey',
      totalPhotos: roles.length,
      photoCountByMemory: {for (final memory in memories) memory.id: 1},
      averageNoteStrength: 70,
      peakPhotoScore: 85,
      densityProfile: TripDensityProfile.medium,
    ),
    storyDecision: TravelBookChapterStoryDecision(
      chapterKey: chapterKey,
      style: style,
      entryMode: entryMode,
      openerVariant: TravelBookLayoutVariant.sectionPhotoHeavy,
      peakMemoryId: memories.first.id,
      preferPeakHero: true,
      prefersTextLead: false,
      debugLabel: 'debug',
    ),
    memoryPlans: [
      for (var i = 0; i < roles.length; i++)
        TravelBookMemoryPlan(
          memoryId: memories[i].id,
          primaryRole: roles[i],
          textTreatment: TravelBookTextTreatment(
            displayTitle: 'Memory $i',
            excerpt: 'Excerpt',
            bodyText: 'Body',
            bodyEligible: true,
            fallbackHeadingSource: 'raw_title',
            mode: roles[i] == TravelBookPageRole.chapterPeak
                ? TravelBookTextMode.caption
                : TravelBookTextMode.editorial,
          ),
          preferHeroPromotion: roles[i] == TravelBookPageRole.chapterPeak,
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
          preferredVisualWeight: roles[i] == TravelBookPageRole.chapterPeak
              ? TravelBookVisualWeight.peak
              : TravelBookVisualWeight.medium,
          sequenceAdjusted: false,
          debugLabel: 'memory',
        ),
    ],
  );
}
