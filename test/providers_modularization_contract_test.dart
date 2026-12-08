import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'provider barrel exposes VNext geography and keeps legacy DAO providers out',
    () {
      final barrel = File('lib/app/providers.dart').readAsStringSync();
      expect(barrel, contains("export 'providers/geographic_providers.dart';"));

      final databaseProviders = File(
        'lib/app/providers/database_providers.dart',
      ).readAsStringSync();
      expect(databaseProviders, isNot(contains('countryDaoProvider')));
      expect(databaseProviders, isNot(contains('travelPlaceDaoProvider')));
      expect(databaseProviders, isNot(contains('poiDaoProvider')));

      final contentProviders = File(
        'lib/app/providers/content_providers.dart',
      ).readAsStringSync();
      expect(contentProviders, isNot(contains('nearbyPoiServiceProvider')));
      expect(
        contentProviders,
        isNot(contains('geographyMaterializerServiceProvider')),
      );
    },
  );

  test(
    'provider modules form an acyclic graph and never import the barrel',
    () {
      final root = Directory('lib/app/providers');
      final files = {
        for (final file in root.listSync().whereType<File>())
          _basename(file.path): file,
      };
      final importPattern = RegExp(r"^import '([^']+)';", multiLine: true);
      final graph = <String, Set<String>>{};
      for (final entry in files.entries) {
        final source = entry.value.readAsStringSync();
        graph[entry.key] = {
          for (final match in importPattern.allMatches(source))
            () {
              final target = match.group(1)!;
              expect(
                target == 'providers.dart' ||
                    target.endsWith('/app/providers.dart'),
                isFalse,
                reason: '${entry.key} imports the public barrel',
              );
              const packagePrefix = 'package:travel_archive/app/providers/';
              return target.startsWith(packagePrefix)
                  ? target.substring(packagePrefix.length)
                  : target;
            }(),
        }..removeWhere((module) => !files.containsKey(module));
      }

      final visiting = <String>{};
      final visited = <String>{};
      void visit(String node) {
        expect(
          visiting.add(node),
          isTrue,
          reason: 'cyclic provider import at $node',
        );
        for (final dependency in graph[node]!) {
          if (!visited.contains(dependency)) visit(dependency);
        }
        visiting.remove(node);
        visited.add(node);
      }

      for (final file in files.keys) {
        if (!visited.contains(file)) visit(file);
      }
    },
  );
}

String _basename(String path) => path.split(Platform.pathSeparator).last;
