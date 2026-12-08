import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/utils/id_generator.dart';

void main() {
  test('builds synthetic admin1 region ids', () {
    expect(IdGenerator.admin1Id('TR', '31'), 'ADM1:TR:31');
    expect(IdGenerator.admin1Id('us', 'CA'), 'ADM1:US:CA');
  });
}
