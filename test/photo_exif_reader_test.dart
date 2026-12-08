import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:image/src/util/rational.dart';
import 'package:travel_archive/core/services/photo_exif_reader.dart';

void main() {
  group('PhotoExifReader', () {
    test('prefers DateTimeOriginal and reads signed GPS coordinates', () async {
      final exif = image.ExifData()
        ..exifIfd['DateTimeOriginal'] = image.IfdValueAscii(
          '2024:07:12 18:34:56',
        )
        ..gpsIfd['GPSLatitudeRef'] = image.IfdValueAscii('S')
        ..gpsIfd['GPSLatitude'] = image.IfdValueRational.list([
          Rational(33, 1),
          Rational(30, 1),
          Rational(0, 1),
        ])
        ..gpsIfd['GPSLongitudeRef'] = image.IfdValueAscii('W')
        ..gpsIfd['GPSLongitude'] = image.IfdValueRational.list([
          Rational(70, 1),
          Rational(15, 1),
          Rational(30, 1),
        ]);
      final bytes = image.injectJpgExif(
        image.encodeJpg(image.Image(width: 1, height: 1)),
        exif,
      );
      expect(bytes, isNotNull);

      final directory = await Directory.systemTemp.createTemp(
        'memory_map_exif_',
      );
      final file = File('${directory.path}/photo.jpg');
      await file.writeAsBytes(bytes!);
      addTearDown(() => directory.delete(recursive: true));

      final result = await const PhotoExifReader().read(file);

      expect(result.takenAt, DateTime(2024, 7, 12, 18, 34, 56));
      expect(result.latitude, closeTo(-33.5, 0.000001));
      expect(result.longitude, closeTo(-70.2583333333, 0.000001));
    });

    test('uses DateTimeDigitized when DateTimeOriginal is absent', () async {
      final exif = image.ExifData()
        ..exifIfd['DateTimeDigitized'] = image.IfdValueAscii(
          '2025:01:02 03:04:05',
        );
      final bytes = image.injectJpgExif(
        image.encodeJpg(image.Image(width: 1, height: 1)),
        exif,
      );
      expect(bytes, isNotNull);

      final directory = await Directory.systemTemp.createTemp(
        'memory_map_exif_',
      );
      final file = File('${directory.path}/photo.jpg');
      await file.writeAsBytes(bytes!);
      addTearDown(() => directory.delete(recursive: true));

      final result = await const PhotoExifReader().read(file);

      expect(result.takenAt, DateTime(2025, 1, 2, 3, 4, 5));
      expect(result.hasLocation, isFalse);
    });

    test('returns empty metadata for a non-JPEG file', () async {
      final directory = await Directory.systemTemp.createTemp(
        'memory_map_exif_',
      );
      final file = File('${directory.path}/photo.png');
      await file.writeAsBytes([0x89, 0x50, 0x4e, 0x47]);
      addTearDown(() => directory.delete(recursive: true));

      final result = await const PhotoExifReader().read(file);

      expect(result.takenAt, isNull);
      expect(result.hasLocation, isFalse);
    });
  });
}
