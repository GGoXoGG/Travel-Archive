import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:travel_archive/app/app.dart';
import 'package:travel_archive/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('release app completes native-backed startup', (tester) async {
    app.main();

    // Startup intentionally performs plugin, recovery-marker and locale work
    // before runApp. Pump bounded frames rather than pumpAndSettle because the
    // production UI contains continuous map/globe animation.
    for (var attempt = 0; attempt < 20; attempt += 1) {
      await tester.pump(const Duration(milliseconds: 500));
      if (find.byType(MemoryMapApp).evaluate().isNotEmpty) break;
    }

    expect(find.byType(MemoryMapApp), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android developer builds include CJK PDF fonts', (tester) async {
    const channel = MethodChannel('com.travelarchive.app/cjk_fonts');
    for (final locale in ['ja', 'ko', 'zh']) {
      final path = await channel.invokeMethod<String>('getCjkFontPath', {
        'locale': locale,
      });
      expect(path, isNotNull);
      expect(await File(path!).length(), greaterThan(1000000));
    }
  }, skip: !Platform.isAndroid);
}
