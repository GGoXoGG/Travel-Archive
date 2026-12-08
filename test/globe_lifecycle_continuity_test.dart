import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/globe/presentation/globe3d_screen.dart';

void main() {
  group('globe WebView lifecycle continuity', () {
    test('stays lazy before the atlas is first activated', () {
      expect(
        retainGlobeWebViewAfterFirstMount(
          hasMounted: false,
          shouldBeActive: false,
        ),
        isFalse,
      );
    });

    test('mounts when the atlas first becomes active', () {
      expect(
        retainGlobeWebViewAfterFirstMount(
          hasMounted: false,
          shouldBeActive: true,
        ),
        isTrue,
      );
    });

    test('remains mounted while a tab or child route is inactive', () {
      expect(
        retainGlobeWebViewAfterFirstMount(
          hasMounted: true,
          shouldBeActive: false,
        ),
        isTrue,
      );
    });
  });
}
