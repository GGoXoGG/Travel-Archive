import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/runtime/map_runtime.dart';

void main() {
  test('scene generation cannot invalidate native-instance ownership', () {
    final runtime = MapRuntime();
    final ownerLease = runtime.lease;

    runtime.beginScene();
    runtime.beginScene();

    expect(runtime.isCurrent(ownerLease), isFalse);
    expect(runtime.hasCurrentOwnerGeneration(ownerLease), isTrue);

    runtime.detach();
    expect(runtime.hasCurrentOwnerGeneration(ownerLease), isFalse);
  });
}
