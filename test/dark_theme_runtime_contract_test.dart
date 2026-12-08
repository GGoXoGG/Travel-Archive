import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/services/memory_feed_service.dart';
import 'package:travel_archive/core/widgets/editorial_widgets.dart';
import 'package:travel_archive/core/widgets/map_place_picker_pin.dart';
import 'package:travel_archive/features/home/presentation/home_editorial_widgets.dart';

double _contrastRatio(Color foreground, Color background) {
  final foregroundLuminance = foreground.computeLuminance();
  final backgroundLuminance = background.computeLuminance();
  final lighter = foregroundLuminance > backgroundLuminance
      ? foregroundLuminance
      : backgroundLuminance;
  final darker = foregroundLuminance > backgroundLuminance
      ? backgroundLuminance
      : foregroundLuminance;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('runtime UI cannot bypass theme tokens through fixed palettes', () {
    final violations = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.endsWith('/app/design/app_colors.dart')) continue;
      final source = entity.readAsStringSync();
      final usesLightOnlyRoles = source.contains('AppColorRoles.');
      final isRuntimeSurface =
          entity.path.startsWith('lib/features/') ||
          entity.path.startsWith('lib/core/widgets/');
      final pinsOneTheme =
          isRuntimeSurface &&
          (source.contains('AppColorTokens.light') ||
              source.contains('AppColorTokens.dark'));
      if (usesLightOnlyRoles || pinsOneTheme) {
        violations.add(entity.path);
      }
    }

    expect(
      violations,
      isEmpty,
      reason:
          'Fixed palettes are not runtime UI APIs. Read '
          'AppColorTokens.of(context) instead.',
    );
  });

  test('content-owned overlay pairs keep accessible contrast', () {
    expect(
      _contrastRatio(
        AppContentContrastColors.mediaActionForeground,
        AppContentContrastColors.mediaActionBackground,
      ),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(
        AppContentContrastColors.mapChromeForeground,
        AppContentContrastColors.mapChromeBackground,
      ),
      greaterThanOrEqualTo(4.5),
    );

    for (final tokens in [AppColorTokens.light, AppColorTokens.dark]) {
      for (final background in [
        tokens.visited,
        tokens.planned,
        tokens.wishlist,
        tokens.success,
        tokens.warning,
        tokens.error,
      ]) {
        expect(
          _contrastRatio(
            AppContentContrastColors.foregroundOn(background),
            background,
          ),
          greaterThanOrEqualTo(4.5),
        );
      }
    }
  });

  testWidgets('shared surfaces react when theme changes', (tester) async {
    Widget app(AppColorTokens tokens) => MaterialApp(
      theme: ThemeData(extensions: [tokens]),
      home: const Scaffold(body: EditorialCard(child: Text('themed surface'))),
    );

    await tester.pumpWidget(app(AppColorTokens.light));
    var decoration = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(EditorialCard),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect(
      (decoration.decoration as BoxDecoration).color,
      AppColorTokens.light.surfaceRaised,
    );

    await tester.pumpWidget(app(AppColorTokens.dark));
    await tester.pumpAndSettle();
    final darkSurfaceColors = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(EditorialCard),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .map((box) => box.color);
    expect(darkSurfaceColors, contains(AppColorTokens.dark.surfaceRaised));
  });

  testWidgets('map picker pin uses dark ink in dark app theme', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark().copyWith(
          extensions: const [AppColorTokens.dark],
        ),
        home: const Scaffold(
          body: Center(
            child: MapPlacePickerPin(semanticsLabel: 'Place the pin'),
          ),
        ),
      ),
    );

    final icon = tester.widget<Icon>(
      find.byIcon(Icons.add_location_alt_rounded),
    );
    expect(icon.color, AppContentContrastColors.darkForeground);
    final pin = tester.widget<DecoratedBox>(find.byType(DecoratedBox).first);
    expect(
      (pin.decoration as BoxDecoration).color,
      AppColorTokens.dark.accentWarm,
    );
  });

  testWidgets('home photo copy stays light in dark app theme', (tester) async {
    await initializeDateFormatting('tr');
    final memory = FeedMemory(
      id: 'dark-hero',
      title: 'Visible over the photo',
      note: 'Readable story',
      entryDateTime: DateTime(2026, 8, 20),
      placeName: 'Ankara',
      countryName: 'Türkiye',
      photoCount: 1,
      firstPhotoPath: '/missing-photo.jpg',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: HomeHeroMemoryCard(
            memory: memory,
            badgeLabel: 'Son Anı',
            viewLabel: 'Anıyı görüntüle',
            emptyTitle: 'Boş',
            emptySubtitle: 'Boş',
            emptyCtaLabel: 'Ekle',
            localeName: 'tr',
            onMemoryTap: () {},
            onEmptyCta: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final title = tester.widget<Text>(find.text('Visible over the photo'));
    expect(title.style?.color, AppContentContrastColors.mediaForeground);
    expect(find.text('Readable story'), findsNothing);
  });
}
