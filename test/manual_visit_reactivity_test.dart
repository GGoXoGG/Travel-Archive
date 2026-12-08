import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';

void main() {
  test('manual country evidence streams false true false', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await database.customSelect('SELECT 1').getSingle();

    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(database)],
    );
    addTearDown(container.dispose);
    final service = StatusPropagationService(database: database);

    final values = <bool>[];
    final seen = Completer<void>();
    final subscription = container.listen(
      manualVisitActiveProvider((
        subject: Patch5VisitSubject.country,
        subjectId: 'country:TR',
      )),
      (_, next) {
        next.whenData((value) {
          if (values.isEmpty || values.last != value) values.add(value);
          if (values.length >= 3 && !seen.isCompleted) seen.complete();
        });
      },
      fireImmediately: true,
    );
    addTearDown(subscription.close);

    await service.setManualCountryVisited(
      countryStableId: 'country:TR',
      countryIso2: 'TR',
      visited: true,
    );
    await service.setManualCountryVisited(
      countryStableId: 'country:TR',
      countryIso2: 'TR',
      visited: false,
    );
    await seen.future.timeout(const Duration(seconds: 2));

    expect(values.take(3), <bool>[false, true, false]);
    expect(await service.hasManualCountryVisit('country:TR'), isFalse);
  });
}
