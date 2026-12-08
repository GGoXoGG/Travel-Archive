import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('shipped GeoDB category taxonomy is internally consistent', () {
    final db = sqlite3.open(
      'android/geo_seed/src/main/assets/geo_core.db',
      mode: OpenMode.readOnly,
    );
    addTearDown(db.close);

    final categories = db
        .select(
          'SELECT stable_key,default_render_class FROM categories ORDER BY id',
        )
        .toList(growable: false);
    final keys = categories
        .map((row) => row['stable_key'] as String)
        .toList(growable: false);
    expect(keys, isNotEmpty);
    expect(keys.toSet(), hasLength(keys.length));
    expect(
      categories.map((row) => row['default_render_class'] as int).toSet(),
      everyElement(inInclusiveRange(1, 6)),
    );

    final invalidPoiCount =
        db.select('''
      SELECT COUNT(*) AS count
      FROM pois p
      LEFT JOIN categories c ON c.id=p.category_id
      WHERE c.id IS NULL OR p.render_class<>c.default_render_class
    ''').single['count']
            as int;
    expect(invalidPoiCount, 0);
    expect(
      db.select('SELECT COUNT(*) count FROM pois').single['count'] as int,
      greaterThan(60000),
    );
  });
}
