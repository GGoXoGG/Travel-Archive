import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/editor/travel_book_book_settings_panel.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  test(
    'Appearance translations and Atlas plural forms cover every locale',
    () async {
      final fixtures = <String, Object>{};
      final english = await MemoryMapLocalizations.delegate.load(
        const Locale('en'),
      );
      List<String> appearance(MemoryMapLocalizations l) => [
        l.travelBookPageBackgroundTitle,
        l.travelBookPageBackgroundHelp,
        l.travelBookTextColorTitle,
        l.travelBookTextColorHelp,
        l.travelBookCustomColorLabel,
        l.travelBookTextContrastBlocked,
        l.travelBookTextContrastUseAnyway,
        l.travelBookTextContrastWarningTitle,
        l.travelBookTextContrastWarningBody,
        l.travelBookEditorShowStepTextTitle,
        l.travelBookEditorShowStepTextSubtitle,
        l.travelBookEditorShowWeatherTitle,
        l.travelBookEditorAppearance,
      ];
      for (final locale in MemoryMapLocalizations.supportedLocales) {
        final l = await MemoryMapLocalizations.delegate.load(locale);
        if (locale.languageCode != 'en') {
          for (var i = 0; i < appearance(l).length; i++) {
            expect(
              appearance(l)[i],
              isNot(appearance(english)[i]),
              reason: '${locale.languageCode}: Appearance key $i',
            );
          }
        }
        fixtures[locale.languageCode] = {
          'stats': [
            {'value': '11', 'label': l.atlasCountCountries(11)},
            {'value': '12', 'label': l.atlasCountDestinations(12)},
            {'value': '17', 'label': l.atlasCountPlaces(17)},
            {'value': '5%', 'label': l.homeAtlasMetricExplored},
          ],
          'legend': [
            {'label': l.statsVisited},
            {'label': l.statsPlanned},
            {'label': l.statsWishlist},
          ],
        };
      }
      const singulars = {
        'en': ['Country', 'Destination', 'Place'],
        'tr': ['Ülke', 'Yer', 'Mekan'],
        'de': ['Land', 'Reiseziel', 'Ort'],
        'es': ['País', 'Destino', 'Lugar'],
        'fr': ['Pays', 'Destination', 'Lieu'],
        'it': ['Paese', 'Destinazione', 'Luogo'],
        'pt': ['País', 'Destino', 'Lugar'],
      };
      for (final entry in singulars.entries) {
        final l = await MemoryMapLocalizations.delegate.load(Locale(entry.key));
        expect([
          l.atlasCountCountries(1),
          l.atlasCountDestinations(1),
          l.atlasCountPlaces(1),
        ], entry.value);
      }
      final tr = await MemoryMapLocalizations.delegate.load(const Locale('tr'));
      for (final count in [0, 1, 2, 11, 21, 101]) {
        expect([
          tr.atlasCountCountries(count),
          tr.atlasCountDestinations(count),
          tr.atlasCountPlaces(count),
        ], singulars['tr']);
      }
      final ru = await MemoryMapLocalizations.delegate.load(const Locale('ru'));
      for (final count in [1, 21, 101]) {
        expect(
          [
            ru.atlasCountCountries(count),
            ru.atlasCountDestinations(count),
            ru.atlasCountPlaces(count),
          ],
          ['страна', 'направление', 'место'],
        );
      }
      for (final count in [2, 3, 4, 22, 104]) {
        expect(
          [
            ru.atlasCountCountries(count),
            ru.atlasCountDestinations(count),
            ru.atlasCountPlaces(count),
          ],
          ['страны', 'направления', 'места'],
        );
      }
      for (final count in [0, 5, 11, 12, 14, 25, 111]) {
        expect(
          [
            ru.atlasCountCountries(count),
            ru.atlasCountDestinations(count),
            ru.atlasCountPlaces(count),
          ],
          ['стран', 'направлений', 'мест'],
        );
      }
      final output = File('build/atlas_localization_fixtures.json');
      output.parent.createSync(recursive: true);
      output.writeAsStringSync(jsonEncode(fixtures));
    },
  );

  for (final locale in MemoryMapLocalizations.supportedLocales) {
    for (final width in [320.0, 393.0]) {
      for (final scale in [1.0, 2.0, 3.0]) {
        testWidgets(
          'Appearance ${locale.languageCode} width=$width scale=$scale',
          (tester) async {
            final project = TravelBookProject(
              id: 'book-1',
              sourceState: 'snapshot',
              title: 'Old title',
              themeId: TravelBookThemeId.minimal.name,
              formatId: TravelBookFormatId.polarstepsLandscape297x210.name,
              themeColorId: TravelBookThemeColorId.oceanBlue.name,
              coverStyle: 'photo',
              titleAlignment: 'left',
              coverTitlePosition: TravelBookCoverTitlePosition.leftBottom.name,
              localeTag: 'en',
              mapPagesEnabled: true,
              showStepText: true,
              editorStateVersion: 3,
              generatorVersion: 1,
              layoutEngineVersion: 1,
              draftRevision: 1,
              generatedRevision: 1,
              exportedRevision: 0,
              previewState: TravelBookPreviewState.ready.name,
              status: TravelBookStatus.ready.name,
              createdAt: 1,
              updatedAt: 1,
            );

            const state = TravelBookEditorState(
              cover: TravelBookCoverConfig(title: 'Book', yearLabel: '2026'),
              titlePage: TravelBookTitlePageConfig(title: 'Book'),
              settings: TravelBookBookSettings(),
              steps: [],
            );
            await tester.binding.setSurfaceSize(Size(width, 640));
            addTearDown(() => tester.binding.setSurfaceSize(null));
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightThemeFor(locale),
                locale: locale,
                localizationsDelegates:
                    MemoryMapLocalizations.localizationsDelegates,
                supportedLocales: MemoryMapLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: Scaffold(
                  body: TravelBookBookSettingsPanel(
                    project: project,
                    state: state,
                    onSettingsChanged: (_) {},
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            for (final text in tester.widgetList<Text>(find.byType(Text))) {
              expect(text.maxLines, isNull);
              expect(text.overflow, isNot(TextOverflow.ellipsis));
            }
            final switches = find.byType(SwitchListTile);
            await tester.ensureVisible(switches.last);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final lastRect = tester.getRect(switches.last);
            expect(lastRect.bottom, lessThanOrEqualTo(640));
          },
        );
      }
    }
  }
}
