import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/core/widgets/app_action_cluster.dart';
import 'package:travel_archive/core/widgets/app_aspect_media.dart';
import 'package:travel_archive/core/widgets/app_media_geometry.dart';
import 'package:travel_archive/core/widgets/app_screen_header.dart';
import 'package:travel_archive/core/widgets/app_supporting_content.dart';
import 'package:travel_archive/core/widgets/travel_book_spread_shell.dart';
import 'package:travel_archive/features/gallery/presentation/gallery_justified_layout.dart';

void main() {
  const ratios = [3 / 4, 9 / 16, 1.0, 4 / 3, 16 / 9, 4.0, .125, 8.0];
  for (final ratio in ratios) {
    test('exact aspect fit $ratio including tablet caps', () {
      final rect = fitAspectInside(
        aspectRatio: ratio,
        maxWidth: 900,
        maxHeight: 500,
      );
      expect(rect.width / rect.height, closeTo(ratio, .000001));
      expect(rect.width, lessThanOrEqualTo(900));
      expect(rect.height, lessThanOrEqualTo(500));
      expect(
        coverCropFraction(source: Size(ratio * 1000, 1000), frame: rect),
        closeTo(0, .000001),
      );
    });
    for (final window in [
      const Size(393, 852),
      const Size(820, 1180),
      const Size(1280, 800),
      const Size(1374, 866),
    ]) {
      testWidgets('rendered media rect $ratio in $window', (tester) async {
        tester.view.physicalSize = window;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AppAspectMedia(
                aspectRatio: ratio,
                child: const ColoredBox(key: Key('media'), color: Colors.blue),
              ),
            ),
          ),
        );
        final rect = tester.getRect(find.byKey(const Key('media')));
        expect(rect.width / rect.height, closeTo(ratio, .000001));
        expect((Offset.zero & window).contains(rect.topLeft), isTrue);
        expect(rect.right, lessThanOrEqualTo(window.width));
        expect(rect.bottom, lessThanOrEqualTo(window.height));
      });
    }
  }
  test('invalid metadata and unbounded constraints remain finite', () {
    for (final ratio in [double.nan, double.infinity, -1.0, 0.0]) {
      final size = fitAspectInside(
        aspectRatio: ratio,
        maxWidth: 500,
        maxHeight: 300,
      );
      expect(size.isFinite, isTrue);
      expect(size.width / size.height, closeTo(16 / 9, .000001));
    }
    expect(
      fitAspectInside(
        aspectRatio: 1,
        maxWidth: double.infinity,
        maxHeight: double.infinity,
      ),
      Size.zero,
    );
    expect(
      fitAspectInside(aspectRatio: 1, maxWidth: 0, maxHeight: 20),
      Size.zero,
    );
  });
  test('editorial crop budget and authored art', () {
    expect(
      AppMediaIntent.editorialHero.fitFor(
        source: const Size(300, 400),
        frame: const Size(900, 300),
      ),
      BoxFit.contain,
    );
    expect(
      AppMediaIntent.editorialHero.fitFor(
        source: const Size(400, 300),
        frame: const Size(410, 300),
      ),
      BoxFit.cover,
    );
    for (final intent in [
      AppMediaIntent.archivalDetail,
      AppMediaIntent.remoteReferenceDetail,
      AppMediaIntent.authoredArtwork,
    ]) {
      expect(
        intent.fitFor(
          source: const Size(400, 300),
          frame: const Size(410, 300),
        ),
        BoxFit.contain,
      );
    }
  });
  testWidgets('supporting null has no phantom box or gap', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: AppSupportingContent(
              primary: SizedBox(key: Key('primary'), width: 100, height: 50),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(AppSupportingContent)),
      const Size(100, 50),
    );
  });
  testWidgets('child header intro receives settings width role', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppScreenHeader(
            family: AppScreenHeaderFamily.child,
            contentRole: AppContentRole.settings,
            title: 'Settings',
            subtitle: 'Subtitle',
          ),
        ),
      ),
    );
    expect(
      tester.widget<AppContentIntro>(find.byType(AppContentIntro)).contentRole,
      AppContentRole.settings,
    );
  });
  for (final scale in [1.0, 2.0, 3.0]) {
    testWidgets('wide action bounds and touch size at $scale', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: SizedBox(
                width: 800,
                child: AppActionCluster(
                  children: [
                    FilledButton(
                      onPressed: () {},
                      child: const Text('Add a memory to this place'),
                    ),
                    OutlinedButton(
                      onPressed: () {},
                      child: const Text('Details'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      for (final type in [FilledButton, OutlinedButton]) {
        final size = tester.getSize(find.byType(type));
        expect(size.width, lessThanOrEqualTo(250));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('spread scales uniformly and keeps blank sibling', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 240,
            child: TravelBookSpreadShell(
              firstPage: ColoredBox(color: Colors.blue),
            ),
          ),
        ),
      ),
    );
    final left = tester.getRect(
      find.byKey(const ValueKey('travel-book-spread-page-0')),
    );
    final right = tester.getRect(
      find.byKey(const ValueKey('travel-book-spread-page-1')),
    );
    expect(left.width / left.height, closeTo(297 / 210, .000001));
    expect(left.width, closeTo(right.width, .000001));
    expect(left.height, closeTo(right.height, .000001));
    expect(left.overlaps(right), isFalse);
    expect(find.byKey(const Key('travel-book-blank-page')), findsOneWidget);
  });
  test('gallery adaptive rhythm and exact mixed chronology', () {
    var previousHeight = 0.0;
    for (final width in [393.0, 820.0, 1184.0, 1440.0]) {
      final height = GalleryJustifiedLayoutTokens.rowHeightFor(width);
      expect(height, greaterThan(previousHeight));
      previousHeight = height;
      final rows = buildGalleryJustifiedRows(
        aspectRatios: ratios,
        availableWidth: width,
      );
      expect(
        rows.expand((r) => r.cells).map((c) => c.index),
        List.generate(ratios.length, (i) => i),
      );
      for (final row in rows) {
        for (final cell in row.cells) {
          expect(cell.width / row.height, closeTo(ratios[cell.index], .000001));
        }
      }
    }
  });
}
