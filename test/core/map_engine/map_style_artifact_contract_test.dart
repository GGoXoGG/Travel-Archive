import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/map_style_config.dart';

void main() {
  test(
    'versioned style manifest hashes and required layers match artifacts',
    () {
      final manifest =
          jsonDecode(
                File(
                  MapStyleConfig.memoryMapStyleManifestAsset,
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      expect(manifest['contractId'], MapStyleConfig.currentContract.id);
      expect(manifest['schemaVersion'], 1);
      final artifacts = manifest['artifacts'] as Map<String, dynamic>;
      for (final variant in <String>['light', 'dark']) {
        final contract = artifacts[variant] as Map<String, dynamic>;
        final file = File(contract['asset'] as String);
        expect(file.existsSync(), isTrue, reason: variant);
        expect(
          sha256.convert(file.readAsBytesSync()).toString(),
          contract['sha256'],
        );
        final style =
            jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        expect(style['version'], 8);
        final layerIds = (style['layers'] as List<dynamic>)
            .map((layer) => (layer as Map<String, dynamic>)['id'])
            .toSet();
        expect(
          layerIds,
          containsAll(contract['requiredLayerIds'] as List<dynamic>),
          reason: variant,
        );
        if (variant == 'light') {
          final layers = (style['layers'] as List<dynamic>)
              .cast<Map<String, dynamic>>();
          for (final id
              in MapStyleConfig.knownOpenFreeMapBasePoiSymbolLayerIds) {
            final layer = layers.singleWhere((layer) => layer['id'] == id);
            expect(
              (layer['layout'] as Map<String, dynamic>)['visibility'],
              'none',
              reason:
                  '$id must be hidden in the owned artifact before the first '
                  'City style callback; Country/Nearby explicitly opt in.',
            );
          }
        }
      }
    },
  );
}
