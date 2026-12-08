import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/travel_book_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/daos/trip_dao.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_source_spec.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_book_studio_wizard.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

class _Source extends Fake implements TravelBookSourceService {
  @override
  Future<ResolvedTravelBookSource> resolveSource(
    TravelBookSourceSpec spec, {
    Set<String>? selectedMemoryIds,
    String localeTag = 'en',
  }) async => ResolvedTravelBookSource(
    spec: spec,
    summary: TripSummary(
      id: 'selection',
      title: spec.title,
      coverPhotoPath: null,
      createdAt: DateTime(2026),
      startDate: null,
      endDate: null,
      memoryCount: 2,
      photoCount: 0,
      placeCount: 0,
      lastMemoryAt: null,
    ),
    memories: [
      SourceMemory(id: 'a', title: 'First memory', date: DateTime(2026)),
      SourceMemory(id: 'b', title: 'Second memory', date: DateTime(2026)),
    ],
    photosByMemory: const {},
  );
}

void main() {
  for (final custom in [false, true]) {
    testWidgets(
      'selection title updates without resetting empty selection, custom=$custom',
      (tester) async {
        tester.view.physicalSize = const Size(430, 1200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              travelBookSourceServiceProvider.overrideWithValue(_Source()),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              locale: const Locale('tr'),
              localizationsDelegates:
                  MemoryMapLocalizations.localizationsDelegates,
              supportedLocales: MemoryMapLocalizations.supportedLocales,
              home: TravelBookStudioWizardScreen.fromSource(
                sourceSpec: TravelBookSourceSpec.selectedMemories(
                  memoryIds: const {'a', 'b'},
                  title: custom ? 'My journey' : '',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(custom ? 'My journey' : 'Seçilen 2 anı'),
          findsNWidgets(2),
        );
        await tester.tap(find.text('First memory'));
        await tester.pumpAndSettle();
        expect(
          find.text(custom ? 'My journey' : 'Seçilen 1 anı'),
          findsNWidgets(2),
        );
        await tester.tap(find.text('Second memory'));
        await tester.pumpAndSettle();
        expect(
          find.text(custom ? 'My journey' : 'Seçilen 0 anı'),
          findsNWidgets(2),
        );
        await tester.tap(find.text('First memory'));
        await tester.pumpAndSettle();
        expect(
          find.text(custom ? 'My journey' : 'Seçilen 1 anı'),
          findsNWidgets(2),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
