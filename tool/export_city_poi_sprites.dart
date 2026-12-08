// Run with: flutter test --no-pub tool/export_city_poi_sprites.dart
// Offline asset compiler, not an application/runtime test suite.
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/poi/poi_category_catalog.dart';
import 'package:travel_archive/core/map_engine/poi_visuals/semantic_poi_icon_registry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('export existing City artwork at 4x', () async {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await loader.load();
    final directory = Directory('assets/map_poi/city')
      ..createSync(recursive: true);
    var total = 0;
    for (final category in PoiCategoryCatalog.orderedKeys) {
      for (final state in [
        'default',
        'visited',
        'planned',
        'wishlist',
        'userCreated',
      ]) {
        final bytes = await cityPoiIconBytes(
          category,
          state,
          devicePixelRatio: 4,
        );
        await File(
          '${directory.path}/$category-$state.png',
        ).writeAsBytes(bytes);
        total += bytes.length;
      }
    }
    stdout.writeln('Exported 90 sprites: $total bytes');
  });
}
