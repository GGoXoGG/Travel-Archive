import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

import '../domain/travel_book_types.dart';
import 'travel_book_source_service.dart';

class PhotoPixelSignals {
  final double meanSaturation;
  final double brightnessStdDev;
  final double edgeDensity;
  final double flatRegionRatio;
  final double whiteCoverage;
  final double dominantColorShare;

  const PhotoPixelSignals({
    required this.meanSaturation,
    required this.brightnessStdDev,
    required this.edgeDensity,
    required this.flatRegionRatio,
    required this.whiteCoverage,
    required this.dominantColorShare,
  });
}

class PhotoRelevanceMetrics {
  final double contextScore;
  final double chapterCohesionScore;
  final double naturalPhotoBoost;
  final double screenshotPenalty;
  final double documentPenalty;
  final double outlierPenalty;
  final double finalScore;
  final bool isLikelyScreenshot;
  final bool isLikelyDocument;
  final PhotoPixelSignals pixelSignals;

  const PhotoRelevanceMetrics({
    required this.contextScore,
    required this.chapterCohesionScore,
    required this.naturalPhotoBoost,
    required this.screenshotPenalty,
    required this.documentPenalty,
    required this.outlierPenalty,
    required this.finalScore,
    required this.isLikelyScreenshot,
    required this.isLikelyDocument,
    required this.pixelSignals,
  });
}

class TravelBookPhotoRelevanceCandidate {
  final SourcePhoto photo;
  final SourceMemory memory;
  final PhotoMetrics metrics;
  final String chapterKey;

  const TravelBookPhotoRelevanceCandidate({
    required this.photo,
    required this.memory,
    required this.metrics,
    required this.chapterKey,
  });
}

class TravelBookPhotoRelevanceService {
  static const _sampleLongestSide = 96;

  const TravelBookPhotoRelevanceService();

  Map<String, PhotoRelevanceMetrics> scorePhotos({
    required List<TravelBookPhotoRelevanceCandidate> candidates,
    Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId,
  }) {
    if (candidates.isEmpty) return const {};

    final signalsByPhotoId = <String, PhotoPixelSignals>{
      ...?pixelSignalsByPhotoId,
    };
    for (final candidate in candidates) {
      signalsByPhotoId.putIfAbsent(
        candidate.photo.id,
        () => _extractSignals(
          candidate.photo.thumbnailPath ?? candidate.photo.localPath,
        ),
      );
    }

    final byChapter = <String, List<TravelBookPhotoRelevanceCandidate>>{};
    for (final candidate in candidates) {
      byChapter.putIfAbsent(candidate.chapterKey, () => []).add(candidate);
    }

    final chapterMedians = <String, PhotoPixelSignals>{};
    final chapterMedianTimes = <String, DateTime>{};
    for (final entry in byChapter.entries) {
      final chapterSignals = entry.value
          .map((candidate) => signalsByPhotoId[candidate.photo.id]!)
          .toList(growable: false);
      chapterMedians[entry.key] = _medianSignals(chapterSignals);
      chapterMedianTimes[entry.key] = _medianTime(
        entry.value.map((candidate) => candidate.photo.createdAt).toList(),
      );
    }

    final relevanceByPhotoId = <String, PhotoRelevanceMetrics>{};
    for (final candidate in candidates) {
      final signals = signalsByPhotoId[candidate.photo.id]!;
      final chapterMedian = chapterMedians[candidate.chapterKey]!;
      final chapterMedianTime = chapterMedianTimes[candidate.chapterKey]!;

      final contextScore = _computeContextScore(candidate, chapterMedianTime);
      final chapterCohesionScore = _computeChapterCohesionScore(
        signals,
        chapterMedian,
      );
      final naturalPhotoBoost = _computeNaturalPhotoBoost(signals);
      final screenshotPenalty = _computeScreenshotPenalty(
        signals: signals,
        aspectRatio: candidate.metrics.aspectRatio,
      );
      final documentPenalty = _computeDocumentPenalty(signals);
      final outlierPenalty = _computeOutlierPenalty(
        chapterCohesionScore: chapterCohesionScore,
        candidate: candidate,
        chapterMedianTime: chapterMedianTime,
      );
      var finalScore =
          (28 +
                  contextScore +
                  chapterCohesionScore +
                  naturalPhotoBoost -
                  screenshotPenalty -
                  documentPenalty -
                  outlierPenalty)
              .toDouble();
      if (screenshotPenalty >= 20) {
        finalScore = math.min(finalScore, 42);
      } else if (screenshotPenalty >= 12) {
        finalScore = math.min(finalScore, 50);
      }
      if (documentPenalty >= 18) {
        finalScore = math.min(finalScore, 38);
      } else if (documentPenalty >= 10) {
        finalScore = math.min(finalScore, 46);
      }
      finalScore = finalScore.clamp(0, 100).toDouble();

      relevanceByPhotoId[candidate.photo.id] = PhotoRelevanceMetrics(
        contextScore: contextScore,
        chapterCohesionScore: chapterCohesionScore,
        naturalPhotoBoost: naturalPhotoBoost,
        screenshotPenalty: screenshotPenalty,
        documentPenalty: documentPenalty,
        outlierPenalty: outlierPenalty,
        finalScore: finalScore,
        isLikelyScreenshot: screenshotPenalty >= 12,
        isLikelyDocument: documentPenalty >= 10,
        pixelSignals: signals,
      );
    }

    return relevanceByPhotoId;
  }

  double computeScreenshotPenalty({
    required PhotoPixelSignals signals,
    required double aspectRatio,
  }) => _computeScreenshotPenalty(signals: signals, aspectRatio: aspectRatio);

  double computeDocumentPenalty(PhotoPixelSignals signals) =>
      _computeDocumentPenalty(signals);

  PhotoPixelSignals extractSignals(String path) => _extractSignals(path);

  /// Pure worker entry point. Production schedules this method away from the
  /// UI isolate; tests may continue using [scorePhotos] synchronously.
  static Map<String, PhotoPixelSignals> extractSignalsForPaths(
    Map<String, String> pathByPhotoId,
  ) {
    const service = TravelBookPhotoRelevanceService();
    return <String, PhotoPixelSignals>{
      for (final entry in pathByPhotoId.entries)
        entry.key: service._extractSignals(entry.value),
    };
  }

  /// Isolate entry point. The input and output contain only sendable maps,
  /// strings and numbers; domain objects are reconstructed on the UI isolate.
  static Object? extractSignalsWorker(Object? message) {
    final rawPaths = message as Map<Object?, Object?>;
    final paths = <String, String>{
      for (final entry in rawPaths.entries)
        entry.key as String: entry.value as String,
    };
    final signals = extractSignalsForPaths(paths);
    return <String, Object?>{
      for (final entry in signals.entries)
        entry.key: <String, double>{
          'meanSaturation': entry.value.meanSaturation,
          'brightnessStdDev': entry.value.brightnessStdDev,
          'edgeDensity': entry.value.edgeDensity,
          'flatRegionRatio': entry.value.flatRegionRatio,
          'whiteCoverage': entry.value.whiteCoverage,
          'dominantColorShare': entry.value.dominantColorShare,
        },
    };
  }

  static Map<String, PhotoPixelSignals> decodeSignalsWorkerResult(
    Object? message,
  ) {
    final rawSignals = message as Map<Object?, Object?>;
    return <String, PhotoPixelSignals>{
      for (final entry in rawSignals.entries)
        entry.key as String: _decodePixelSignals(
          entry.value as Map<Object?, Object?>,
        ),
    };
  }

  static PhotoPixelSignals _decodePixelSignals(Map<Object?, Object?> raw) {
    double value(String key) => (raw[key]! as num).toDouble();
    return PhotoPixelSignals(
      meanSaturation: value('meanSaturation'),
      brightnessStdDev: value('brightnessStdDev'),
      edgeDensity: value('edgeDensity'),
      flatRegionRatio: value('flatRegionRatio'),
      whiteCoverage: value('whiteCoverage'),
      dominantColorShare: value('dominantColorShare'),
    );
  }

  double _computeContextScore(
    TravelBookPhotoRelevanceCandidate candidate,
    DateTime chapterMedianTime,
  ) {
    final memoryDiffMinutes = candidate.photo.createdAt
        .difference(candidate.memory.date)
        .inMinutes
        .abs();
    double timeScore;
    if (memoryDiffMinutes <= 30) {
      timeScore = 20;
    } else if (memoryDiffMinutes <= 6 * 60) {
      timeScore = 16;
    } else if (memoryDiffMinutes <= 24 * 60) {
      timeScore = 10;
    } else {
      timeScore = 4;
    }

    var placeScore = 0.0;
    if (candidate.memory.poiName != null &&
        candidate.memory.poiName!.trim().isNotEmpty) {
      placeScore += 8;
    }
    if (candidate.memory.placeName != null &&
        candidate.memory.placeName!.trim().isNotEmpty) {
      placeScore += 5;
    }

    final chapterDiffHours = candidate.photo.createdAt
        .difference(chapterMedianTime)
        .inHours
        .abs();
    final chapterFit = chapterDiffHours <= 6
        ? 7.0
        : chapterDiffHours <= 24
        ? 4.0
        : 1.0;

    return (timeScore + placeScore + chapterFit).clamp(0, 35).toDouble();
  }

  double _computeChapterCohesionScore(
    PhotoPixelSignals signals,
    PhotoPixelSignals median,
  ) {
    final distance =
        ((signals.meanSaturation - median.meanSaturation).abs() * 1.6) +
        ((signals.brightnessStdDev - median.brightnessStdDev).abs() * 2.2) +
        ((signals.edgeDensity - median.edgeDensity).abs() * 2.0) +
        ((signals.flatRegionRatio - median.flatRegionRatio).abs() * 1.8) +
        ((signals.whiteCoverage - median.whiteCoverage).abs() * 1.8) +
        ((signals.dominantColorShare - median.dominantColorShare).abs() * 1.4);
    final score = 25 - (distance * 18);
    return score.clamp(0, 25).toDouble();
  }

  double _computeNaturalPhotoBoost(PhotoPixelSignals signals) {
    var score = 0.0;
    if (signals.meanSaturation >= 0.14 && signals.meanSaturation <= 0.68) {
      score += 4;
    }
    if (signals.brightnessStdDev >= 0.08 && signals.brightnessStdDev <= 0.28) {
      score += 3;
    }
    if (signals.flatRegionRatio < 0.58) {
      score += 2;
    }
    if (signals.whiteCoverage < 0.32) {
      score += 1;
    }
    return score.clamp(0, 10).toDouble();
  }

  double _computeScreenshotPenalty({
    required PhotoPixelSignals signals,
    required double aspectRatio,
  }) {
    var matches = 0;
    final hasLargeFlatRegions = signals.flatRegionRatio > 0.68;
    final hasDominantUiColor = signals.dominantColorShare > 0.28;
    if (hasLargeFlatRegions) matches++;
    if (hasDominantUiColor) matches++;
    if (signals.edgeDensity < 0.07 || signals.edgeDensity > 0.30) matches++;
    if (signals.meanSaturation < 0.16) matches++;
    if (signals.whiteCoverage > 0.28) matches++;
    if (aspectRatio > 1.9 || aspectRatio < 0.6) matches++;
    if (matches >= 4 && (hasLargeFlatRegions || hasDominantUiColor)) return 20;
    if (matches >= 3 && (hasLargeFlatRegions || hasDominantUiColor)) return 12;
    return 0;
  }

  double _computeDocumentPenalty(PhotoPixelSignals signals) {
    var matches = 0;
    if (signals.whiteCoverage > 0.52) matches++;
    if (signals.meanSaturation < 0.10) matches++;
    if (signals.flatRegionRatio > 0.60) matches++;
    if (signals.edgeDensity >= 0.02 && signals.edgeDensity <= 0.14) matches++;
    if (signals.dominantColorShare > 0.22) matches++;
    if (matches >= 4) return 18;
    if (matches == 3) return 10;
    return 0;
  }

  double _computeOutlierPenalty({
    required double chapterCohesionScore,
    required TravelBookPhotoRelevanceCandidate candidate,
    required DateTime chapterMedianTime,
  }) {
    final chapterDiffHours = candidate.photo.createdAt
        .difference(chapterMedianTime)
        .inHours
        .abs();
    if (chapterCohesionScore < 8 || chapterDiffHours > 36) {
      return 14;
    }
    if (chapterCohesionScore < 14 || chapterDiffHours > 18) {
      return 8;
    }
    return 0;
  }

  PhotoPixelSignals _extractSignals(String path) {
    try {
      final file = File(path);
      if (!file.existsSync()) {
        return _fallbackSignals();
      }
      final bytes = file.readAsBytesSync();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        return _fallbackSignals();
      }
      final resized = img.copyResize(
        decoded,
        width: decoded.width >= decoded.height ? _sampleLongestSide : null,
        height: decoded.height > decoded.width ? _sampleLongestSide : null,
        interpolation: img.Interpolation.average,
      );
      return _signalsFromImage(resized);
    } catch (_) {
      return _fallbackSignals();
    }
  }

  PhotoPixelSignals _signalsFromImage(img.Image image) {
    final width = image.width;
    final height = image.height;
    final luminances = <double>[];
    final bucketCounts = <int, int>{};
    var saturationSum = 0.0;
    var edgeCount = 0;
    var flatCount = 0;
    var whiteCount = 0;
    var totalNeighbors = 0;

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = image.getPixel(x, y);
        final r = pixel.r / 255.0;
        final g = pixel.g / 255.0;
        final b = pixel.b / 255.0;
        final maxChannel = math.max(r, math.max(g, b));
        final minChannel = math.min(r, math.min(g, b));
        final delta = maxChannel - minChannel;
        final saturation = maxChannel == 0 ? 0.0 : delta / maxChannel;
        final luminance = (0.2126 * r) + (0.7152 * g) + (0.0722 * b);

        saturationSum += saturation;
        luminances.add(luminance);
        if (luminance > 0.92 && saturation < 0.12) {
          whiteCount++;
        }

        final rq = (r * 4).floor().clamp(0, 3);
        final gq = (g * 4).floor().clamp(0, 3);
        final bq = (b * 4).floor().clamp(0, 3);
        final bucket = (rq << 4) | (gq << 2) | bq;
        bucketCounts[bucket] = (bucketCounts[bucket] ?? 0) + 1;

        if (x < width - 1) {
          final neighbor = image.getPixel(x + 1, y);
          final diff = _pixelDiff(pixel, neighbor);
          totalNeighbors++;
          if (diff > 0.18) {
            edgeCount++;
          } else if (diff < 0.04) {
            flatCount++;
          }
        }
        if (y < height - 1) {
          final neighbor = image.getPixel(x, y + 1);
          final diff = _pixelDiff(pixel, neighbor);
          totalNeighbors++;
          if (diff > 0.18) {
            edgeCount++;
          } else if (diff < 0.04) {
            flatCount++;
          }
        }
      }
    }

    final meanLuminance =
        luminances.reduce((a, b) => a + b) / luminances.length;
    final variance =
        luminances.fold<double>(
          0,
          (sum, value) => sum + math.pow(value - meanLuminance, 2),
        ) /
        luminances.length;
    final dominantColorShare = bucketCounts.values.isEmpty
        ? 0.0
        : bucketCounts.values.reduce(math.max) / (width * height);

    return PhotoPixelSignals(
      meanSaturation: saturationSum / (width * height),
      brightnessStdDev: math.sqrt(variance),
      edgeDensity: totalNeighbors == 0 ? 0 : edgeCount / totalNeighbors,
      flatRegionRatio: totalNeighbors == 0 ? 0 : flatCount / totalNeighbors,
      whiteCoverage: whiteCount / (width * height),
      dominantColorShare: dominantColorShare,
    );
  }

  double _pixelDiff(img.Pixel a, img.Pixel b) {
    final dr = (a.r - b.r).abs() / 255.0;
    final dg = (a.g - b.g).abs() / 255.0;
    final db = (a.b - b.b).abs() / 255.0;
    return (dr + dg + db) / 3.0;
  }

  PhotoPixelSignals _medianSignals(List<PhotoPixelSignals> values) {
    double median(Iterable<double> input) {
      final sorted = input.toList()..sort();
      if (sorted.isEmpty) return 0;
      return sorted[sorted.length ~/ 2];
    }

    return PhotoPixelSignals(
      meanSaturation: median(values.map((value) => value.meanSaturation)),
      brightnessStdDev: median(values.map((value) => value.brightnessStdDev)),
      edgeDensity: median(values.map((value) => value.edgeDensity)),
      flatRegionRatio: median(values.map((value) => value.flatRegionRatio)),
      whiteCoverage: median(values.map((value) => value.whiteCoverage)),
      dominantColorShare: median(
        values.map((value) => value.dominantColorShare),
      ),
    );
  }

  DateTime _medianTime(List<DateTime> values) {
    final sorted = values.toList()..sort();
    return sorted[sorted.length ~/ 2];
  }

  PhotoPixelSignals _fallbackSignals() {
    return const PhotoPixelSignals(
      meanSaturation: 0.18,
      brightnessStdDev: 0.12,
      edgeDensity: 0.1,
      flatRegionRatio: 0.34,
      whiteCoverage: 0.12,
      dominantColorShare: 0.18,
    );
  }
}
