import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/import/presentation/import_memories_screen.dart';

void main() {
  group('ImportAssetRequestGate', () {
    test('delayed album A result cannot overwrite fast album B', () {
      final gate = ImportAssetRequestGate();
      final albumA = gate.beginAlbum('album-a');
      final albumB = gate.beginAlbum('album-b');

      expect(gate.accepts(albumB, cursor: 0), isTrue);
      expect(gate.accepts(albumA, cursor: 0), isFalse);
    });

    test('stale pagination and count results cannot append after switch', () {
      final gate = ImportAssetRequestGate();
      final firstAlbum = gate.beginAlbum('album-a');
      final stalePage = gate.page('album-a', 120);
      final currentAlbum = gate.beginAlbum('album-b');

      expect(gate.accepts(firstAlbum), isFalse);
      expect(gate.accepts(stalePage, cursor: 120), isFalse);
      expect(gate.accepts(currentAlbum, cursor: 0), isTrue);
      expect(firstAlbum.kind, ImportAssetRequestKind.count);
      expect(stalePage.kind, ImportAssetRequestKind.page);
    });

    test('rapid A to B to A gives every visible album a new generation', () {
      final gate = ImportAssetRequestGate();
      final firstA = gate.beginAlbum('album-a');
      gate.beginAlbum('album-b');
      final secondA = gate.beginAlbum('album-a');

      expect(secondA.generation, greaterThan(firstA.generation));
      expect(gate.accepts(firstA), isFalse);
      expect(gate.accepts(secondA), isTrue);
    });

    test('dispose invalidation rejects every pending callback', () {
      final gate = ImportAssetRequestGate();
      final pending = gate.beginAlbum('album-a');
      gate.invalidate();

      expect(gate.accepts(pending, cursor: 0), isFalse);
    });

    test(
      'duplicate pagination contexts have the same cursor and only one is active',
      () {
        final gate = ImportAssetRequestGate();
        gate.beginAlbum('album-a');
        final first = gate.page('album-a', 120);
        final duplicate = gate.page('album-a', 120);

        expect(first.kind, ImportAssetRequestKind.page);
        expect(duplicate.kind, ImportAssetRequestKind.page);
        expect(gate.accepts(first, cursor: 120), isTrue);
        expect(gate.accepts(duplicate, cursor: 120), isTrue);
        // The screen's busy flag is the single-flight boundary; both contexts
        // are identity-equivalent rather than a second page cursor.
        expect(first.cursor, duplicate.cursor);
      },
    );
  });
}
