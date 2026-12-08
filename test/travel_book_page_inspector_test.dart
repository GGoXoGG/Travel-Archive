import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_book_page_inspector.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  testWidgets(
    'page inspector is landscape and hides template and generated brand fields',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      const spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryStoryOpener,
        blocks: [
          TextBlock(field: 'title', generatedValue: 'Original field'),
          StoryHeaderBlock(title: 'Original field'),
          TextBlock(field: 'brandPrimary', generatedValue: 'TRAVEL ARCHIVE'),
          TextBlock(field: 'brandSecondary', generatedValue: 'TRAVEL BOOK'),
        ],
      );
      final page = TravelBookPage(
        id: 'page-inspector',
        projectId: 'project-inspector',
        pageNumber: 0,
        pageKind: TravelBookPageKind.memory.name,
        templateId: TravelBookTemplateId.memoryStoryOpener.name,
        isManual: false,
        specJson: spec.toJsonString(),
        createdAt: 0,
        updatedAt: 0,
      );
      await db
          .into(db.travelBookProjects)
          .insert(
            TravelBookProjectsCompanion.insert(
              id: page.projectId,
              title: 'Inspector project',
              themeId: TravelBookThemeId.minimal.name,
              localeTag: 'en',
              createdAt: 0,
              updatedAt: 0,
            ),
          );
      await db.into(db.travelBookPages).insert(page.toCompanion(false));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('en'),
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            home: Scaffold(
              body: TravelBookPageInspectorSheet(
                projectId: page.projectId,
                page: page,
                initialSpec: spec,
                themeId: TravelBookThemeId.minimal,
                localeTag: 'en',
                memories: const [],
                photosByMemory: const {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final ratios = tester
          .widgetList<AspectRatio>(find.byType(AspectRatio))
          .map((widget) => widget.aspectRatio);
      expect(ratios, contains(closeTo(297 / 210, 0.001)));
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.text('brandPrimary'), findsNothing);
      expect(find.text('brandSecondary'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Edit'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Original field'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
    },
  );
}
