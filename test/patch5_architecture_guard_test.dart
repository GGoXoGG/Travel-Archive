import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

List<String> _travelBookEditorPresentationSources() {
  final editorDirectory = Directory(
    'lib/features/travel_book_v2/presentation/editor',
  );
  return [
    File(
      'lib/features/travel_book_v2/presentation/travel_book_editor_screen.dart',
    ),
    ...editorDirectory.listSync().whereType<File>().where(
      (file) => file.path.endsWith('.dart'),
    ),
  ].map((file) => file.readAsStringSync()).toList(growable: false);
}

void main() {
  group('Patch 5 architecture guards', () {
    test('presentation does not bypass reversible entity deletion services', () {
      final sources =
          <String>[
                'lib/features/memory/presentation/memory_detail_screen.dart',
                'lib/features/poi/presentation/poi_screen.dart',
                'lib/features/trips/presentation/trip_detail_screen.dart',
                'lib/features/travel_book_v2/presentation/travel_books_library_screen.dart',
                'lib/features/travel_book_v2/presentation/travel_book_page_inspector.dart',
              ]
              .map((path) => File(path).readAsStringSync())
              .followedBy(_travelBookEditorPresentationSources());
      for (final path in sources) {
        expect(path, isNot(contains('memoryDaoProvider).deleteMemory(')));
        expect(path, isNot(contains('poiDaoProvider).deletePoi(')));
        expect(path, isNot(contains('tripDaoProvider).deleteTrip(')));
        expect(path, isNot(contains('travelBookDaoProvider).deleteProject(')));
      }
    });

    test('gallery grid is thumbnail-first with bounded original fallback', () {
      final source = File(
        'lib/features/gallery/presentation/gallery_screen.dart',
      ).readAsStringSync();
      final thumbnailDeclaration = source.indexOf('final thumbnailPath');
      final thumbnailImage = source.indexOf('File(thumbnailPath)');
      final originalFallback = source.indexOf('_buildOriginalFallback');
      expect(thumbnailDeclaration, greaterThanOrEqualTo(0));
      expect(thumbnailImage, greaterThan(thumbnailDeclaration));
      expect(originalFallback, greaterThan(thumbnailDeclaration));
      expect(source, contains('cacheWidth: targetCacheWidth'));
      expect(source, contains('PhotoImagePolicy.thumbnailPixelsFor'));
    });

    test('presentation routes destructive work through operation services', () {
      final memory = File(
        'lib/features/memory/presentation/memory_detail_screen.dart',
      ).readAsStringSync();
      final poi = File(
        'lib/features/poi/presentation/poi_screen.dart',
      ).readAsStringSync();
      final trip = File(
        'lib/features/trips/presentation/trip_detail_screen.dart',
      ).readAsStringSync();
      final library = File(
        'lib/features/travel_book_v2/presentation/travel_books_library_screen.dart',
      ).readAsStringSync();
      final editorSources = _travelBookEditorPresentationSources().join('\n');
      expect(memory, contains('memoryReversibilityServiceProvider'));
      expect(memory, contains('.moveMemoryToTrash('));
      expect(poi, contains('poiReversibilityServiceProvider'));
      expect(poi, contains('.moveUserPoiToTrash('));
      expect(trip, contains('tripReversibilityServiceProvider'));
      expect(library, contains('travelBookReversibilityServiceProvider'));
      expect(library, contains('.moveProjectToTrash('));
      expect(editorSources, contains('OperationCancellationToken'));
      expect(editorSources, contains('onProgress: onProgress'));
    });

    test('physical purge is reference-verified and not invoked at startup', () {
      final purge = File(
        'lib/core/media/media_asset_purge_service.dart',
      ).readAsStringSync();
      final startup = File('lib/main.dart').readAsStringSync();
      expect(purge, contains('verifyPurgeCandidates'));
      expect(purge, contains('purgeExpiredTrashEntry'));
      expect(startup, isNot(contains('.purgeExpiredTrash()')));
    });

    test('operation journal has an explicit recovery state machine', () {
      final source = File(
        'lib/core/operations/patch5_operation_store.dart',
      ).readAsStringSync();
      for (final state in const [
        'prepared',
        'executing',
        'filesStaged',
        'databaseCommitted',
        'undoing',
        'rolledBack',
        'recoveryRequired',
        'purged',
      ]) {
        expect(source, contains(state));
      }
    });
  });
}
