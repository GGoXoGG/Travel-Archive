import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _facadePath =
    'lib/features/travel_place/presentation/travel_place_map_screen.dart';
const _moduleDirectory = 'lib/features/travel_place/presentation/map';
const _hostPath = '$_moduleDirectory/travel_place_map_host.dart';

void main() {
  test('Travel Place map keeps a small compatibility facade', () {
    final facade = File(_facadePath).readAsStringSync();

    expect(facade.split('\n').length, lessThanOrEqualTo(800));
    expect(facade, contains("export 'map/travel_place_map_host.dart';"));
    expect(facade, contains("export 'map/travel_place_map_basics.dart';"));
    expect(
      facade,
      contains("export 'map/travel_place_map_native_annotation_plan.dart';"),
    );
    expect(facade, contains("export 'map/travel_place_map_native_tap.dart';"));
    expect(facade, isNot(contains('class TravelPlaceMapScreen')));
  });

  test(
    'Travel Place map host and modules stay below their ownership limits',
    () {
      expect(
        File(_hostPath).readAsLinesSync(),
        hasLength(lessThanOrEqualTo(800)),
      );

      for (final module
          in Directory(_moduleDirectory).listSync().whereType<File>().where(
            (file) => file.path.endsWith('.dart'),
          )) {
        expect(
          module.readAsLinesSync(),
          hasLength(lessThanOrEqualTo(1200)),
          reason: module.path,
        );
      }
    },
  );

  test('Travel Place map modules remain independent libraries', () {
    final modules = Directory(_moduleDirectory)
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList(growable: false);

    expect(modules, isNotEmpty);
    for (final module in modules) {
      final source = module.readAsStringSync();
      expect(source, isNot(contains('part of ')), reason: module.path);
      expect(source, isNot(contains('\npart ')), reason: module.path);
      expect(
        source,
        isNot(contains('presentation/travel_place_map_screen.dart')),
        reason: module.path,
      );
    }
  });
}
