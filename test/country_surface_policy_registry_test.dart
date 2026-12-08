import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/country/application/country_surface_models.dart';
import 'package:travel_archive/features/country/application/country_surface_policy_registry.dart';

void main() {
  group('CountrySurfacePolicyRegistry', () {
    const registry = CountrySurfacePolicyRegistry();

    test('Turkey keeps a city-first destination surface', () {
      final policy = registry.policyFor('tr');

      expect(policy.profile, CountrySurfaceProfile.cityFirst);
      expect(policy.defaultSurfaceType, CountrySurfaceType.destinations);
      expect(policy.countryViewMode, CountryCountryViewMode.surfaceCities);
      expect(policy.supportsRegions, isFalse);
      expect(policy.supportsDestinations, isTrue);
      expect(policy.showSurfaceToggle, isFalse);
      expect(policy.showRegionFilters, isFalse);
      expect(policy.aggregateAdmin1ChildrenOnSurface, isFalse);
      expect(policy.overviewLabelLimit, 10);
      expect(policy.regionalLabelLimit, 12);
    });

    test('federal countries use the same destination-only surface', () {
      for (final countryCode in const ['US', 'CA', 'AU']) {
        final policy = registry.policyFor(countryCode);

        expect(policy.profile, CountrySurfaceProfile.federalLarge);
        expect(policy.defaultSurfaceType, CountrySurfaceType.destinations);
        expect(policy.countryViewMode, CountryCountryViewMode.surfaceCities);
        expect(policy.supportsRegions, isFalse);
        expect(policy.supportsDestinations, isTrue);
        expect(policy.showSurfaceToggle, isFalse);
        expect(policy.showRegionFilters, isTrue);
      }
    });

    test('destination-only countries do not expose state-style toggle', () {
      final policy = registry.policyFor('CN');

      expect(policy.profile, CountrySurfaceProfile.hybridDense);
      expect(policy.defaultSurfaceType, CountrySurfaceType.destinations);
      expect(policy.supportsRegions, isFalse);
      expect(policy.supportsDestinations, isTrue);
      expect(policy.showSurfaceToggle, isFalse);
    });

    test('hybrid countries use hybrid profile', () {
      final policy = registry.policyFor('DE');

      expect(policy.profile, CountrySurfaceProfile.hybridDense);
      expect(policy.showRegionFilters, isTrue);
    });

    test('country-specific overrides tune broad hybrid regions', () {
      final gbPolicy = registry.policyFor('GB');
      expect(gbPolicy.profile, CountrySurfaceProfile.hybridDense);
    });

    test('unknown countries fall back to city-first', () {
      final policy = registry.policyFor('BR');

      expect(policy.profile, CountrySurfaceProfile.cityFirst);
      expect(policy.defaultSurfaceType, CountrySurfaceType.destinations);
      expect(policy.countryViewMode, CountryCountryViewMode.surfaceCities);
      expect(policy.showRegionFilters, isFalse);
    });
  });
}
