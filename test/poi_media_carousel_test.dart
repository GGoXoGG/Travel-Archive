import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/poi_content/poi_content_models.dart';
import 'package:travel_archive/core/poi_content/poi_content_request_session.dart';
import 'package:travel_archive/core/poi_content/poi_content_store.dart';
import 'package:travel_archive/core/poi_content/poi_media_disk_cache.dart';
import 'package:travel_archive/features/poi/presentation/poi_ui.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('missing media exposes an explicit retry action', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        theme: AppTheme.lightTheme,
        localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
        supportedLocales: MemoryMapLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            height: 188,
            child: PoiPhotoPlaceholder(
              label: 'Fotoğraf kullanılamıyor',
              onRetry: () => retries++,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextButton));
    expect(retries, 1);
    expect(find.text('Fotoğraf kullanılamıyor'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(393, 852),
    const Size(852, 393),
    const Size(1024, 1366),
  ]) {
    testWidgets('loads only visited thumbnails with stable height at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = PoiContentStore(pathOverride: ':memory:', now: () => 1000);
      final cache = _RecordingPoiMediaDiskCache(store);
      addTearDown(cache.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          home: Scaffold(
            body: PoiMediaCarousel(
              media: const [_first, _second, _third],
              cache: cache,
              unavailableLabel: 'Photo unavailable',
            ),
          ),
        ),
      );
      await tester.pump();

      expect(cache.requests, ['first']);
      final initialHeight = tester.getSize(find.byType(PageView)).height;
      expect(find.byIcon(Icons.info_outline_rounded), findsNothing);

      await tester.drag(find.byType(PageView), Offset(-size.width * .8, 0));
      await tester.pump(const Duration(milliseconds: 400));

      expect(cache.requests, ['first', 'second']);
      expect(cache.requests, isNot(contains('third')));
      expect(tester.getSize(find.byType(PageView)).height, initialHeight);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}

class _RecordingPoiMediaDiskCache extends PoiMediaDiskCache {
  final List<String> requests = <String>[];

  _RecordingPoiMediaDiskCache(super.store);

  @override
  Future<File?> thumbnailFile(
    PoiMediaAsset asset, {
    PoiContentRequestSession? session,
  }) async {
    requests.add(asset.assetKey);
    return null;
  }
}

const _first = PoiMediaAsset(
  canonicalKey: 'wikidata:Q1',
  assetKey: 'first',
  position: 0,
  origin: 'wikidata_p18',
  fileTitle: 'File:First.jpg',
  thumbnailUrl: 'https://upload.wikimedia.org/first.jpg',
  originalUrl: 'https://upload.wikimedia.org/first-original.jpg',
  sourcePageUrl: 'https://commons.wikimedia.org/wiki/File:First.jpg',
  mimeType: 'image/jpeg',
  width: 1200,
  height: 800,
  licenseName: 'CC BY-SA 4.0',
  attributionRequired: true,
  fetchedAt: 1000,
  expiresAt: 2000,
);

const _second = PoiMediaAsset(
  canonicalKey: 'wikidata:Q1',
  assetKey: 'second',
  position: 1,
  origin: 'wikimedia_commons_category',
  fileTitle: 'File:Second.jpg',
  thumbnailUrl: 'https://upload.wikimedia.org/second.jpg',
  originalUrl: 'https://upload.wikimedia.org/second-original.jpg',
  sourcePageUrl: 'https://commons.wikimedia.org/wiki/File:Second.jpg',
  mimeType: 'image/jpeg',
  width: 800,
  height: 1200,
  licenseName: 'CC BY-SA 4.0',
  attributionRequired: true,
  fetchedAt: 1000,
  expiresAt: 2000,
);

const _third = PoiMediaAsset(
  canonicalKey: 'wikidata:Q1',
  assetKey: 'third',
  position: 2,
  origin: 'wikimedia_commons_category',
  fileTitle: 'File:Third.jpg',
  thumbnailUrl: 'https://upload.wikimedia.org/third.jpg',
  originalUrl: 'https://upload.wikimedia.org/third-original.jpg',
  sourcePageUrl: 'https://commons.wikimedia.org/wiki/File:Third.jpg',
  mimeType: 'image/jpeg',
  width: 1200,
  height: 800,
  licenseName: 'CC BY-SA 4.0',
  attributionRequired: true,
  fetchedAt: 1000,
  expiresAt: 2000,
);
