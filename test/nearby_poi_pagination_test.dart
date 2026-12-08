import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/nearby/presentation/nearby_poi_pagination.dart';

void main() {
  test('paginates Nearby results in threes without empty final slots', () {
    expect(NearbyPoiPagination.pagesOf(<int>[]), isEmpty);
    expect(NearbyPoiPagination.pagesOf(<int>[1]), <List<int>>[
      <int>[1],
    ]);
    expect(NearbyPoiPagination.pagesOf(<int>[1, 2]), <List<int>>[
      <int>[1, 2],
    ]);
    expect(NearbyPoiPagination.pagesOf(<int>[1, 2, 3, 4, 5]), <List<int>>[
      <int>[1, 2, 3],
      <int>[4, 5],
    ]);
  });
}
