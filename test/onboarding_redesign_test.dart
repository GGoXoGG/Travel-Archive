import 'dart:io';
import 'dart:async';
import 'package:travel_archive/core/services/onboarding_service.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_archive/app/providers/settings_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/features/onboarding/presentation/onboarding_screen.dart';
import 'package:travel_archive/features/globe/application/atlas_frame_signal.dart';
import 'package:travel_archive/features/onboarding/presentation/onboarding_product_scene.dart';
import 'package:travel_archive/features/onboarding/presentation/onboarding_book_spread.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

class _SlowIntro extends OnboardingService {
  _SlowIntro(super.prefs);
  final gate = Completer<void>();
  @override
  Future<void> saveIntroStep(int step) async {
    await gate.future;
    await super.saveIntroStep(step);
  }
}

void main() {
  setUp(() {
    final dispatcher = TestWidgetsFlutterBinding.instance.platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
  });
  setUpAll(() async {
    final font = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/inter-regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/inter-semibold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/inter-bold.ttf'));
    await font.load();
    final iconFile = File(
      '${File(Platform.resolvedExecutable).parent.parent.parent.path}/material_fonts/MaterialIcons-Regular.otf',
    );
    final icons = FontLoader('MaterialIcons')
      ..addFont(
        iconFile.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
      );
    await icons.load();
  });

  for (final locale in MemoryMapLocalizations.supportedLocales) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('product tour ${locale.languageCode}, text scale $scale', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const OnboardingScreen()),
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('home')),
            ),
          ],
        );
        addTearDown(router.dispose);
        final boundary = GlobalKey();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp.router(
              routerConfig: router,
              locale: locale,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: locale.languageCode == 'tr'
                  ? ThemeMode.dark
                  : ThemeMode.light,
              localizationsDelegates:
                  MemoryMapLocalizations.localizationsDelegates,
              supportedLocales: MemoryMapLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: RepaintBoundary(key: boundary, child: child!),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        // Asset IO is real asynchronous work, outside the fake animation clock.
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('welcome-photos')), findsNothing);
        expect(
          find.byKey(const ValueKey('tour-atlas-preview')),
          findsOneWidget,
        );
        for (var step = 0; step < 3; step++) {
          expect(find.byKey(ValueKey('tour-title-$step')), findsOneWidget);
          expect(prefs.getBool('has_seen_onboarding'), isNull);
          expect(tester.takeException(), isNull);
          if (step == 2) {
            expect(
              tester
                  .widget<OnboardingBookSpread>(
                    find.byType(OnboardingBookSpread),
                  )
                  .locale,
              locale.languageCode,
            );
            expect(
              find.byKey(const ValueKey('tour-book-spread')),
              findsOneWidget,
            );
          }
          final explore = find.byKey(const ValueKey('welcome-explore'));
          // Accessibility contract is the actual Material hit target, not a
          // legacy 56px source-code spelling. Exercise every step/locale/scale.
          for (final action in [
            explore,
            find.byKey(const ValueKey('tour-next')),
          ]) {
            if (action.evaluate().isEmpty) continue;
            final size = tester.getSize(action);
            expect(size.width, greaterThanOrEqualTo(48));
            expect(size.height, greaterThanOrEqualTo(48));
            await tester.ensureVisible(action);
            await tester.pump();
            expect(action.hitTestable(), findsOneWidget);
          }
          if (scale == 1) {
            expect(tester.getBottomRight(explore).dy, lessThanOrEqualTo(852));
          }
          if (step < 2) {
            expect(
              tester.getSize(explore).width,
              tester.getSize(find.byKey(const ValueKey('tour-next'))).width,
            );
          }
          final out = Platform.environment['ONBOARDING_SCREENSHOT_DIR'];
          if (out != null &&
              ['en', 'tr'].contains(locale.languageCode) &&
              scale == 1) {
            await tester.runAsync(() async {
              final box =
                  boundary.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary;
              final image = await box.toImage(pixelRatio: 2);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await Directory(out).create(recursive: true);
              await File(
                '$out/tour_${locale.languageCode}_$step.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }
          if (step < 2) {
            final next = find.byKey(const ValueKey('tour-next'));
            await tester.ensureVisible(next);
            await tester.tap(next);
            await tester.pumpAndSettle();
            expect(prefs.getInt('onboarding_product_step'), step + 1);
            await tester.runAsync(() async {
              await Future<void>.delayed(const Duration(milliseconds: 80));
            });
            await tester.pumpAndSettle();
          }
        }
        await tester.ensureVisible(
          find.byKey(const ValueKey('welcome-explore')),
        );
        await tester.tap(find.byKey(const ValueKey('welcome-explore')));
        await tester.pumpAndSettle();
        expect(find.text('home'), findsOneWidget);
        expect(prefs.getBool('has_seen_onboarding'), isTrue);
      });
    }
  }

  testWidgets(
    'resume, back, direct entry and reduced motion on a compact screen',
    (tester) async {
      SharedPreferences.setMockInitialValues({'onboarding_product_step': 1});
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const OnboardingScreen()),
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('home')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.lightTheme,
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tour-title-1')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tour-title-0')), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('tour-atlas-preview')),
        const Offset(80, 0),
      );
      await tester.pumpAndSettle();
      expect(prefs.getBool('has_seen_onboarding'), isNull);
      await tester.ensureVisible(find.byKey(const ValueKey('welcome-explore')));
      await tester.tap(find.byKey(const ValueKey('welcome-explore')));
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('replay starts at the beginning and returns to Settings', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'has_seen_onboarding': true,
      'onboarding_product_step': 2,
    });
    final prefs = await SharedPreferences.getInstance();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/intro'),
              child: const Text('settings'),
            ),
          ),
        ),
        GoRoute(
          path: '/intro',
          builder: (_, _) => const OnboardingScreen(replay: true),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.lightTheme,
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.tap(find.text('settings'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tour-title-0')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('welcome-explore')));
    await tester.tap(find.byKey(const ValueKey('welcome-explore')));
    await tester.pumpAndSettle();
    expect(find.text('settings'), findsOneWidget);
    expect(prefs.getBool('has_seen_onboarding'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('language changes preserve the current scene in landscape', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_product_step': 1});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(852, 393);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: Consumer(
          builder: (_, ref, _) => MaterialApp(
            locale: ref.watch(appLocalePreferenceProvider).locale,
            theme: AppTheme.lightTheme,
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            home: const OnboardingScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.language_rounded));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Türkçe'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Türkçe'));
    await tester.pumpAndSettle();
    expect(find.text('Senin yerlerin.\nSenin hikâyelerin.'), findsOneWidget);
    expect(prefs.getInt('onboarding_product_step'), 1);
    expect(prefs.getBool('has_seen_onboarding'), isNull);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Atlas rotation respects motion, visibility, theme and app lifecycle',
    (tester) async {
      Future<void> show({
        bool reduced = false,
        bool visible = true,
        bool dark = false,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            localizationsDelegates:
                MemoryMapLocalizations.localizationsDelegates,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: TickerMode(
                enabled: visible,
                child: const Center(
                  child: SizedBox(
                    width: 345,
                    child: OnboardingProductScene(step: 0),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }

      String asset() =>
          (tester
                      .widget<Image>(
                        find.byKey(const ValueKey('tour-atlas-preview')),
                      )
                      .image
                  as AssetImage)
              .assetName;
      await show();
      expect(asset(), endsWith('atlas_day_rotation.webp'));
      await show(reduced: true);
      expect(asset(), endsWith('atlas_day_still.webp'));
      await show(visible: false);
      expect(asset(), endsWith('atlas_day_still.webp'));
      await show(dark: true);
      expect(asset(), endsWith('atlas_night_rotation.webp'));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(asset(), endsWith('atlas_night_still.webp'));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(asset(), endsWith('atlas_night_rotation.webp'));
      expect(find.byType(GestureDetector), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
  test(
    'bundled Atlas previews decode as complete infinite rotations',
    () async {
      for (final theme in ['day', 'night']) {
        final data = await rootBundle.load(
          'assets/onboarding/atlas_${theme}_rotation.webp',
        );
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        expect(codec.frameCount, 240);
        expect(codec.repetitionCount, -1);
        final first = await codec.getNextFrame();
        final second = await codec.getNextFrame();
        expect(first.duration, const Duration(milliseconds: 100));
        expect(first.image.width, 512);
        final a = (await first.image.toByteData())!.buffer.asUint8List();
        final b = (await second.image.toByteData())!.buffer.asUint8List();
        expect(a.indexed.any((pixel) => pixel.$2 != b[pixel.$1]), isTrue);
        first.image.dispose();
        second.image.dispose();
        codec.dispose();
      }
    },
  );
  testWidgets('step persistence never inserts a flashing progress strip', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final service = _SlowIntro(prefs);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          onboardingServiceProvider.overrideWithValue(service),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final next = find.byKey(const ValueKey('tour-next'));
    await tester.ensureVisible(next);
    final before = tester.getRect(
      find.byKey(const ValueKey('welcome-explore')),
    );
    await tester.tap(next);
    await tester.pump(const Duration(milliseconds: 30));
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(
      tester.getRect(find.byKey(const ValueKey('welcome-explore'))),
      before,
    );
    service.gate.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tour-title-1')), findsOneWidget);
  });

  for (final reduced in [false, true]) {
    for (final outcome in ['ready', 'back', 'timeout', 'route-away']) {
      testWidgets('Atlas handoff $outcome with reduced motion $reduced', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final signal = ValueNotifier(false);
        addTearDown(signal.dispose);
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const OnboardingScreen()),
            GoRoute(
              path: '/onboarding',
              builder: (_, _) => const OnboardingScreen(),
            ),
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('home-target')),
            ),
            GoRoute(
              path: '/globe',
              builder: (_, _) => const Scaffold(body: Text('atlas-target')),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              atlasFrameSignalProvider.overrideWithValue(signal),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              theme: AppTheme.lightTheme,
              localizationsDelegates:
                  MemoryMapLocalizations.localizationsDelegates,
              supportedLocales: MemoryMapLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: reduced),
                child: child!,
              ),
            ),
          ),
        );
        await tester.pump();
        final source = tester.getRect(
          find.byKey(const ValueKey('tour-open-atlas')),
        );
        await tester.tap(find.byKey(const ValueKey('tour-open-atlas')));
        await tester.pump();
        final globe = find.byKey(const ValueKey('atlas-handoff-globe'));
        var previous = tester.getSize(globe).width;
        if (!reduced) {
          expect(
            previous,
            closeTo(source.width, .01),
            reason: 'The first overlay frame must match the visible preview',
          );
          expect(tester.getCenter(globe), source.center);
        }
        for (var frame = 0; frame < 32; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          final current = tester.getSize(globe);
          expect(
            current.width,
            greaterThanOrEqualTo(previous - .001),
            reason: 'Globe must never shrink during expansion, frame $frame',
          );
          expect(
            current.width,
            lessThanOrEqualTo(393.001),
            reason: 'Globe must never overshoot its final size',
          );
          expect(current.height, closeTo(current.width, .001));
          previous = current.width;
        }
        expect(previous, closeTo(393, .001));
        final handoff = find.byKey(const ValueKey('atlas-handoff'));
        expect(handoff, findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        expect(handoff, findsOneWidget);
        expect(find.text('Loading...'), findsOneWidget);
        switch (outcome) {
          case 'ready':
            signal.value = true;
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 250));
            break;
          case 'back':
            await tester.tap(find.byIcon(Icons.arrow_back_rounded));
            break;
          case 'timeout':
            await tester.pump(const Duration(seconds: 9));
            break;
          case 'route-away':
            router.go('/home');
            break;
        }
        await tester.pumpAndSettle();
        expect(handoff, findsNothing);
        if (outcome == 'ready') {
          expect(find.text('atlas-target'), findsOneWidget);
        } else if (outcome == 'route-away') {
          expect(find.text('home-target'), findsOneWidget);
        } else {
          expect(find.byType(OnboardingScreen), findsOneWidget);
        }
        await tester.pumpWidget(const SizedBox());
        expect(prefs.getBool('has_seen_onboarding'), isTrue);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
