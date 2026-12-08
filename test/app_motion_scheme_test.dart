import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_motion.dart';
import 'package:travel_archive/core/motion/motion_transaction.dart';
import 'package:travel_archive/core/performance/motion_performance_monitor.dart';
import 'package:travel_archive/core/widgets/motion_widgets.dart';

void main() {
  group('AppMotionScheme', () {
    test('separates effects from spatial and standard from expressive', () {
      const scheme = AppMotionScheme();

      expect(
        scheme.resolve(kind: AppMotionKind.effects).kind,
        AppMotionKind.effects,
      );
      expect(
        scheme
            .resolve(
              kind: AppMotionKind.spatial,
              emphasis: AppMotionEmphasis.expressive,
            )
            .isPhysicsBased,
        isTrue,
      );
      expect(
        scheme
            .resolve(
              kind: AppMotionKind.effects,
              emphasis: AppMotionEmphasis.expressive,
            )
            .duration,
        greaterThan(scheme.resolve(kind: AppMotionKind.effects).duration),
      );
    });

    testWidgets(
      'Reduce Motion removes travel but keeps brief effect feedback',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(reduceMotion: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );

        late AppMotionScheme scheme;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                scheme = AppMotionScheme.of(context);
                return const SizedBox();
              },
            ),
          ),
        );

        expect(
          scheme.resolve(kind: AppMotionKind.spatial).duration,
          Duration.zero,
        );
        expect(scheme.resolve(kind: AppMotionKind.spatial).spring, isNull);
        expect(
          scheme.resolve(kind: AppMotionKind.effects).duration,
          const Duration(milliseconds: 80),
        );
      },
    );

    test('bridge payload is primitive, bounded and engine-neutral', () {
      const scheme = AppMotionScheme();
      final payload = scheme.toBridgePayload();

      expect(payload['staggerStepMs'], 25);
      expect(payload['maxStaggeredItems'], 3);
      expect(payload['spatialStandardMs'], 240);
      expect(
        payload.values.every((value) => value is num || value is bool),
        isTrue,
      );
    });
  });

  test('reviewed feature choreography uses named component specs', () {
    final lock = File(
      'lib/features/home/presentation/premium_backup_lock.dart',
    ).readAsStringSync();
    final preview = File(
      'lib/core/map_engine/selection/memory_preview/'
      'selected_poi_memory_preview_widget.dart',
    ).readAsStringSync();

    expect(lock, contains('AppComponentMotionSpecs.premiumLockClose'));
    expect(lock, contains('AppComponentMotionSpecs.premiumLockOpen'));
    expect(lock, isNot(contains('Duration(milliseconds: 580)')));
    expect(preview, contains('AppComponentMotionSpecs.mapPreviewInitial'));
    expect(preview, contains('AppMotionKind.effects'));
  });

  test('Nearby direct manipulation preserves release velocity', () {
    final nearby = File(
      'lib/features/nearby/presentation/nearby_list_sheet.dart',
    ).readAsStringSync();

    expect(nearby, contains('AnimationController.unbounded'));
    expect(nearby, contains('AppMotion.sheetSpring'));
    expect(nearby, contains('extentVelocity: -velocity'));
    expect(nearby, contains("name: 'nearby_sheet_settle'"));
    expect(nearby, contains('MotionTransactionOutcome.committed'));
  });

  group('MotionTransaction', () {
    setUp(MotionTransactionRegistry.reset);
    tearDown(MotionTransactionRegistry.reset);

    test('tracks progress and has idempotent completion', () {
      final transaction = MotionTransactionRegistry.begin(
        name: 'sheet_settle',
        source: 'collapsed',
        target: 'expanded',
        ownership: AppMotionOwnership.gesture,
      );

      transaction.updateProgress(0.6);
      expect(transaction.progress, 0.6);
      expect(MotionTransactionRegistry.active, contains(transaction));

      transaction.finish(
        MotionTransactionOutcome.committed,
        releaseVelocity: 1.2,
      );
      transaction.finish(MotionTransactionOutcome.failed);

      expect(transaction.isFinished, isTrue);
      expect(MotionTransactionRegistry.active, isEmpty);
    });

    test('new motion can interrupt stale active transactions', () {
      final first = MotionTransactionRegistry.begin(
        name: 'route',
        source: 'a',
        target: 'b',
        ownership: AppMotionOwnership.appState,
      );
      MotionTransactionRegistry.begin(
        name: 'gesture',
        source: 'b',
        target: 'a',
        ownership: AppMotionOwnership.gesture,
      );

      MotionTransactionRegistry.interruptAll(exceptName: 'gesture');

      expect(first.isFinished, isTrue);
      expect(MotionTransactionRegistry.active.single.name, 'gesture');
    });
  });

  test('motion frame summaries expose tail latency', () {
    final percentiles = MotionFramePercentiles.from(
      List<double>.generate(100, (index) => index + 1),
    );

    expect(percentiles.p95, 95);
    expect(percentiles.p99, 99);
  });

  testWidgets('live counters continue from the rendered value', (tester) async {
    final value = ValueNotifier<double>(40);
    addTearDown(value.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<double>(
          valueListenable: value,
          builder: (context, count, _) => AnimatedCountText(
            value: count,
            duration: const Duration(milliseconds: 200),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('40'), findsOneWidget);

    value.value = 42;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final rendered = double.parse(tester.widget<Text>(find.byType(Text)).data!);
    expect(rendered, greaterThanOrEqualTo(40));
    expect(rendered, lessThanOrEqualTo(42));
  });

  testWidgets('a route entrance budget animates only three structural groups', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MotionEntranceScope(
          child: Column(
            children: List<Widget>.generate(
              5,
              (index) => AnimatedSectionReveal(child: Text('section-$index')),
            ),
          ),
        ),
      ),
    );

    final opacities = tester
        .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
        .map((widget) => widget.opacity)
        .toList(growable: false);
    expect(opacities.where((value) => value == 0), hasLength(3));
    expect(opacities.where((value) => value == 1), hasLength(2));
  });
}
