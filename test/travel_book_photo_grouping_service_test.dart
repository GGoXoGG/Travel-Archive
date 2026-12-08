import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_decision_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_grouping_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_relevance_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  const service = TravelBookPhotoGroupingService();

  test('pairs two portrait photos side-by-side on one page', () {
    expect(
      service.planAutomaticGroups(
        orderedPhotoIds: const ['a', 'b'],
        photoMetrics: _metrics(const [
          PhotoOrientation.portrait,
          PhotoOrientation.portrait,
        ]),
      ),
      const [
        ['a', 'b'],
      ],
    );
  });

  test('pairs two landscape photos on one stacked-capable page', () {
    expect(
      service.planAutomaticGroups(
        orderedPhotoIds: const ['a', 'b'],
        photoMetrics: _metrics(const [
          PhotoOrientation.landscape,
          PhotoOrientation.landscape,
        ]),
      ),
      const [
        ['a', 'b'],
      ],
    );
  });

  test('keeps four landscape photos together as an efficient grid', () {
    expect(
      service.planAutomaticGroups(
        orderedPhotoIds: const ['a', 'b', 'c', 'd'],
        photoMetrics: _metrics(const [
          PhotoOrientation.landscape,
          PhotoOrientation.landscape,
          PhotoOrientation.landscape,
          PhotoOrientation.landscape,
        ]),
      ),
      const [
        ['a', 'b', 'c', 'd'],
      ],
    );
  });

  test('narrative constraint can reserve a two-photo first page', () {
    final groups = service.planAutomaticGroups(
      orderedPhotoIds: const ['a', 'b', 'c', 'd'],
      photoMetrics: _metrics(const [
        PhotoOrientation.portrait,
        PhotoOrientation.portrait,
        PhotoOrientation.landscape,
        PhotoOrientation.landscape,
      ]),
      firstGroupMaxPhotos: 2,
      preferredFirstGroupSize: 2,
    );
    expect(groups.first, const ['a', 'b']);
    expect(groups.expand((group) => group).toList(), const [
      'a',
      'b',
      'c',
      'd',
    ]);
  });

  test(
    'measured first-group cost can prefer the narrative-compatible boundary',
    () {
      final groups = service.planAutomaticGroups(
        orderedPhotoIds: const ['a', 'b', 'c', 'd'],
        photoMetrics: _metrics(const [
          PhotoOrientation.landscape,
          PhotoOrientation.landscape,
          PhotoOrientation.landscape,
          PhotoOrientation.landscape,
        ]),
        firstGroupMaxPhotos: 3,
        preferredFirstGroupSize: 3,
        firstGroupCostAdjustment: (photoIds) {
          // Simulate measured narrative feasibility: three photos would force a
          // separate text page while the first two can carry the opening prose.
          if (photoIds.length == 3) return 8.0;
          if (photoIds.length == 2) return -1.0;
          return 0.0;
        },
      );

      expect(groups.first, const ['a', 'b']);
      expect(groups.expand((group) => group).toList(), const [
        'a',
        'b',
        'c',
        'd',
      ]);
    },
  );

  test('deduplicates IDs without changing author order', () {
    final groups = service.planAutomaticGroups(
      orderedPhotoIds: const ['a', 'b', 'a', 'c'],
      photoMetrics: _metrics(const [
        PhotoOrientation.landscape,
        PhotoOrientation.landscape,
        PhotoOrientation.portrait,
      ]),
    );
    expect(groups.expand((group) => group).toList(), const ['a', 'b', 'c']);
  });

  test('actual aspect ratios participate in the no-crop grouping cost', () {
    final groups = service.planAutomaticGroups(
      orderedPhotoIds: const ['a', 'b', 'c'],
      photoMetrics: const {
        'a': PhotoMetrics(
          photoId: 'a',
          width: 3000,
          height: 1000,
          orientation: PhotoOrientation.panorama,
        ),
        'b': PhotoMetrics(
          photoId: 'b',
          width: 900,
          height: 1600,
          orientation: PhotoOrientation.portrait,
        ),
        'c': PhotoMetrics(
          photoId: 'c',
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape,
        ),
      },
    );
    expect(groups.expand((group) => group).toList(), const ['a', 'b', 'c']);
    expect(groups.every((group) => group.length <= 6), isTrue);
  });

  test('never creates a page larger than the six-photo renderer contract', () {
    final ids = List.generate(13, (index) => 'p$index');
    final metrics = <String, PhotoMetrics>{
      for (final id in ids)
        id: PhotoMetrics(
          photoId: id,
          width: 1600,
          height: 1000,
          orientation: PhotoOrientation.landscape,
        ),
    };
    final groups = service.planAutomaticGroups(
      orderedPhotoIds: ids,
      photoMetrics: metrics,
    );
    expect(
      groups.every((group) => group.isNotEmpty && group.length <= 6),
      isTrue,
    );
    expect(groups.expand((group) => group).toList(), ids);
  });

  test(
    'page-boundary scoring forwards photo relevance to the layout decision',
    () {
      final spy = _RelevanceSpyLayoutDecisionService();
      final grouping = TravelBookPhotoGroupingService(layoutDecision: spy);
      final relevance = <String, PhotoRelevanceMetrics>{
        'b': _relevance(score: 12, screenshot: true),
      };

      grouping.planAutomaticGroups(
        orderedPhotoIds: const ['a', 'b', 'c'],
        photoMetrics: _metrics(const [
          PhotoOrientation.landscape,
          PhotoOrientation.landscape,
          PhotoOrientation.portrait,
        ]),
        relevance: relevance,
      );

      expect(spy.sawRelevance, isTrue);
      expect(spy.seenPhotoIds, contains('b'));
    },
  );
}

Map<String, PhotoMetrics> _metrics(List<PhotoOrientation> orientations) {
  final ids = ['a', 'b', 'c', 'd', 'e', 'f'];
  return <String, PhotoMetrics>{
    for (var index = 0; index < orientations.length; index++)
      ids[index]: PhotoMetrics(
        photoId: ids[index],
        width: orientations[index] == PhotoOrientation.portrait ? 900 : 1600,
        height: orientations[index] == PhotoOrientation.portrait ? 1600 : 1000,
        orientation: orientations[index],
      ),
  };
}

PhotoRelevanceMetrics _relevance({
  required double score,
  bool screenshot = false,
  bool document = false,
}) {
  return PhotoRelevanceMetrics(
    contextScore: 0,
    chapterCohesionScore: 0,
    naturalPhotoBoost: 0,
    screenshotPenalty: screenshot ? 20 : 0,
    documentPenalty: document ? 20 : 0,
    outlierPenalty: 0,
    finalScore: score,
    isLikelyScreenshot: screenshot,
    isLikelyDocument: document,
    pixelSignals: const PhotoPixelSignals(
      meanSaturation: 0,
      brightnessStdDev: 0,
      edgeDensity: 0,
      flatRegionRatio: 0,
      whiteCoverage: 0,
      dominantColorShare: 0,
    ),
  );
}

class _RelevanceSpyLayoutDecisionService
    extends TravelBookMemoryLayoutDecisionService {
  bool sawRelevance = false;
  final Set<String> seenPhotoIds = <String>{};

  @override
  TravelBookMemoryLayoutDecision resolve({
    required List<String> photoIds,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoRelevanceMetrics> relevance =
        const <String, PhotoRelevanceMetrics>{},
    bool preserveOrder = false,
    String? preferredLeadPhotoId,
    TravelBookLayoutVariant? preferredVariant,
    bool requirePreferredVariant = false,
    String? preferredPlanId,
    bool requirePreferredPlanId = false,
    TravelBookLayoutVariant? rhythmVariantToAvoid,
    int rhythmRepeatCount = 0,
  }) {
    if (relevance.isNotEmpty) sawRelevance = true;
    seenPhotoIds.addAll(relevance.keys);
    return super.resolve(
      photoIds: photoIds,
      photoMetrics: photoMetrics,
      relevance: relevance,
      preserveOrder: preserveOrder,
      preferredLeadPhotoId: preferredLeadPhotoId,
      preferredVariant: preferredVariant,
      requirePreferredVariant: requirePreferredVariant,
      preferredPlanId: preferredPlanId,
      requirePreferredPlanId: requirePreferredPlanId,
      rhythmVariantToAvoid: rhythmVariantToAvoid,
      rhythmRepeatCount: rhythmRepeatCount,
    );
  }
}
