import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/trash_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/trash/trash_service.dart';
import 'package:travel_archive/features/settings/presentation/trash_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  testWidgets('Trash uses selection mode and localized item fallbacks', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime(2026, 8, 4);
    final items = [
      TrashItem(
        id: 'memory-1',
        kind: TrashItemKind.memory,
        title: 'Summer evening',
        trashedAt: now,
        purgeAfter: now.add(const Duration(days: 18)),
      ),
      TrashItem(
        id: 'photo-1',
        kind: TrashItemKind.memoryPhoto,
        trashedAt: now,
        purgeAfter: now.add(const Duration(days: 8)),
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [trashItemsProvider.overrideWith((ref) async => items)],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('en'),
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          home: const RepaintBoundary(
            key: ValueKey('trash-golden'),
            child: TrashScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final copy = MemoryMapLocalizations.of(
      tester.element(find.byType(TrashScreen)),
    );
    expect(find.text(copy.trashTitle), findsOneWidget);
    expect(tester.widget<Text>(find.text(copy.trashTitle)).style?.fontSize, 22);
    expect(find.text(copy.trashItemCount(2)), findsOneWidget);
    expect(find.text('Summer evening'), findsOneWidget);
    expect(find.text(copy.trashUntitledPhoto), findsOneWidget);
    expect(find.byIcon(Icons.delete_sweep_outlined), findsNothing);

    await tester.tap(find.text('Summer evening'));
    await tester.pumpAndSettle();

    expect(find.text(copy.trashSelectedCount(1)), findsOneWidget);
    expect(find.text(copy.trashRestore), findsOneWidget);
    expect(find.text(copy.trashDeletePermanently), findsOneWidget);
    expect(find.text(copy.trashSelectAll), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(const ValueKey('trash-golden')),
      matchesGoldenFile('goldens/trash_selection_430x932.png'),
    );
  });

  testWidgets('Trash remains scrollable at 200 percent text', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime(2026, 8, 4);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trashItemsProvider.overrideWith(
            (ref) async => [
              TrashItem(
                id: 'trip-1',
                kind: TrashItemKind.trip,
                title: 'A deliberately long trip title for accessibility',
                trashedAt: now,
                purgeAfter: now.add(const Duration(days: 2)),
              ),
            ],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('en'),
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const TrashScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Scrollable), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
