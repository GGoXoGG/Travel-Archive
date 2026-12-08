import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/photo_library_service.dart';
import 'package:travel_archive/features/import/presentation/import_memories_screen.dart';

void main() {
  PhotoMeta photo(String id, int takenAt, {double? lat, double? lon}) =>
      PhotoMeta(assetId: id, takenAt: takenAt, lat: lat, lon: lon);

  test('nearby photos share one suggestion lookup source', () {
    final groups = groupImportGpsMetas([
      photo('ankara-1', 1, lat: 39.9334, lon: 32.8597),
      photo('ankara-2', 2, lat: 39.9360, lon: 32.8610),
      photo('no-gps', 3),
    ]);

    expect(groups, hasLength(1));
    expect(groups.single.photos.map((photo) => photo.assetId), [
      'ankara-1',
      'ankara-2',
    ]);
  });

  test('far-apart photo areas both contribute suggestions to one memory', () {
    final groups = groupImportGpsMetas([
      photo('ankara-1', 1, lat: 39.9334, lon: 32.8597),
      photo('istanbul-1', 2, lat: 41.0082, lon: 28.9784),
      photo('ankara-2', 3, lat: 39.9350, lon: 32.8605),
      photo('istanbul-2', 4, lat: 41.0100, lon: 28.9800),
    ]);

    expect(groups, hasLength(2));
    expect(groups.map((group) => group.photos.length), [2, 2]);
    expect(groups.first.photos.first.assetId, 'ankara-1');
    expect(groups.last.photos.first.assetId, 'istanbul-1');
  });
}
