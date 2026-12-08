import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/memories/application/archive_overview_provider.dart';
import 'package:travel_archive/features/memories/presentation/memories_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  test('archive counts update after saving and removing a trip', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(db.close);
    addTearDown(container.dispose);
    final added = Completer<ArchiveOverview>();
    final removed = Completer<ArchiveOverview>();
    container.listen(archiveOverviewProvider, (_, state) {
      final value = state.value;
      if (value == null) return;
      if (value.trips == 1 && !added.isCompleted) added.complete(value);
      if (value.trips == 0 && added.isCompleted && !removed.isCompleted) {
        removed.complete(value);
      }
    });
    final initial = await container.read(archiveOverviewProvider.future);
    expect(initial.memories, 0);
    expect(initial.photos, 0);
    expect(initial.books, 0);
    expect(initial.previews, isEmpty);
    await db
        .into(db.trips)
        .insert(
          TripsCompanion.insert(id: 'trip', title: 'Japan', createdAt: 1),
        );
    expect((await added.future).trips, 1);
    await (db.delete(db.trips)..where((row) => row.id.equals('trip'))).go();
    expect((await removed.future).trips, 0);
  });

  test(
    'preview uses three distinct latest memories, not latest photo uploads',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(db.close);
      addTearDown(container.dispose);
      for (var i = 1; i <= 4; i++) {
        await db
            .into(db.memoryEntries)
            .insert(MemoryEntriesCompanion.insert(id: 'm$i', entryDateTime: i));
      }
      // A late upload to an older memory must not take a recent memory's slot.
      for (final photo in [
        ('old', 'm1', 100),
        ('cover', 'm3', 1),
        ('extra', 'm3', 99),
      ]) {
        await db
            .into(db.photos)
            .insert(
              PhotosCompanion.insert(
                id: photo.$1,
                memoryEntryId: photo.$2,
                localPath: '${photo.$1}.jpg',
                createdAt: photo.$3,
              ),
            );
      }
      container.listen(archiveOverviewProvider, (_, _) {});
      final value = await container.read(archiveOverviewProvider.future);
      expect(value.previews.map((p) => p.memoryId), ['m4', 'm3', 'm2']);
      expect(value.previews.map((p) => p.imagePath), [null, 'cover.jpg', null]);
    },
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'archive shows a populated collection and opens it at text scale $scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const MemoriesScreen()),
            GoRoute(
              path: '/memory/:id',
              builder: (_, state) =>
                  Scaffold(body: Text('detail-${state.pathParameters['id']}')),
            ),
            GoRoute(
              path: '/feed',
              builder: (_, _) =>
                  const Scaffold(body: Text('saved-memory-list')),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              archiveOverviewProvider.overrideWith(
                (ref) => Stream.value(
                  const ArchiveOverview(
                    memories: 12,
                    photos: 37,
                    trips: 9,
                    books: 1,
                    previews: [
                      ArchiveMemoryPreview(
                        memoryId: 'first',
                        title: 'First memory',
                      ),
                      ArchiveMemoryPreview(
                        memoryId: 'second',
                        title: 'Second memory',
                      ),
                      ArchiveMemoryPreview(
                        memoryId: 'third',
                        title: 'Third memory',
                      ),
                    ],
                  ),
                ),
              ),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              theme: AppTheme.lightTheme,
              locale: const Locale('tr'),
              localizationsDelegates:
                  MemoryMapLocalizations.localizationsDelegates,
              supportedLocales: MemoryMapLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('12 anı'), findsOneWidget);
        expect(find.text('37 fotoğraf'), findsOneWidget);
        expect(find.text('9 gezi'), findsOneWidget);
        expect(find.textContaining('ilk gezini'), findsNothing);
        expect(tester.takeException(), isNull);
        for (final id in ['first', 'second', 'third']) {
          await tester.tap(find.byKey(ValueKey('archive-memory-$id')));
          await tester.pumpAndSettle();
          expect(find.text('detail-$id'), findsOneWidget);
          router.pop();
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text('12 anı'));
        await tester.pumpAndSettle();
        expect(find.text('saved-memory-list'), findsOneWidget);
      },
    );
  }
}
