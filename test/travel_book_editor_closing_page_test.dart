import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/editor/travel_book_editor_closing_page.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

Widget _closingPageApp({
  required TravelBookBookSettings settings,
  required ValueChanged<TravelBookBookSettings> onChanged,
}) {
  return MaterialApp(
    localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
    supportedLocales: MemoryMapLocalizations.supportedLocales,
    home: Scaffold(
      body: SingleChildScrollView(
        child: TravelBookClosingPageEditorCard(
          settings: settings,
          onChanged: onChanged,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('closing editor enforces the printable title and text limits', (
    tester,
  ) async {
    const settings = TravelBookBookSettings();
    await tester.pumpWidget(
      _closingPageApp(settings: settings, onChanged: (_) {}),
    );

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(2));

    await tester.enterText(fields.at(0), List.filled(100, 'A').join());
    await tester.enterText(fields.at(1), List.filled(500, 'B').join());

    final title = tester.widget<EditableText>(find.byType(EditableText).at(0));
    final reflection = tester.widget<EditableText>(
      find.byType(EditableText).at(1),
    );
    expect(
      title.controller.text.characters.length,
      TravelBookBookSettings.closingPageTitleMaxLength,
    );
    expect(
      reflection.controller.text.characters.length,
      TravelBookBookSettings.closingReflectionTextMaxLength,
    );
  });

  testWidgets(
    'closing-page drafts survive equivalent parent rebuilds and update for a new page',
    (tester) async {
      const firstSettings = TravelBookBookSettings(
        closingPageTitle: 'First ending',
        closingReflectionText: 'First reflection',
      );
      final changes = <TravelBookBookSettings>[];

      await tester.pumpWidget(
        _closingPageApp(settings: firstSettings, onChanged: changes.add),
      );
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(2));
      expect(
        tester.widget<TextFormField>(fields.at(0)).controller!.text,
        'First ending',
      );
      expect(
        tester.widget<TextFormField>(fields.at(1)).controller!.text,
        'First reflection',
      );

      await tester.enterText(fields.at(0), 'Unsaved draft');
      await tester.pump();
      expect(changes.last.closingPageTitle, 'Unsaved draft');

      await tester.pumpWidget(
        _closingPageApp(settings: firstSettings, onChanged: changes.add),
      );
      expect(
        tester.widget<TextFormField>(fields.at(0)).controller!.text,
        'Unsaved draft',
      );

      const nextSettings = TravelBookBookSettings(
        closingPageTitle: 'Second ending',
        closingReflectionText: 'Second reflection',
      );
      await tester.pumpWidget(
        _closingPageApp(settings: nextSettings, onChanged: changes.add),
      );
      expect(
        tester.widget<TextFormField>(fields.at(0)).controller!.text,
        'Second ending',
      );
      expect(
        tester.widget<TextFormField>(fields.at(1)).controller!.text,
        'Second reflection',
      );
    },
  );

  testWidgets('closing-page controller emits no callback after disposal', (
    tester,
  ) async {
    var callbackCount = 0;
    await tester.pumpWidget(
      _closingPageApp(
        settings: const TravelBookBookSettings(),
        onChanged: (_) => callbackCount += 1,
      ),
    );
    await tester.enterText(find.byType(TextFormField).first, 'Draft');
    await tester.pump();
    expect(callbackCount, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(callbackCount, 1);
  });
}
