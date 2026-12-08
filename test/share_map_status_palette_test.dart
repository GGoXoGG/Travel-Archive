import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/features/share_map/data/share_map_theme.dart';

void main() {
  test('share-map exports keep the app status palette in both themes', () {
    expect(ShareMapTheme.dark.visited, AppColorTokens.dark.visited);
    expect(ShareMapTheme.dark.planned, AppColorTokens.dark.planned);
    expect(ShareMapTheme.dark.wishlist, AppColorTokens.dark.wishlist);

    expect(ShareMapTheme.light.visited, AppColorTokens.light.visited);
    expect(ShareMapTheme.light.planned, AppColorTokens.light.planned);
    expect(ShareMapTheme.light.wishlist, AppColorTokens.light.wishlist);
  });

  test(
    'planned is blue rather than the legacy purple in every export theme',
    () {
      const legacyPurple = Color(0xFF8B7EC8);
      expect(ShareMapTheme.dark.planned, isNot(legacyPurple));
      expect(ShareMapTheme.light.planned, isNot(legacyPurple));
    },
  );
}
