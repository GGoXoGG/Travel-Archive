import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _source(String path) => File(path).readAsStringSync();

String _travelBookEditorPresentationSource() {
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
  ].map((file) => file.readAsStringSync()).join('\n');
}

void main() {
  test('Patch 7 öncelikli kullanıcı metinleri kaynaklara taşınmıştır', () {
    final sources = <String>[
      _source('lib/features/memory/presentation/memory_detail_screen.dart'),
      _travelBookEditorPresentationSource(),
      _source('lib/features/home/presentation/backup_screen.dart'),
      _source('lib/features/trips/presentation/trip_detail_screen.dart'),
      _source('lib/features/poi/presentation/poi_screen.dart'),
      _source(
        'lib/features/travel_place/presentation/map/travel_place_map_host.dart',
      ),
      _source('lib/features/globe/presentation/globe3d_screen.dart'),
    ].join('\n');

    for (final literal in <String>[
      'Memory moved to Trash',
      'Remove photo from Memory',
      'Travel Book moved to Trash',
      'Parola korumalı yedek oluştur',
      'Yeni mekanları ara',
      'Kuzeye dön',
      'Konumuma git',
      'Dunyani kesfet',
      'Explore your world',
      'Trip cover changed',
      'Trip moved to Trash',
      'Place moved to Trash',
      'Visit updated',
    ]) {
      expect(sources, isNot(contains(literal)), reason: literal);
    }
  });
}
