import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/globe/presentation/globe3d_screen.dart';

void main() {
  group('Atlas offline contract', () {
    const localDocument =
        'https://appassets.androidplatform.net/assets/flutter_assets/assets/globe/index.html';

    test('only a confirmed missing local asset can fail the renderer load', () {
      expect(
        shouldFailGlobeAssetLoad(
          uri: Uri.parse(localDocument),
          isMainFrame: true,
          statusCode: 404,
        ),
        isTrue,
      );
      expect(
        shouldFailGlobeAssetLoad(
          uri: Uri.parse(localDocument),
          isMainFrame: true,
          statusCode: 200,
        ),
        isFalse,
      );
      expect(
        shouldFailGlobeAssetLoad(
          uri: Uri.parse('https://example.invalid/globe.html'),
          isMainFrame: true,
          statusCode: 503,
        ),
        isFalse,
      );
      expect(
        shouldFailGlobeAssetLoad(
          uri: Uri.parse(localDocument),
          isMainFrame: false,
          statusCode: 404,
        ),
        isFalse,
      );
    });

    test('Atlas has no connectivity-dependent error or retry surface', () {
      final source = File(
        'lib/features/globe/presentation/globe3d_screen.dart',
      ).readAsStringSync();

      expect(source, isNot(contains('connectivityStatusProvider')));
      expect(source, isNot(contains('connectivityOfflineBanner')));
      expect(source, isNot(contains('_armLoadTimeout')));
      expect(source, contains('shouldFailGlobeAssetLoad'));
    });
  });
}
