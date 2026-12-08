import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_relevance_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  group('TravelBookPhotoRelevanceService', () {
    late Directory tempDir;
    const service = TravelBookPhotoRelevanceService();

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('travel_book_relevance_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('screenshot-like synthetic image gets penalty', () async {
      final path = '${tempDir.path}/screenshot.png';
      final image = img.Image(width: 320, height: 220);
      img.fill(image, color: img.ColorRgb8(245, 245, 245));
      img.fillRect(
        image,
        x1: 20,
        y1: 20,
        x2: 300,
        y2: 60,
        color: img.ColorRgb8(30, 144, 255),
      );
      img.fillRect(
        image,
        x1: 20,
        y1: 80,
        x2: 300,
        y2: 120,
        color: img.ColorRgb8(235, 235, 235),
      );
      img.fillRect(
        image,
        x1: 20,
        y1: 140,
        x2: 300,
        y2: 180,
        color: img.ColorRgb8(230, 230, 230),
      );
      await File(path).writeAsBytes(img.encodePng(image));

      final metrics = service.scorePhotos(
        candidates: [
          _candidate(
            photoId: 'screen',
            path: path,
            memory: _memory('m1', 'Winnipeg'),
            chapterKey: 'c1',
            width: 320,
            height: 220,
          ),
        ],
      );

      expect(metrics['screen']!.screenshotPenalty, greaterThan(0));
    });

    test('document-like white page gets penalty', () async {
      final path = '${tempDir.path}/document.png';
      final image = img.Image(width: 320, height: 420);
      img.fill(image, color: img.ColorRgb8(250, 250, 246));
      for (var y = 30; y < 380; y += 24) {
        img.drawLine(
          image,
          x1: 24,
          y1: y,
          x2: 296,
          y2: y,
          color: img.ColorRgb8(120, 120, 120),
        );
      }
      await File(path).writeAsBytes(img.encodePng(image));

      final metrics = service.scorePhotos(
        candidates: [
          _candidate(
            photoId: 'doc',
            path: path,
            memory: _memory('m1', 'Rome'),
            chapterKey: 'c1',
            width: 320,
            height: 420,
          ),
        ],
      );

      expect(metrics['doc']!.documentPenalty, greaterThan(0));
    });

    test('natural photo candidate stays usable', () async {
      final path = '${tempDir.path}/photo.png';
      final image = img.Image(width: 320, height: 220);
      for (var y = 0; y < image.height; y++) {
        for (var x = 0; x < image.width; x++) {
          final r = 30 + ((x / image.width) * 120).round();
          final g = 70 + ((y / image.height) * 130).round();
          final b =
              120 + (((x + y) / (image.width + image.height)) * 100).round();
          image.setPixelRgb(x, y, r, g, b);
        }
      }
      await File(path).writeAsBytes(img.encodePng(image));

      final metrics = service.scorePhotos(
        candidates: [
          _candidate(
            photoId: 'natural',
            path: path,
            memory: _memory('m1', 'Istanbul'),
            chapterKey: 'c1',
            width: 320,
            height: 220,
          ),
        ],
      );

      expect(metrics['natural']!.isLikelyScreenshot, isFalse);
      expect(metrics['natural']!.isLikelyDocument, isFalse);
      expect(metrics['natural']!.finalScore, greaterThan(55));
    });

    test('chapter outlier scores lower than cohesive candidate', () async {
      final naturalA = '${tempDir.path}/natural_a.png';
      final naturalB = '${tempDir.path}/natural_b.png';
      final outlier = '${tempDir.path}/outlier.png';
      await File(
        naturalA,
      ).writeAsBytes(img.encodePng(_gradientImage(320, 220, 40, 90, 150)));
      await File(
        naturalB,
      ).writeAsBytes(img.encodePng(_gradientImage(320, 220, 50, 100, 160)));
      await File(outlier).writeAsBytes(img.encodePng(_documentImage(320, 420)));

      final metrics = service.scorePhotos(
        candidates: [
          _candidate(
            photoId: 'a',
            path: naturalA,
            memory: _memory('m1', 'Rome'),
            chapterKey: 'rome',
            width: 320,
            height: 220,
          ),
          _candidate(
            photoId: 'b',
            path: naturalB,
            memory: _memory('m2', 'Rome'),
            chapterKey: 'rome',
            width: 320,
            height: 220,
          ),
          _candidate(
            photoId: 'outlier',
            path: outlier,
            memory: _memory('m3', 'Rome'),
            chapterKey: 'rome',
            width: 320,
            height: 420,
          ),
        ],
      );

      expect(
        metrics['outlier']!.finalScore,
        lessThan(metrics['a']!.finalScore),
      );
      expect(metrics['outlier']!.outlierPenalty, greaterThan(0));
    });
  });
}

TravelBookPhotoRelevanceCandidate _candidate({
  required String photoId,
  required String path,
  required SourceMemory memory,
  required String chapterKey,
  required int width,
  required int height,
}) {
  return TravelBookPhotoRelevanceCandidate(
    photo: SourcePhoto(
      id: photoId,
      memoryId: memory.id,
      localPath: path,
      thumbnailPath: path,
      createdAt: memory.date,
    ),
    memory: memory,
    metrics: PhotoMetrics(
      photoId: photoId,
      width: width,
      height: height,
      orientation: PhotoOrientation.fromDimensions(width, height),
    ),
    chapterKey: chapterKey,
  );
}

SourceMemory _memory(String id, String placeName) {
  return SourceMemory(
    id: id,
    title: placeName,
    note: 'A valid note about the trip and the place.',
    date: DateTime(2024, 10, 12, 10, 30),
    placeName: placeName,
    countryName: 'Country',
  );
}

img.Image _gradientImage(
  int width,
  int height,
  int rBase,
  int gBase,
  int bBase,
) {
  final image = img.Image(width: width, height: height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      image.setPixelRgb(
        x,
        y,
        (rBase + ((x / width) * 70)).round(),
        (gBase + ((y / height) * 90)).round(),
        (bBase + (((x + y) / (width + height)) * 60)).round(),
      );
    }
  }
  return image;
}

img.Image _documentImage(int width, int height) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(250, 250, 246));
  for (var y = 24; y < height - 24; y += 18) {
    img.drawLine(
      image,
      x1: 18,
      y1: y,
      x2: width - 18,
      y2: y,
      color: img.ColorRgb8(120, 120, 120),
    );
  }
  return image;
}
