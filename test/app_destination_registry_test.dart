import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/navigation/app_destination_registry.dart';

void main() {
  test('registers every reviewed production destination exactly once', () {
    expect(AppDestinationRegistry.definitions, hasLength(46));
    expect(
      AppDestinationRegistry.definitions.map((entry) => entry.pattern).toSet(),
      hasLength(46),
    );
  });

  test('keeps every Archive child outside persistent shell chrome', () {
    for (final path in const [
      '/feed',
      '/gallery',
      '/trips',
      '/travel-books',
      '/stats',
    ]) {
      final destination = AppDestinationRegistry.resolve(path);
      expect(destination, isNotNull, reason: path);
      expect(destination!.canonicalParentFor(path), '/memories', reason: path);
      expect(
        destination.shellVisibility,
        AppShellVisibility.hidden,
        reason: path,
      );
    }
  });

  test('substitutes dynamic canonical parents without a Home default', () {
    expect(
      AppDestinationRegistry.canonicalFallbackFor(
        '/country/TR/destination/istanbul/map',
      ),
      '/country/TR/destination/istanbul',
    );
    expect(
      AppDestinationRegistry.canonicalFallbackFor('/memory/memory-42/edit'),
      '/memory/memory-42',
    );
    expect(AppDestinationRegistry.canonicalFallbackFor('/unknown'), isNull);
  });
}
