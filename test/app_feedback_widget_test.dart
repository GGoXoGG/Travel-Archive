import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/widgets/app_state_widgets.dart';

void main() {
  testWidgets('feedback counts the bottom safe area once', (tester) async {
    Future<double> noticeBottom(double safeBottom, {double? anchor}) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQueryData(
              size: const Size(800, 600),
              padding: EdgeInsets.only(bottom: safeBottom),
              viewPadding: EdgeInsets.only(bottom: safeBottom),
            ),
            child: child!,
          ),
          home: Builder(
            builder: (buildContext) {
              context = buildContext;
              return const Scaffold(body: SizedBox.expand());
            },
          ),
        ),
      );
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.saved,
        title: 'Safe area regression',
        bottomInset: anchor,
      );
      await tester.pump();
      final bottom = tester.getRect(find.text('Safe area regression')).bottom;
      await tester.pump(const Duration(seconds: 4));
      return bottom;
    }

    final androidAnchored = await noticeBottom(24, anchor: 180);
    final iosAnchored = await noticeBottom(34, anchor: 180);
    expect(iosAnchored, androidAnchored);
    final withoutInset = await noticeBottom(0);
    final withInset = await noticeBottom(34);
    expect(withoutInset - withInset, 34);
  });

  testWidgets('AppFeedback honors an explicit bottom anchor', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (buildContext) {
            context = buildContext;
            return const Scaffold(body: SizedBox.expand());
          },
        ),
      ),
    );

    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.saved,
      title: 'Anchored above nearby results',
      bottomInset: 180,
    );
    await tester.pump();

    final positioned = find.ancestor(
      of: find.text('Anchored above nearby results'),
      matching: find.byType(Positioned),
    );
    expect(positioned, findsOneWidget);
    expect(tester.widget<Positioned>(positioned).bottom, 192);

    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('AppFeedback can inherit an active surface bottom anchor', (
    tester,
  ) async {
    late BuildContext context;
    final unregister = AppFeedback.registerBottomInsetResolver(() => 180);
    addTearDown(unregister);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (buildContext) {
            context = buildContext;
            return const Scaffold(body: SizedBox.expand());
          },
        ),
      ),
    );

    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.saved,
      title: 'Anchored by active nearby surface',
    );
    await tester.pump();

    final positioned = find.ancestor(
      of: find.text('Anchored by active nearby surface'),
      matching: find.byType(Positioned),
    );
    expect(tester.widget<Positioned>(positioned).bottom, 192);

    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets(
    'AppFeedback replaces passive notices and protects an Undo action',
    (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (buildContext) {
              context = buildContext;
              return const Scaffold(body: SizedBox.expand());
            },
          ),
        ),
      );

      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.saved,
        title: 'First passive state',
      );
      await tester.pump();
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.visited,
        title: 'Latest passive state',
      );
      await tester.pump();
      expect(find.text('First passive state'), findsNothing);
      expect(find.text('Latest passive state'), findsOneWidget);

      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.saved,
        title: 'Moved to Trash',
        actionLabel: 'Undo',
        onAction: () {},
      );
      await tester.pump();
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.neutral,
        title: 'Passive update must wait',
      );
      await tester.pump();
      expect(find.text('Moved to Trash'), findsOneWidget);
      expect(find.text('Passive update must wait'), findsNothing);

      expect(find.byTooltip('Close'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Moved to Trash'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Moved to Trash'), findsNothing);
    },
  );

  testWidgets('an Undo notice can be dismissed without running Undo', (
    tester,
  ) async {
    late BuildContext context;
    var undoCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (buildContext) {
            context = buildContext;
            return const Scaffold(body: SizedBox.expand());
          },
        ),
      ),
    );

    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.saved,
      title: 'Moved to Trash',
      actionLabel: 'Undo',
      onAction: () => undoCalls += 1,
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Close'));
    await tester.pump();

    expect(find.text('Moved to Trash'), findsNothing);
    expect(undoCalls, 0);
  });

  testWidgets('status feedback uses the shared wishlist and planned colors', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Builder(
          builder: (buildContext) {
            context = buildContext;
            return const Scaffold(body: SizedBox.expand());
          },
        ),
      ),
    );

    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.wishlist,
      title: 'Wishlist updated',
    );
    await tester.pump();
    expect(
      tester.widget<Icon>(find.byIcon(Icons.favorite_rounded)).color,
      AppColorTokens.dark.wishlist,
    );

    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.planned,
      title: 'Plan updated',
    );
    await tester.pump();
    expect(
      tester.widget<Icon>(find.byIcon(Icons.event_available_rounded)).color,
      AppColorTokens.dark.planned,
    );

    await tester.pump(const Duration(seconds: 4));
  });
}
