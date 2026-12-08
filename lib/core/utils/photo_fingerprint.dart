/// Photo fingerprint generator for dedup.
///
/// Fingerprint is a deterministic string that uniquely identifies a photo.
/// Same photo scanned twice → same fingerprint → skip insert.
class PhotoFingerprint {
  /// Generate fingerprint from photo metadata.
  ///
  /// With GPS coords (≈100m precision):
  ///   "assetId|takenAt|lat3dec|lon3dec"
  ///
  /// Without GPS coords:
  ///   "assetId|takenAt"
  static String generate({
    required String assetId,
    required int takenAt,
    double? lat,
    double? lon,
  }) {
    if (lat != null && lon != null) {
      // Round to 3 decimals ≈ 100m precision
      final latRound = lat.toStringAsFixed(3);
      final lonRound = lon.toStringAsFixed(3);
      return '$assetId|$takenAt|$latRound|$lonRound';
    }
    return '$assetId|$takenAt';
  }
}
