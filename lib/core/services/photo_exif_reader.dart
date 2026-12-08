import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as image;

/// Metadata that was read from the original photo file's EXIF block.
///
/// The reader is intentionally best-effort. A photo without EXIF, an
/// unsupported format, or an unreadable original must not prevent importing
/// the photo; callers fall back to the platform media-library values.
class PhotoExifMetadata {
  const PhotoExifMetadata({this.takenAt, this.latitude, this.longitude});

  final DateTime? takenAt;
  final double? latitude;
  final double? longitude;

  bool get hasLocation => latitude != null && longitude != null;
}

/// Reads the small EXIF header at the beginning of original JPEG files.
///
/// EXIF lives in JPEG APP1 segments near the start of the file, so reading a
/// bounded prefix avoids decoding or loading an entire camera image while a
/// user imports many photos. Non-JPEG assets simply return empty metadata and
/// retain the gallery-provided fallback.
class PhotoExifReader {
  const PhotoExifReader();

  static const int _maxHeaderBytes = 512 * 1024;

  Future<PhotoExifMetadata> read(File file) async {
    try {
      final bytes = await _readHeader(file);
      if (!_isJpeg(bytes)) return const PhotoExifMetadata();

      final exif = image.decodeJpgExif(bytes);
      if (exif == null || exif.isEmpty) return const PhotoExifMetadata();

      final takenAt = _readDate(exif);
      final location = _readLocation(exif);
      return PhotoExifMetadata(
        takenAt: takenAt,
        latitude: location?.$1,
        longitude: location?.$2,
      );
    } catch (_) {
      return const PhotoExifMetadata();
    }
  }

  Future<Uint8List> _readHeader(File file) async {
    final length = await file.length();
    if (length <= 0) return Uint8List(0);

    final byteCount = math.min(length, _maxHeaderBytes);
    final handle = await file.open(mode: FileMode.read);
    try {
      return await handle.read(byteCount);
    } finally {
      await handle.close();
    }
  }

  bool _isJpeg(Uint8List bytes) =>
      bytes.length >= 3 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff;

  DateTime? _readDate(image.ExifData exif) {
    final original = _parseExifDate(
      exif.exifIfd['DateTimeOriginal']?.toString(),
    );
    if (original != null) return original;
    return _parseExifDate(exif.exifIfd['DateTimeDigitized']?.toString());
  }

  DateTime? _parseExifDate(String? raw) {
    if (raw == null) return null;
    final match = RegExp(
      r'^(\d{4}):(\d{2}):(\d{2})\s+(\d{2}):(\d{2}):(\d{2})',
    ).firstMatch(raw.trim());
    if (match == null) return null;

    final values = List<int>.generate(
      6,
      (index) => int.parse(match.group(index + 1)!),
    );
    final year = values[0];
    final month = values[1];
    final day = values[2];
    final hour = values[3];
    final minute = values[4];
    final second = values[5];
    if (year == 0 ||
        month < 1 ||
        month > 12 ||
        day < 1 ||
        day > 31 ||
        hour > 23 ||
        minute > 59 ||
        second > 59) {
      return null;
    }
    final parsed = DateTime(year, month, day, hour, minute, second);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }

  (double, double)? _readLocation(image.ExifData exif) {
    final latitude = _degrees(exif.gpsIfd['GPSLatitude']);
    final longitude = _degrees(exif.gpsIfd['GPSLongitude']);
    if (latitude == null || longitude == null) return null;

    final latitudeRef = exif.gpsIfd['GPSLatitudeRef']
        ?.toString()
        .trim()
        .toUpperCase();
    final longitudeRef = exif.gpsIfd['GPSLongitudeRef']
        ?.toString()
        .trim()
        .toUpperCase();
    if (latitudeRef != 'N' && latitudeRef != 'S') return null;
    if (longitudeRef != 'E' && longitudeRef != 'W') return null;

    final signedLatitude = latitudeRef == 'S' ? -latitude : latitude;
    final signedLongitude = longitudeRef == 'W' ? -longitude : longitude;
    if (signedLatitude.abs() > 90 || signedLongitude.abs() > 180) return null;
    return (signedLatitude, signedLongitude);
  }

  double? _degrees(image.IfdValue? value) {
    if (value == null || value.length < 3) return null;
    final degrees = value.toDouble(0);
    final minutes = value.toDouble(1);
    final seconds = value.toDouble(2);
    if (!degrees.isFinite || !minutes.isFinite || !seconds.isFinite) {
      return null;
    }
    if (degrees < 0 ||
        minutes < 0 ||
        seconds < 0 ||
        minutes >= 60 ||
        seconds >= 60) {
      return null;
    }
    return degrees + (minutes / 60) + (seconds / 3600);
  }
}
