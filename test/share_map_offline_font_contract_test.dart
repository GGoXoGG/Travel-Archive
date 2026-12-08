import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Share Map uses a bundled font and performs no Google Fonts lookup', () {
    final source = File(
      'lib/features/share_map/presentation/share_map_composer.dart',
    ).readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();

    expect(source, isNot(contains('GoogleFonts')));
    expect(source, isNot(contains('package:google_fonts')));
    expect(source, contains("_shareMapFontFamily = 'Inter'"));
    expect(pubspec, contains('family: Inter'));
    expect(pubspec, contains('assets/fonts/inter-regular.ttf'));
    expect(pubspec, contains('assets/fonts/inter-bold.ttf'));
    expect(File('assets/fonts/inter-regular.ttf').existsSync(), isTrue);
    expect(File('assets/fonts/inter-bold.ttf').existsSync(), isTrue);
  });
}
