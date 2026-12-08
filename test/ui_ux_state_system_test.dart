import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_design.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/widgets/app_state_widgets.dart';
import 'package:travel_archive/core/widgets/editorial_widgets.dart';

void main() {
  test('light semantic colors meet the implemented contrast contract', () {
    final colors = AppColorTokens.light;

    expect(_contrast(colors.textPrimary, colors.appBackground), greaterThan(7));
    expect(
      _contrast(colors.textSecondary, colors.appBackground),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(colors.textMuted, colors.appBackground),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(colors.textMuted, colors.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(AppTheme.lightTheme.textTheme.bodyLarge?.fontFamily, 'Inter');
    expect(AppTheme.darkTheme.textTheme.bodyLarge?.fontFamily, 'Inter');
  });

  test('all supported locales resolve to the unified type system', () {
    for (final locale in const <Locale>[
      Locale('de'),
      Locale('en'),
      Locale('es'),
      Locale('fr'),
      Locale('ja'),
      Locale('ko'),
      Locale('pt'),
      Locale('tr'),
      Locale('zh'),
    ]) {
      final style = AppTheme.lightThemeFor(locale).textTheme.bodyLarge;
      expect(style?.fontFamily, 'Inter', reason: locale.languageCode);
      expect(style?.fontFamilyFallback, isNull, reason: locale.languageCode);
    }
  });

  testWidgets('shared state views expose explanation and recovery semantics', (
    tester,
  ) async {
    var retryCount = 0;
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      _app(
        child: AppStateView(
          kind: AppStateKind.error,
          title: 'Could not load memories',
          message: 'Your existing memories are safe. Try loading them again.',
          primaryActionLabel: 'Retry',
          onPrimaryAction: () => retryCount++,
        ),
      ),
    );

    expect(find.text('Could not load memories'), findsOneWidget);
    expect(find.textContaining('existing memories are safe'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Could not load memories')),
      findsOneWidget,
    );

    await tester.tap(find.text('Retry'));
    expect(retryCount, 1);
    semantics.dispose();
  });

  testWidgets('loading, empty, offline and permission states are explicit', (
    tester,
  ) async {
    for (final kind in <AppStateKind>[
      AppStateKind.loading,
      AppStateKind.empty,
      AppStateKind.filteredEmpty,
      AppStateKind.offline,
      AppStateKind.permissionRequired,
      AppStateKind.permissionDenied,
      AppStateKind.unavailable,
    ]) {
      await tester.pumpWidget(
        _app(
          child: AppStateView(
            kind: kind,
            title: kind.name,
            message: 'A plain-language state explanation.',
          ),
        ),
      );
      expect(find.text(kind.name), findsOneWidget);
      expect(find.text('A plain-language state explanation.'), findsOneWidget);
    }
  });

  testWidgets('core controls remain reachable at 200 percent text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        textScaler: const TextScaler.linear(2),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const EditorialSectionHeader(
                title: 'A deliberately long localized section heading',
                subtitle: 'Supporting copy may wrap over several lines.',
                actionLabel: 'Open all memories',
              ),
              EditorialPrimaryButton(
                label: 'Save this memory with all details',
                icon: Icons.save_rounded,
                onPressed: () {},
                expand: true,
              ),
              const SizedBox(height: AppSpacing.md),
              EditorialSecondaryButton(
                label: 'Choose another location',
                icon: Icons.place_outlined,
                onPressed: () {},
                expand: true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Save this memory with all details'), findsOneWidget);
    expect(
      tester.getSize(find.byType(EditorialPrimaryButton)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('shared system state catalog golden', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        child: RepaintBoundary(
          key: const ValueKey('state-catalog'),
          child: ColoredBox(
            color: AppColorTokens.light.appBackground,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: const [
                AppStateView(
                  compact: true,
                  kind: AppStateKind.loading,
                  title: 'Loading nearby places',
                  message: 'Keeping your last usable results visible.',
                ),
                Divider(height: AppSpacing.xxl),
                AppStateView(
                  compact: true,
                  kind: AppStateKind.empty,
                  title: 'No memories yet',
                  message: 'Add a memory to begin your map.',
                ),
                Divider(height: AppSpacing.xxl),
                AppStateView(
                  compact: true,
                  kind: AppStateKind.offline,
                  title: 'You are offline',
                  message: 'Local content remains available.',
                ),
                Divider(height: AppSpacing.xxl),
                AppStateView(
                  compact: true,
                  kind: AppStateKind.permissionDenied,
                  title: 'Location access is off',
                  message: 'Use the list or enable access in settings.',
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await expectLater(
      find.byKey(const ValueKey('state-catalog')),
      matchesGoldenFile('goldens/ui_ux_state_catalog_430x932.png'),
    );
  });
}

Widget _app({
  required Widget child,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(textScaler: textScaler),
      child: Scaffold(body: SafeArea(child: child)),
    ),
  );
}

double _contrast(Color foreground, Color background) {
  final lighter = foreground.computeLuminance() > background.computeLuminance()
      ? foreground
      : background;
  final darker = foreground.computeLuminance() > background.computeLuminance()
      ? background
      : foreground;
  return (lighter.computeLuminance() + 0.05) /
      (darker.computeLuminance() + 0.05);
}
