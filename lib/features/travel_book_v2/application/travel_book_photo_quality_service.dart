import '../domain/travel_book_types.dart';
import 'travel_book_source_service.dart';

class TravelBookQualityTuning {
  static const double heroMinScore = 60;
  static const double heroCaptionMinScore = 45;
  static const double supportingMinScore = 30;
  static const double multiPhotoHeroCombinedMinScore = 86;
  static const double multiPhotoHeroRelevanceMinScore = 80;
  static const double multiPhotoHeroQualityMinScore = 72;
  static const double multiPhotoHeroLeadGapMinScore = 18;
  static const double multiPhotoHeroSecondBestMaxScore = 46;
  static const double duoPrimaryMinScore = 58;
  static const double duoSecondaryMinScore = 50;
  static const double duoFallbackMinScore = 42;
  static const double trioPrimaryMinScore = 58;
  static const double trioSecondaryMinScore = 50;
  static const double trioTertiaryMinScore = 42;
  static const double quadPrimaryMinScore = 60;
  static const double quadSecondaryMinScore = 52;
  static const double quadTertiaryMinScore = 46;
  static const double quadQuaternaryMinScore = 42;
  static const double highlightStrictMinScore = 58;
  static const double highlightFallbackMinScore = 46;

  static const int burstWindowSeconds = 120;
  static const int duplicateWindowSeconds = 90;
  static const int timestampNearSeconds = 30;
  static const int timestampCloseSeconds = 90;

  static const double timestampPenaltyWeight = 0.5;
  static const double asymmetryGap = 15;

  const TravelBookQualityTuning._();
}

class PhotoQualityMetrics {
  final int width;
  final int height;
  final double aspectRatio;
  final bool isPortrait;
  final bool isLandscape;
  final double resolutionScore;
  final double aspectSuitabilityScore;
  final double timestampUniquenessPenalty;
  final double burstPenalty;
  final double duplicatePenalty;
  final double finalScore;

  const PhotoQualityMetrics({
    required this.width,
    required this.height,
    required this.aspectRatio,
    required this.isPortrait,
    required this.isLandscape,
    required this.resolutionScore,
    required this.aspectSuitabilityScore,
    required this.timestampUniquenessPenalty,
    required this.burstPenalty,
    required this.duplicatePenalty,
    required this.finalScore,
  });
}

class TravelBookPhotoQualityCandidate {
  final SourcePhoto photo;
  final PhotoMetrics metrics;
  final String? placeKey;

  const TravelBookPhotoQualityCandidate({
    required this.photo,
    required this.metrics,
    this.placeKey,
  });
}

class TravelBookPhotoQualityService {
  const TravelBookPhotoQualityService();

  double computeResolutionScore(int width, int height) {
    final pixels = width * height;
    if (pixels >= 3000000) return 25;
    if (pixels >= 2000000) return 20;
    if (pixels >= 1200000) return 15;
    if (pixels >= 600000) return 10;
    return 4;
  }

  double computeAspectSuitabilityScore(double aspectRatio) {
    if (aspectRatio >= 0.75 && aspectRatio <= 1.8) return 20;
    if (aspectRatio >= 0.56 && aspectRatio <= 2.2) return 14;
    return 6;
  }

  double computeTimestampUniquenessPenalty(Duration? nearestGap) {
    if (nearestGap == null) return 0;
    final seconds = nearestGap.inSeconds.abs();
    if (seconds <= TravelBookQualityTuning.timestampNearSeconds) {
      return 4 * TravelBookQualityTuning.timestampPenaltyWeight;
    }
    if (seconds <= TravelBookQualityTuning.timestampCloseSeconds) {
      return 2 * TravelBookQualityTuning.timestampPenaltyWeight;
    }
    return 0;
  }

  double computeBurstPenalty(int clusterSize, int rankWithinCluster) {
    if (clusterSize <= 2) return 0;
    if (rankWithinCluster == 0) return 0;
    if (rankWithinCluster == 1) return 6;
    if (rankWithinCluster == 2) return 10;
    return 14;
  }

  double computeDuplicatePenalty({
    required bool sameMinute,
    required bool sameDimensions,
    required bool sameMemory,
    required bool samePlace,
  }) {
    var matches = 0;
    if (sameMinute) matches++;
    if (sameDimensions) matches++;
    if (sameMemory) matches++;
    if (samePlace) matches++;

    if (matches >= 4) return 15;
    if (matches == 3) return 10;
    if (matches == 2) return 6;
    return 0;
  }

  double computeFinalPhotoQualityScore({
    required double resolutionScore,
    required double aspectSuitabilityScore,
    required double timestampUniquenessPenalty,
    required double burstPenalty,
    required double duplicatePenalty,
  }) {
    final raw =
        40 +
        resolutionScore +
        aspectSuitabilityScore -
        timestampUniquenessPenalty -
        burstPenalty -
        duplicatePenalty;
    return raw.clamp(0, 100).toDouble();
  }

  Map<String, PhotoQualityMetrics> scorePhotos({
    required List<TravelBookPhotoQualityCandidate> candidates,
  }) {
    final metricsByPhotoId = <String, PhotoQualityMetrics>{};
    if (candidates.isEmpty) return metricsByPhotoId;

    final byMemory = <String, List<TravelBookPhotoQualityCandidate>>{};
    for (final candidate in candidates) {
      byMemory.putIfAbsent(candidate.photo.memoryId, () => []).add(candidate);
    }

    for (final entry in byMemory.entries) {
      final memoryCandidates =
          List<TravelBookPhotoQualityCandidate>.from(entry.value)..sort((a, b) {
            final byCreatedAt = a.photo.createdAt.compareTo(b.photo.createdAt);
            if (byCreatedAt != 0) return byCreatedAt;
            return a.photo.id.compareTo(b.photo.id);
          });

      final intrinsicScores = <String, double>{
        for (final candidate in memoryCandidates)
          candidate.photo.id:
              computeResolutionScore(
                candidate.metrics.width,
                candidate.metrics.height,
              ) +
              computeAspectSuitabilityScore(candidate.metrics.aspectRatio),
      };

      final timestampPenalties = <String, double>{};
      for (var i = 0; i < memoryCandidates.length; i++) {
        Duration? nearestGap;
        if (i > 0) {
          nearestGap = memoryCandidates[i].photo.createdAt.difference(
            memoryCandidates[i - 1].photo.createdAt,
          );
        }
        if (i < memoryCandidates.length - 1) {
          final nextGap = memoryCandidates[i + 1].photo.createdAt.difference(
            memoryCandidates[i].photo.createdAt,
          );
          if (nearestGap == null || nextGap.abs() < nearestGap.abs()) {
            nearestGap = nextGap;
          }
        }
        timestampPenalties[memoryCandidates[i].photo.id] =
            computeTimestampUniquenessPenalty(nearestGap);
      }

      final burstPenalties = <String, double>{
        for (final candidate in memoryCandidates) candidate.photo.id: 0,
      };
      for (final cluster in _buildBurstClusters(memoryCandidates)) {
        if (cluster.length <= 2) continue;
        final ranked = List<TravelBookPhotoQualityCandidate>.from(cluster)
          ..sort((a, b) {
            final byIntrinsic = (intrinsicScores[b.photo.id] ?? 0).compareTo(
              intrinsicScores[a.photo.id] ?? 0,
            );
            if (byIntrinsic != 0) return byIntrinsic;
            final byCreatedAt = a.photo.createdAt.compareTo(b.photo.createdAt);
            if (byCreatedAt != 0) return byCreatedAt;
            return a.photo.id.compareTo(b.photo.id);
          });
        for (var rank = 0; rank < ranked.length; rank++) {
          burstPenalties[ranked[rank].photo.id] = computeBurstPenalty(
            ranked.length,
            rank,
          );
        }
      }

      final duplicatePenalties = <String, double>{
        for (final candidate in memoryCandidates) candidate.photo.id: 0,
      };
      final rankedForDuplicates =
          List<TravelBookPhotoQualityCandidate>.from(memoryCandidates)..sort((
            a,
            b,
          ) {
            final byIntrinsic = (intrinsicScores[b.photo.id] ?? 0).compareTo(
              intrinsicScores[a.photo.id] ?? 0,
            );
            if (byIntrinsic != 0) return byIntrinsic;
            final byCreatedAt = a.photo.createdAt.compareTo(b.photo.createdAt);
            if (byCreatedAt != 0) return byCreatedAt;
            return a.photo.id.compareTo(b.photo.id);
          });

      for (var i = 0; i < rankedForDuplicates.length; i++) {
        final candidate = rankedForDuplicates[i];
        var maxPenalty = 0.0;
        for (var j = 0; j < i; j++) {
          final stronger = rankedForDuplicates[j];
          final timeDiffSeconds = candidate.photo.createdAt
              .difference(stronger.photo.createdAt)
              .inSeconds
              .abs();
          final penalty = computeDuplicatePenalty(
            sameMinute: timeDiffSeconds <= 60,
            sameDimensions:
                candidate.metrics.width == stronger.metrics.width &&
                candidate.metrics.height == stronger.metrics.height,
            sameMemory: candidate.photo.memoryId == stronger.photo.memoryId,
            samePlace:
                candidate.placeKey != null &&
                candidate.placeKey == stronger.placeKey,
          );
          if (penalty > maxPenalty) {
            maxPenalty = penalty;
          }
        }
        duplicatePenalties[candidate.photo.id] = maxPenalty;
      }

      for (final candidate in memoryCandidates) {
        final resolutionScore = computeResolutionScore(
          candidate.metrics.width,
          candidate.metrics.height,
        );
        final aspectScore = computeAspectSuitabilityScore(
          candidate.metrics.aspectRatio,
        );
        final timestampPenalty = timestampPenalties[candidate.photo.id] ?? 0;
        final burstPenalty = burstPenalties[candidate.photo.id] ?? 0;
        final duplicatePenalty = duplicatePenalties[candidate.photo.id] ?? 0;

        metricsByPhotoId[candidate.photo.id] = PhotoQualityMetrics(
          width: candidate.metrics.width,
          height: candidate.metrics.height,
          aspectRatio: candidate.metrics.aspectRatio,
          isPortrait:
              candidate.metrics.orientation == PhotoOrientation.portrait,
          isLandscape:
              candidate.metrics.orientation == PhotoOrientation.landscape ||
              candidate.metrics.orientation == PhotoOrientation.panorama,
          resolutionScore: resolutionScore,
          aspectSuitabilityScore: aspectScore,
          timestampUniquenessPenalty: timestampPenalty,
          burstPenalty: burstPenalty,
          duplicatePenalty: duplicatePenalty,
          finalScore: computeFinalPhotoQualityScore(
            resolutionScore: resolutionScore,
            aspectSuitabilityScore: aspectScore,
            timestampUniquenessPenalty: timestampPenalty,
            burstPenalty: burstPenalty,
            duplicatePenalty: duplicatePenalty,
          ),
        );
      }
    }

    return metricsByPhotoId;
  }

  List<List<TravelBookPhotoQualityCandidate>> _buildBurstClusters(
    List<TravelBookPhotoQualityCandidate> candidates,
  ) {
    if (candidates.isEmpty) return const [];

    final clusters = <List<TravelBookPhotoQualityCandidate>>[];
    var current = <TravelBookPhotoQualityCandidate>[candidates.first];

    for (var i = 1; i < candidates.length; i++) {
      final candidate = candidates[i];
      final clusterStart = current.first.photo.createdAt;
      final diffSeconds = candidate.photo.createdAt
          .difference(clusterStart)
          .inSeconds;
      if (diffSeconds <= TravelBookQualityTuning.burstWindowSeconds) {
        current.add(candidate);
        continue;
      }

      clusters.add(current);
      current = <TravelBookPhotoQualityCandidate>[candidate];
    }

    clusters.add(current);
    return clusters;
  }
}
