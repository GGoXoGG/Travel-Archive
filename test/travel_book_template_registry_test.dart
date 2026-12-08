import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/rendering/travel_book_template_registry.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  test('registers every persisted Travel Book template exactly once', () {
    final registry = TravelBookTemplateRegistry.current;
    expect(registry.supported.length, TravelBookTemplateId.values.length);
    for (final template in TravelBookTemplateId.values) {
      expect(registry.validate(template), template);
    }
  });
}
