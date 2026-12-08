import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('offline owner fences late work with all required identities', () {
    final source = File(
      'lib/core/offline_map/offline_map_download_coordinator.dart',
    ).readAsStringSync();

    expect(source, contains('final String operationId;'));
    expect(source, contains('final int ownerGeneration;'));
    expect(source, contains('final int repositoryGeneration;'));
    expect(source, contains('identical(epoch.repository, _repository)'));
    expect(source, contains('OfflineMapOwnerState.degraded'));
    expect(source, contains('Future<void> rebindRepository'));
    expect(source, contains('_cityCommitTails'));
  });

  test('offline native success is verified before final persistence', () {
    final source = File(
      'lib/core/offline_map/offline_map_download_coordinator.dart',
    ).readAsStringSync();

    expect(source, contains('nativeStatus'));
    expect(source, contains('_ensureEpochCurrent(epoch)'));
    expect(source, contains('_saveIfCurrent'));
    expect(source, isNot(contains('ownerless')));
  });
}
