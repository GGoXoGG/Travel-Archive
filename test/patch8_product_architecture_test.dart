import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/entity_providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/search_history_service.dart';
import 'package:travel_archive/features/memory/presentation/quick_memory_hub_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Patch 8 ürün mimarisi sözleşmeleri', () {
    testWidgets('yaratma merkezi önce yer seçimi ve ülke aramasını sunar', (
      tester,
    ) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            allCountriesProvider.overrideWith((ref) async => []),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            home: const QuickMemoryHubScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();
      final copy = MemoryMapLocalizations.of(
        tester.element(find.byType(QuickMemoryHubScreen)),
      );
      expect(find.text(copy.createMemorySheetTitle), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(
        find.byKey(const ValueKey('quick-memory-empty-countries')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    test(
      'Search geçmişi yalnızca cihazda, normalize ve en fazla üç terimdir',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final preferences = await SharedPreferences.getInstance();
        final service = SearchHistoryService(preferences);

        for (final query in <String>[
          '  Ankara  ',
          'İzmir',
          'Berlin',
          'Seoul',
          'Lisbon',
          'Osaka',
        ]) {
          await service.remember(query);
        }

        expect(service.load(), <String>['Osaka', 'Lisbon', 'Seoul']);
        expect(preferences.getKeys(), contains('patch8_search_history_v1'));
        expect(
          preferences.getStringList('patch8_search_history_v1'),
          isNot(contains('Ankara')),
        );
      },
    );

    test(
      'Search geçmişi büyük-küçük harf tekrarını tek kayda indirir ve siler',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final preferences = await SharedPreferences.getInstance();
        final service = SearchHistoryService(preferences);

        await service.remember('Paris');
        await service.remember('paris');
        await service.remember('A');

        expect(service.load(), <String>['paris']);
        expect(await service.remove('PARIS'), isEmpty);
        expect(service.load(), isEmpty);
      },
    );
  });
}
