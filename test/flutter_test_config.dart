import 'dart:async';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // sqlite3 3.x uses its build hook/native assets on every native platform.
  // The previous DynamicLibrary override was removed with sqlite3/open.dart.
  await testMain();
}
