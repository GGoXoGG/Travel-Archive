import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_quality_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  group('TravelBookPhotoQualityService', () {
    const service = TravelBookPhotoQualityService();

    test('scores resolution buckets deterministically', () {
      expect(service.computeResolutionScore(2200, 1600), 25);
      expect(service.computeResolutionScore(2000, 1000), 20);
      expect(service.computeResolutionScore(1200, 1000), 15);
      expect(service.computeResolutionScore(1000, 700), 10);
      expect(service.computeResolutionScore(400, 400), 4);
    });

    test('scores aspect suitability buckets deterministically', () {
      expect(service.computeAspectSuitabilityScore(1.5), 20);
      expect(service.computeAspectSuitabilityScore(0.6), 14);
      expect(service.computeAspectSuitabilityScore(2.8), 6);
    });

    test('applies weighted timestamp uniqueness penalties', () {
      expect(
        service.computeTimestampUniquenessPenalty(const Duration(seconds: 10)),
        2,
      );
      expect(
        service.computeTimestampUniquenessPenalty(const Duration(seconds: 45)),
        1,
      );
      expect(
        service.computeTimestampUniquenessPenalty(const Duration(seconds: 120)),
        0,
      );
    });

    test('applies burst penalties to lower-ranked photos in a cluster', () {
      final scores = service.scorePhotos(
        candidates: [
          _candidate(
            photoId: 'best',
            createdAt: DateTime(2024, 10, 12, 8, 0, 0),
            width: 2200,
            height: 1600,
          ),
          _candidate(
            photoId: 'mid',
            createdAt: DateTime(2024, 10, 12, 8, 0, 30),
            width: 1600,
            height: 1200,
          ),
          _candidate(
            photoId: 'weak',
            createdAt: DateTime(2024, 10, 12, 8, 1, 0),
            width: 900,
            height: 600,
          ),
        ],
      );

      expect(scores['best']!.burstPenalty, 0);
      expect(scores['mid']!.burstPenalty, greaterThan(0));
      expect(
        scores['weak']!.burstPenalty,
        greaterThan(scores['mid']!.burstPenalty),
      );
    });

    test('adds duplicate penalty to weaker same-shot candidates', () {
      final scores = service.scorePhotos(
        candidates: [
          _candidate(
            photoId: 'strong',
            createdAt: DateTime(2024, 10, 12, 8, 0, 0),
            width: 2200,
            height: 1600,
            placeKey: 'istanbul',
          ),
          _candidate(
            photoId: 'dup',
            createdAt: DateTime(2024, 10, 12, 8, 0, 20),
            width: 2200,
            height: 1600,
            placeKey: 'istanbul',
          ),
        ],
      );

      expect(scores['strong']!.duplicatePenalty, 0);
      expect(scores['dup']!.duplicatePenalty, greaterThan(0));
      expect(scores['dup']!.finalScore, lessThan(scores['strong']!.finalScore));
    });

    test('clamps final score into the supported range', () {
      expect(
        service.computeFinalPhotoQualityScore(
          resolutionScore: 25,
          aspectSuitabilityScore: 20,
          timestampUniquenessPenalty: 0,
          burstPenalty: 0,
          duplicatePenalty: 0,
        ),
        inInclusiveRange(0, 100),
      );
      expect(
        service.computeFinalPhotoQualityScore(
          resolutionScore: 4,
          aspectSuitabilityScore: 6,
          timestampUniquenessPenalty: 50,
          burstPenalty: 40,
          duplicatePenalty: 30,
        ),
        0,
      );
    });
  });
}

TravelBookPhotoQualityCandidate _candidate({
  required String photoId,
  required DateTime createdAt,
  required int width,
  required int height,
  String? placeKey,
}) {
  return TravelBookPhotoQualityCandidate(
    photo: SourcePhoto(
      id: photoId,
      memoryId: 'memory-1',
      localPath: '/photos/$photoId.jpg',
      createdAt: createdAt,
    ),
    metrics: PhotoMetrics(
      photoId: photoId,
      width: width,
      height: height,
      orientation: PhotoOrientation.fromDimensions(width, height),
    ),
    placeKey: placeKey ?? 'memory-1',
  );
}
