import '../utils/photo_fingerprint.dart';

class MemoryPhotoInput {
  final String? assetId;
  final String? filePath;
  final int? takenAt;

  const MemoryPhotoInput._({
    required this.assetId,
    required this.filePath,
    required this.takenAt,
  });

  const MemoryPhotoInput.asset(String assetId, {int? takenAt})
    : this._(assetId: assetId, filePath: null, takenAt: takenAt);

  const MemoryPhotoInput.file(String filePath, {int? takenAt})
    : this._(assetId: null, filePath: filePath, takenAt: takenAt);

  bool get isAsset => assetId != null;

  bool get isFile => filePath != null;

  String get stableId => assetId ?? filePath!;

  String? get fingerprint {
    final id = assetId;
    final timestamp = takenAt;
    if (id == null || timestamp == null) return null;
    return PhotoFingerprint.generate(assetId: id, takenAt: timestamp);
  }
}
