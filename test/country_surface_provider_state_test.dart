import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:travel_archive/app/providers/country_surface_providers.dart';
import 'package:travel_archive/features/country/application/country_surface_models.dart';

void main() {
  group('selectedCountrySurfaceTypeProvider', () {
    test('initializes from country policy defaults', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        container.read(selectedCountrySurfaceTypeProvider('TR')),
        CountrySurfaceType.destinations,
      );
      expect(
        container.read(selectedCountrySurfaceTypeProvider('US')),
        CountrySurfaceType.destinations,
      );
    });

    test('rejects region selection for destination-only countries', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container
          .read(selectedCountrySurfaceTypeProvider('US').notifier)
          .select(CountrySurfaceType.regions);

      expect(
        container.read(selectedCountrySurfaceTypeProvider('US')),
        CountrySurfaceType.destinations,
      );
    });
  });
}
