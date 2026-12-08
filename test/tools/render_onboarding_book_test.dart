import 'dart:io';

import 'package:travel_archive/features/travel_book_v2/application/travel_book_resolved_photo_layout_service.dart';

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';
import 'package:travel_archive/features/travel_book_v2/presentation/travel_book_page_preview_card.dart';

void main() {
  final output = Platform.environment['BOOK_PREVIEW_OUTPUT'];
  testWidgets('render real localized book pages', (tester) async {
    await tester.runAsync(() async {
      final fonts = FontLoader('Inter');
      for (final face in ['regular', 'semibold', 'bold']) {
        fonts.addFont(rootBundle.load('assets/fonts/inter-$face.ttf'));
      }
      const cjkFonts = {'ja': 'jp', 'ko': 'kr', 'zh': 'sc'};
      for (final entry in cjkFonts.entries) {
        final loader = FontLoader('Preview Noto ${entry.key}');
        loader.addFont(
          File(
            'android/cjk_font_${entry.key}/src/main/assets/'
            'noto-sans-${entry.value}-variable.ttf',
          ).readAsBytes().then(ByteData.sublistView),
        );
        await loader.load();
      }
      await fonts.load();
    });
    tester.view.physicalSize = const Size(1188, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const numbers = [2, 1, 3, 4];
    final dimensions = (await tester.runAsync(() async {
      final result = <(int, int)>[];
      for (final number in numbers) {
        final bytes = await File(
          'assets/onboarding/demo_goreme_0$number.jpg',
        ).readAsBytes();
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        result.add((frame.image.width, frame.image.height));
        frame.image.dispose();
        codec.dispose();
      }
      return result;
    }))!;
    PhotoBlock photo(int i, int slot) => PhotoBlock(
      slot: slot,
      photoId: 'sample-$i',
      localPath: File(
        'assets/onboarding/demo_goreme_0${numbers[i]}.jpg',
      ).absolute.path,
      width: dimensions[i].$1,
      height: dimensions[i].$2,
      aspectRatio: dimensions[i].$1 / dimensions[i].$2,
    );
    for (final locale in MemoryMapLocalizations.supportedLocales) {
      final fallbackFont = switch (locale.languageCode) {
        'ja' => 'Preview Noto ja',
        'ko' => 'Preview Noto ko',
        'zh' => 'Preview Noto zh',
        _ => null,
      };
      final theme = AppTheme.lightThemeFor(locale);
      final previewTheme = fallbackFont == null
          ? theme
          : theme.copyWith(
              textTheme: theme.textTheme.apply(
                fontFamilyFallback: [fallbackFont],
              ),
            );
      for (final side in ['left', 'right']) {
        final key = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            theme: previewTheme,
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            home: Builder(
              builder: (context) {
                final l = MemoryMapLocalizations.of(context);
                final left = side == 'left';
                final photos = left
                    ? [photo(0, 0)]
                    : [photo(1, 0), photo(2, 1), photo(3, 2)];
                final layout = const TravelBookResolvedPhotoLayoutService()
                    .resolve(
                      persistedLayout: null,
                      photos: photos,
                      preferredVariant: left
                          ? TravelBookLayoutVariant.heroCaptionEditorial
                          : TravelBookLayoutVariant.trioHeroLeft,
                    )
                    .layout;
                final spec = TravelBookPageSpec(
                  pageKind: TravelBookPageKind.memory,
                  templateId: left
                      ? TravelBookTemplateId.memoryHeroCaption
                      : TravelBookTemplateId.memoryTrio,
                  layoutVariant: left
                      ? TravelBookLayoutVariant.heroCaptionEditorial
                      : TravelBookLayoutVariant.trioHeroLeft,
                  blocks: [
                    ...photos,
                    layout,
                    StoryHeaderBlock(title: l.tourSampleTitle),
                    TextBlock(
                      field: 'title',
                      generatedValue: l.tourSampleTitle,
                    ),
                    if (left)
                      TextBlock(
                        field: 'note',
                        generatedValue: l.tourSampleNote,
                      ),
                  ],
                );
                return RepaintBoundary(
                  key: key,
                  child: Material(
                    child: TravelBookPagePreviewCard(
                      spec: spec,
                      theme: minimalTheme,
                      bookStyle: true,
                      aspectRatio: 297 / 210,
                      localeTag: locale.languageCode,
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
        });
        await tester.pumpAndSettle();
        // File existence and image decoding are separate asynchronous steps.
        // Wait for the actual displayed providers before capturing any locale.
        final providers = tester
            .widgetList<Image>(find.byType(Image))
            .map((widget) => widget.image)
            .toList();
        expect(providers, hasLength(side == 'left' ? 1 : 3));
        final decoded = <int>{};
        final streams = <ImageStream>[];
        final listeners = <ImageStreamListener>[];
        for (var i = 0; i < providers.length; i++) {
          final stream = providers[i].resolve(
            createLocalImageConfiguration(key.currentContext!),
          );
          final listener = ImageStreamListener((info, _) {
            decoded.add(i);
            info.dispose();
          });
          streams.add(stream);
          listeners.add(listener);
          stream.addListener(listener);
        }
        for (
          var attempt = 0;
          decoded.length < providers.length && attempt < 60;
          attempt++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        for (var i = 0; i < streams.length; i++) {
          streams[i].removeListener(listeners[i]);
        }
        expect(
          decoded,
          hasLength(providers.length),
          reason: 'Every sample photo must decode before capture',
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await Directory(output!).create(recursive: true);
          await File(
            '$output/${locale.languageCode}_$side.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
    }
  }, skip: output == null);
}
