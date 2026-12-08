import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/widgets/app_screen_header.dart';
import 'package:travel_archive/core/widgets/editorial_widgets.dart';

void main() {
  test('approved page composition tokens stay stable', () {
    expect(AppSpacing.pageHorizontal, 20);
    expect(AppSpacing.headerToContent, 24);
    expect(AppSpacing.sectionGap, 28);
    expect(AppSpacing.siblingGap, 12);
    expect(AppSpacing.maxContentWidth, 720);
    expect(AppRadius.compactSurface, 16);
    expect(AppRadius.card, 22);
    expect(AppRadius.hero, 28);
  });

  test('approved typography hierarchy stays stable', () {
    const color = Colors.black;
    expect(AppTypography.rootTitle(color).fontSize, 30);
    expect(AppTypography.childTitle(color).fontSize, 22);
    expect(AppTypography.sectionHeading(color).fontSize, 20);
    expect(AppTypography.cardHeading(color).fontSize, 17);
    expect(AppTypography.bodyPrimary(color).fontSize, 16);
    expect(AppTypography.meta(color).fontSize, 14);
  });

  test('app themes expose editorial color tokens', () {
    expect(
      AppTheme.darkTheme.extension<AppColorTokens>()?.appBackground,
      AppColorTokens.dark.appBackground,
    );
    expect(
      AppTheme.lightTheme.extension<AppColorTokens>()?.appBackground,
      AppColorTokens.light.appBackground,
    );
  });

  test(
    'const-safe roles and theme tokens share the authoritative light palette',
    () {
      expect(AppColorRoles.surface, AppColorTokens.light.surface);
      expect(AppColorRoles.textPrimary, AppColorTokens.light.textPrimary);
      expect(AppColorRoles.textMuted, AppColorTokens.light.textMuted);
      expect(
        AppColorRoles.primaryActionDark,
        AppColorTokens.light.primaryActionDark,
      );
      expect(AppColorRoles.outlineStrong, AppColorTokens.light.outlineStrong);
    },
  );

  testWidgets('editorial primitives render inside the dark app theme', (
    tester,
  ) async {
    var primaryTapCount = 0;
    var iconTapCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        home: Scaffold(
          body: Column(
            children: [
              EditorialSectionHeader(
                title: 'Recent memories',
                subtitle: 'A quiet archive of places.',
                actionLabel: 'See all',
                onActionPressed: () {},
              ),
              EditorialCard(child: const Text('Paper card'), onTap: () {}),
              EditorialPrimaryButton(
                label: 'Continue',
                icon: Icons.arrow_forward_rounded,
                onPressed: () => primaryTapCount++,
              ),
              EditorialSecondaryButton(
                label: 'Later',
                icon: Icons.schedule_rounded,
                onPressed: () {},
              ),
              EditorialIconButton(
                icon: Icons.favorite_border_rounded,
                tooltip: 'Favorite',
                onPressed: () => iconTapCount++,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Recent memories'), findsOneWidget);
    expect(find.text('Paper card'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.tap(find.byIcon(Icons.favorite_border_rounded));

    expect(primaryTapCount, 1);
    expect(iconTapCount, 1);
  });

  testWidgets('editorial primary button supports loading state', (
    tester,
  ) async {
    var tapCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: EditorialPrimaryButton(
            label: 'Saving',
            isLoading: true,
            onPressed: () => tapCount++,
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.tap(find.text('Saving'));
    expect(tapCount, 0);
  });

  testWidgets('primary and icon controls honor approved minimum geometry', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EditorialPrimaryButton(label: 'Continue', onPressed: () {}),
              EditorialIconButton(icon: Icons.close_rounded, onPressed: () {}),
            ],
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(FilledButton)).height,
      greaterThanOrEqualTo(56),
    );
    expect(tester.getSize(find.byType(IconButton)).height, 48);
  });

  testWidgets('compact icon controls keep a 48dp target around a 40dp visual', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: EditorialIconButton(
            icon: Icons.arrow_back_rounded,
            size: 40,
            onPressed: () => taps += 1,
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(IconButton)), const Size.square(48));
    expect(
      tester.getSize(
        find.byKey(const ValueKey<String>('editorial-icon-visual')),
      ),
      const Size.square(40),
    );
    await tester.tapAt(
      tester.getTopLeft(find.byType(IconButton)) + const Offset(3, 24),
    );
    expect(taps, 1);
  });

  testWidgets('screen header families use stable approved title hierarchy', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Column(
            children: [
              AppScreenHeader(
                family: AppScreenHeaderFamily.root,
                title: 'Archive',
              ),
              AppScreenHeader(
                family: AppScreenHeaderFamily.child,
                title: 'Statistics',
                leading: SizedBox.square(dimension: 48),
                trailing: SizedBox.square(dimension: 48),
              ),
            ],
          ),
        ),
      ),
    );

    expect(tester.widget<Text>(find.text('Archive')).style?.fontSize, 30);
    expect(tester.widget<Text>(find.text('Statistics')).style?.fontSize, 22);
  });

  testWidgets('default screen header follows width-driven compact padding', (
    tester,
  ) async {
    Future<Size> pumpHeader(Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: AppScreenHeader(
              key: ValueKey<String>('adaptive-header'),
              family: AppScreenHeaderFamily.child,
              title: 'Create memory',
            ),
          ),
        ),
      );
      return tester.getSize(find.byKey(const ValueKey('app-top-bar')));
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final portraitSize = await pumpHeader(const Size(390, 844));
    final landscapeSize = await pumpHeader(const Size(800, 360));

    expect(portraitSize.height, 56);
    expect(landscapeSize.height, 56);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'child screen title is optically centered with its back control',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: AppScreenHeader(
              family: AppScreenHeaderFamily.child,
              eyebrow: '2 / 2',
              title: 'Import memories',
              subtitle: 'Confirm the place',
              leading: SizedBox.square(
                key: ValueKey<String>('header-leading'),
                dimension: 48,
              ),
              trailing: SizedBox.square(dimension: 48),
            ),
          ),
        ),
      );

      final leading = tester.getRect(
        find.byKey(const ValueKey<String>('header-leading')),
      );
      final title = tester.getRect(find.text('Import memories'));
      final eyebrow = tester.getRect(find.text('2 / 2'));
      final subtitle = tester.getRect(find.text('Confirm the place'));

      expect(title.center.dy, closeTo(leading.center.dy, 0.5));
      expect(eyebrow.top, greaterThan(title.bottom));
      expect(subtitle.top, greaterThan(eyebrow.bottom));
    },
  );
}
