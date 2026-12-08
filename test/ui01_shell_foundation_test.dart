import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:travel_archive/features/memories/application/archive_overview_provider.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/features/memories/presentation/memories_screen.dart';
import 'package:travel_archive/features/memory/presentation/create_memory_sheet.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

Widget _localizedApp({required Widget home}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: ThemeMode.dark,
    localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
    supportedLocales: MemoryMapLocalizations.supportedLocales,
    home: home,
  );
}

void main() {
  testWidgets('memories screen exposes the new primary tab surface', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          archiveOverviewProvider.overrideWith(
            (ref) => Stream.value(
              const ArchiveOverview(memories: 0, photos: 0, trips: 0, books: 0),
            ),
          ),
        ],
        child: _localizedApp(home: const MemoriesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final copy = MemoryMapLocalizations.of(
      tester.element(find.byType(MemoriesScreen)),
    );
    expect(find.text(copy.memoriesTitle), findsOneWidget);
    expect(find.text(copy.memoriesFeedActionTitle), findsOneWidget);
    expect(find.text(copy.memoriesGalleryActionTitle), findsOneWidget);
    expect(find.byIcon(Icons.search_rounded), findsOneWidget);
  });

  testWidgets('create memory sheet exposes photo and manual actions', (
    tester,
  ) async {
    CreateMemoryAction? selectedAction;

    await tester.pumpWidget(
      _localizedApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    selectedAction = await showCreateMemorySheet(context);
                  },
                  child: const Text('Open create sheet'),
                ),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Open create sheet'));
    await tester.pumpAndSettle();

    expect(find.text('Create from photos'), findsOneWidget);
    expect(find.text('Add memory'), findsOneWidget);

    await tester.tap(find.text('Create from photos'));
    await tester.pumpAndSettle();

    expect(selectedAction, CreateMemoryAction.photos);
  });
}
