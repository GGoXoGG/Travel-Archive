import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/editor/travel_book_cover_color_picker.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  testWidgets('custom cover picker returns the selected hex color', (
    tester,
  ) async {
    String? result;

    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                result = await showTravelBookCoverColorPicker(
                  context,
                  initialHex: '#336699',
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Custom matte hex'), findsOneWidget);
    expect(find.text('#336699'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(result, '#336699');
  });

  testWidgets('blurred photo swatch exposes selected semantics and action', (
    tester,
  ) async {
    var tapped = false;

    await tester.pumpWidget(
      _app(
        Scaffold(
          body: TravelBookBlurredPhotoSwatch(
            selected: true,
            label: 'Blurred cover photo',
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    final semantics = tester.getSemantics(
      find.bySemanticsLabel('Blurred cover photo'),
    );
    expect(semantics.flagsCollection.isSelected, ui.Tristate.isTrue);

    await tester.tap(find.bySemanticsLabel('Blurred cover photo'));
    expect(tapped, isTrue);
  });

  testWidgets('text color validation is live and blocks an unreadable save', (
    tester,
  ) async {
    String? result;

    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                result = await showTravelBookCoverColorPicker(
                  context,
                  initialHex: '#FFFFFF',
                  previewBackgroundHex: '#FFFFFF',
                  validator: (hex) => hex == '#FFFFFF'
                      ? 'This color cannot be read on the page.'
                      : null,
                  allowValidationOverride: true,
                );
              },
              child: const Text('Open validated'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open validated'));
    await tester.pumpAndSettle();

    expect(find.text('Aa  Travel Archive'), findsOneWidget);
    expect(find.text('1.0:1'), findsNothing);
    expect(find.text('This color cannot be read on the page.'), findsOneWidget);
    final save = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Save'),
    );
    expect(save.onPressed, isNull);
    expect(result, isNull);

    await tester.ensureVisible(find.text('Choose anyway'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose anyway'));
    await tester.pumpAndSettle();
    expect(find.text('Low text contrast'), findsOneWidget);
    expect(find.textContaining('exact color you selected'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Choose anyway'));
    await tester.pumpAndSettle();
    final enabledSave = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Save'),
    );
    expect(enabledSave.onPressed, isNotNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(result, '#FFFFFF');
  });

  testWidgets('validated picker remains usable in a short landscape viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => showTravelBookCoverColorPicker(
                context,
                initialHex: '#FFFFFF',
                previewBackgroundHex: '#FFFFFF',
                validator: (_) => 'Unreadable',
              ),
              child: const Text('Open landscape'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open landscape'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.text('Unreadable'), findsOneWidget);
  });
}

Widget _app(Widget home) => MaterialApp(
  theme: AppTheme.lightTheme,
  localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
  supportedLocales: MemoryMapLocalizations.supportedLocales,
  home: home,
);
