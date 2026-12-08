import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every production route has explicit composition and smoke sizes', () {
    final source = File('lib/app/router.dart').readAsStringSync();
    final routes = RegExp(r"path: '([^']+)'")
        .allMatches(source)
        .map((m) => m[1]!)
        .where((r) => !r.startsWith('/debug'))
        .toSet();
    final rows =
        (jsonDecode(File('test/fixtures/layout/routes.json').readAsStringSync())
                as List)
            .cast<Map<String, dynamic>>();
    expect(rows.map((r) => r['route']).toSet(), routes);
    expect(rows.length, routes.length);
    for (final row in rows) {
      expect(row['role'], isNotEmpty);
      expect(row['compact_smoke'], isNotEmpty);
      expect(row['wide_smoke'], isNotEmpty);
    }
  });
}
