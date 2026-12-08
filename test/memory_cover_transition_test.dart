import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/widgets/memory_hero.dart';

void main() {
  test('memory cover follows a direct rect path without an arc', () {
    final tween = memoryCoverRectTween(
      const Rect.fromLTWH(10, 20, 80, 100),
      const Rect.fromLTWH(30, 40, 280, 360),
    );

    expect(tween, isA<RectTween>());
    expect(tween.lerp(0.5), const Rect.fromLTWH(20, 30, 180, 230));
  });

  test('precache provider uses the exact destination decode width', () {
    final provider = memoryDetailCoverImageProvider(
      path: '/tmp/memory-cover.jpg',
      viewportSize: const Size(392, 850),
      devicePixelRatio: 3.75,
      aspectRatio: 0.75,
    );

    expect(provider, isA<ResizeImage>());
    final resized = provider as ResizeImage;
    expect(resized.width, 1470);
    expect(
      (resized.imageProvider as FileImage).file.path,
      '/tmp/memory-cover.jpg',
    );
  });

  testWidgets(
    'flight shuttle contains the detail canvas throughout the animated Hero rect',
    (tester) async {
      const sourceChild = SizedBox(key: ValueKey('decoded-source'));
      await tester.pumpWidget(
        const MaterialApp(
          home: Column(
            children: [
              Hero(
                key: ValueKey('source-hero'),
                tag: 'source',
                child: sourceChild,
              ),
              Hero(
                key: ValueKey('destination-hero'),
                tag: 'destination',
                child: SizedBox(key: ValueKey('destination-child')),
              ),
            ],
          ),
        ),
      );

      final shuttle = memoryCoverFlightShuttleBuilder(
        tester.element(find.byType(MaterialApp)),
        const AlwaysStoppedAnimation<double>(0.5),
        HeroFlightDirection.push,
        tester.element(find.byKey(const ValueKey('source-hero'))),
        tester.element(find.byKey(const ValueKey('destination-hero'))),
      );

      expect(shuttle, isA<ExcludeSemantics>());
      final animated = (shuttle as ExcludeSemantics).child as AnimatedBuilder;
      final sourceCanvas = animated.child as SizedBox;
      expect(
        sourceCanvas.child,
        same(
          (tester.widget<Hero>(
            find.byKey(const ValueKey('destination-hero')),
          )).child,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(home: SizedBox(width: 280, height: 360, child: shuttle)),
      );
      expect(find.byType(FittedBox), findsOneWidget);
      expect(find.byType(ClipRRect), findsOneWidget);
      expect(
        tester.widget<FittedBox>(find.byType(FittedBox)).fit,
        BoxFit.contain,
      );
    },
  );

  test('memory detail does not fade the Hero endpoint itself', () {
    final source = File(
      'lib/features/memory/presentation/memory_detail_screen.dart',
    ).readAsStringSync();

    expect(source, contains('if (memory.photos.isNotEmpty) ...['));
    expect(
      source,
      isNot(
        contains(
          'AnimatedSectionReveal(\n'
          '                              child: _MemoryHeroPhoto(',
        ),
      ),
    );
    expect(source, contains('_MemoryDetailStateTransition'));
    expect(source, contains('if (!animate) return child;'));
  });

  test('memory route coordinates scene fade and disables snapshotting', () {
    final source = File('lib/app/router.dart').readAsStringSync();

    expect(source, contains('_AppSharedSceneRouteTransition'));
    expect(source, contains('allowSnapshotting: !hasHeroHandoff'));
    expect(source, contains('? AppRouteMotion.sharedElement'));
  });

  test('memory navigation never blocks a tap on cover precaching', () {
    for (final path in <String>[
      'lib/features/home/presentation/memory_feed_screen.dart',
      'lib/features/home/presentation/home_screen.dart',
      'lib/features/trips/presentation/trip_detail_screen.dart',
      'lib/features/poi/presentation/poi_screen.dart',
      'lib/features/home/presentation/on_this_day_screen.dart',
    ]) {
      final source = File(path).readAsStringSync();
      expect(
        source,
        isNot(contains('await precacheMemoryDetailCover(')),
        reason: path,
      );
    }
  });

  test('loaded destination cover is guarded until the route lands', () {
    final source = File(
      'lib/features/memory/presentation/memory_detail_screen.dart',
    ).readAsStringSync();

    expect(source, contains('MemoryHeroArrivalGuard(child: hero)'));
    expect(source, contains('guardArrival: preview != null'));
  });
}
