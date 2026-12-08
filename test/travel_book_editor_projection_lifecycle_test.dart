import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/editor/travel_book_editor_data.dart';

void main() {
  test('editor projection skips deletion and resumes after Undo', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    String? current = 'initial';
    final missingLoadObserved = Completer<void>();
    final projection = watchTravelBookEditorProjection<String>(
      database: database,
      load: () async {
        if (current == null && !missingLoadObserved.isCompleted) {
          missingLoadObserved.complete();
        }
        return current;
      },
    );
    final iterator = StreamIterator<String>(projection);
    addTearDown(iterator.cancel);

    expect(await iterator.moveNext(), isTrue);
    expect(iterator.current, 'initial');

    final restoredEmission = iterator.moveNext();
    await Future<void>.delayed(Duration.zero);
    current = null;
    database.notifyUpdates({TableUpdate.onTable(database.travelBookProjects)});
    await missingLoadObserved.future.timeout(const Duration(seconds: 2));

    current = 'restored';
    database.notifyUpdates({TableUpdate.onTable(database.travelBookProjects)});
    expect(await restoredEmission.timeout(const Duration(seconds: 2)), isTrue);
    expect(iterator.current, 'restored');
  });
}
