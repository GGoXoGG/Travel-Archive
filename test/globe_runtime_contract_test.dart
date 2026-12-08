import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('globe runtime contract', () {
    test('atlas uses the JS WebView globe renderer in a bounded stage', () {
      final source = File(
        'lib/features/globe/presentation/globe3d_screen.dart',
      ).readAsStringSync();

      expect(source, contains('InAppWebView'));
      expect(source, contains('useHybridComposition: true'));
      expect(source, isNot(contains('EagerGestureRecognizer')));
      expect(source, isNot(contains('gestureRecognizers')));
      expect(source, isNot(contains('disableHorizontalScroll: true')));
      expect(source, isNot(contains('disableVerticalScroll: true')));
      expect(source, contains('viewportSize'));
      expect(source, isNot(contains('onPointerMove: _handleGlobePointerMove')));
      expect(source, isNot(contains('MM.dragFromFlutter')));
      expect(source, isNot(contains('HitTestBehavior.translucent')));
      expect(source, contains('atlasCountriesProvider'));
      expect(source, contains('travelStatsProvider'));
      expect(source, contains('atlasCountrySummaryServiceProvider'));
      expect(source, contains("context.push('/country/"));
      expect(source, contains("context.push('/search')"));
      expect(source, contains('MM.setViewportSize'));
      expect(source, contains('AtlasLifecycleCoordinator'));
      expect(source, isNot(contains('takeScreenshot')));
      expect(source, contains('_prepareCountryEntry(iso2)'));
      expect(source, contains('countryBoundaryViewportProvider'));
      expect(source, contains('countryVisibleSurfaceProvider'));
      expect(source, contains('didHaveMemoryPressure'));
      expect(source, contains('_verifyRendererLivenessAfterResume'));
      expect(source, isNot(contains('_prewarmTimer')));
      expect(source, isNot(contains('_prewarmRequested')));
      expect(source, contains('_countryDataDeliveryQueue'));
      expect(source, contains('_pendingStatusesPayload'));
      expect(source, contains('_pendingCountryNamesPayload'));
      expect(source, contains('_scheduleWebViewActivityFromBuild'));
      expect(source, contains('resizeToAvoidBottomInset: false'));
      expect(source, contains('needInitialFocus: false'));
      expect(source, contains('_clearInitialPlatformFocus'));
      expect(source, contains('useOnRenderProcessGone: true'));
      expect(source, contains('onRenderProcessGone:'));
      expect(source, contains('MM.getRenderProbe'));
      expect(source, contains('setAtlasFrameRateMode'));
      expect(source, isNot(contains('pauseTimers')));
      expect(source, isNot(contains('resumeTimers')));
      expect(source, isNot(contains('SunPositionService')));
      expect(source, contains('onViewportReported'));
      expect(source, isNot(contains('MM.setAtlasChrome')));
      expect(source, isNot(contains('FlutterEarthGlobe')));
      expect(source, isNot(contains('FlutterEarthGlobeController')));
      final loaded = source.indexOf('onLoaded: () async');
      final theme = source.indexOf(
        'await _applyGlobeTheme(brightness);',
        loaded,
      );
      final quality = source.indexOf(
        'await _pushBootstrapRenderQuality();',
        loaded,
      );
      final geometry = source.indexOf('await _injectCountryGeoJson();', loaded);
      expect(theme, greaterThan(loaded));
      expect(quality, greaterThan(theme));
      expect(geometry, greaterThan(quality));
      expect(source, contains('_scheduleDeferredAtlasDetail'));
      expect(source, contains('await _injectBoundaryGeoJson('));
      expect(
        File(
          'lib/features/globe/presentation/atlas_editorial_widgets.dart',
        ).existsSync(),
        isFalse,
      );
    });

    test('country colors are delivered again to every WebView runtime', () {
      final source = File(
        'lib/features/globe/presentation/globe3d_screen.dart',
      ).readAsStringSync();

      final webViewAssignment = source.indexOf('_webCtrl = ctrl;');
      final generationReset = source.indexOf(
        '_beginCountryDataDeliveryGeneration();',
        webViewAssignment,
      );
      expect(webViewAssignment, greaterThanOrEqualTo(0));
      expect(generationReset, greaterThan(webViewAssignment));

      final statusDelivery = source.indexOf(
        "await ctrl.evaluateJavascript(source: 'window.MM.setStatuses(\$json);');",
      );
      final deliveredStatusCache = source.indexOf(
        '_lastStatusesPayload = json;',
        statusDelivery,
      );
      expect(statusDelivery, greaterThanOrEqualTo(0));
      expect(deliveredStatusCache, greaterThan(statusDelivery));
      expect(
        source,
        contains('country.id.trim().toUpperCase(): country.status'),
      );

      final initialCountrySync = source.indexOf(
        'await _pushCountryDataIfReady(',
        source.indexOf('onLoaded: () async'),
      );
      final initialSyncComplete = source.indexOf(
        '_atlasLifecycle.markInitialSyncComplete(',
        initialCountrySync,
      );
      expect(initialCountrySync, greaterThanOrEqualTo(0));
      expect(initialSyncComplete, greaterThan(initialCountrySync));
    });

    test('bottom nav persists and syncs the shell branch', () {
      final source = File('lib/app/bottom_nav_shell.dart').readAsStringSync();

      expect(source, contains('_scheduleCurrentTabSync'));
      expect(source, contains('goBranch('));
      // Lifecycle shutdown must bypass the ordinary debounce; otherwise the
      // final tab choice can be lost when the app is backgrounded quickly.
      expect(source, contains('updateTab(tabName, force: true)'));
      expect(source, contains('update(_tabNames[index])'));
      expect(source, contains("['home', 'globe', 'memories', 'nearby']"));
      expect(source, contains('resizeToAvoidBottomInset: !isAtlasBranch'));
    });

    test('globe html exposes viewport sizing and parses as JavaScript', () {
      final html = File('assets/globe/index.html').readAsStringSync();

      expect(html, contains('setViewportSize'));
      expect(html, contains('viewportRevision'));
      expect(html, contains('stale viewport revision'));
      expect(html, contains('getRuntimeState'));
      expect(html, contains('syncGlobeSize'));
      expect(html, isNot(contains('bindManualDragFallback();')));
      expect(html, contains('beginFlutterDrag'));
      expect(html, contains('dragFromFlutter'));
      expect(html, contains('endFlutterDrag'));
      expect(html, contains('id="stats-bar"'));
      expect(html, contains('id="country-card"'));
      // Atlas controls are owned exclusively by the Flutter layer. Keeping
      // a second HTML top bar would duplicate the search control and make it
      // appear independently as the WebView is attached.
      expect(html, isNot(contains('id="atlas-topbar"')));
      expect(html, isNot(contains('id="atlas-search-btn"')));
      expect(html, isNot(contains('id="atlas-tune-btn"')));
      expect(html, isNot(contains('setAtlasChrome')));
      expect(html, contains('setStats'));
      expect(html, contains('showCountryCard'));
      expect(html, contains('selectCountry'));
      expect(
        html,
        contains('polygonAltitude(f => getIso2(f) === iso2 ? 0.04 : 0.006)'),
      );
      expect(html, isNot(contains('onAtlasSearch')));
      expect(html, isNot(contains('onAtlasModeChange')));
      expect(html, contains("polygonLabel(() => '')"));
      expect(html, contains('country-card-open'));
      expect(html, contains('body.country-card-open #stats-bar'));
      expect(html, contains('--nav-clearance: 0px'));
      expect(html, contains('stat-pill-item'));
      expect(html, isNot(contains('stat-icon')));
      expect(
        html,
        contains('stats-dock-enter var(--motion-spatial-expressive)'),
      );
      expect(
        html,
        contains('legend-dock-enter var(--motion-spatial-standard)'),
      );
      expect(html, contains('atlas-first-entrance'));
      expect(html, contains('_hasPlayedAtlasEntrance'));
      expect(html, contains('--motion-stagger-step: 25ms'));
      expect(html, contains('cubic-bezier(.16, 1, .3, 1)'));
      expect(html, contains('@media (prefers-reduced-motion: reduce)'));
      expect(html, contains('--paper: #fffaf1;'));
      expect(html, contains('--legend-bg: #f8efdd;'));
      expect(html, contains('--paper: #0c101b;'));
      expect(html, contains('--legend-bg: #12161a;'));
      expect(
        RegExp(r'border: 0;\s+box-shadow: none;').allMatches(html).length,
        1,
      );
      expect(
        RegExp(
          r'border: 0;\s+background: var\(--legend-bg\);\s+color: var\(--legend-text\);\s+box-shadow: none;',
        ).hasMatch(html),
        isTrue,
      );
      expect(html, isNot(contains('--dock-shadow:')));
      expect(html, isNot(contains('box-shadow: var(--shadow-soft)')));
      expect(html, isNot(contains('box-shadow: var(--legend-shadow)')));
      expect(html, contains('STATUS_PALETTES'));
      expect(html, contains('visited: {'));
      expect(html, contains('planned: {'));
      expect(html, contains('wishlist: {'));
      expect(html, contains('renderLegend'));
      expect(html, contains('renderCountryCard'));
      expect(html, contains('CAMERA_LIMITS'));
      expect(html, contains('worldBorderVisibilityForAltitude'));
      expect(html, contains("far: 'rgba(91,82,72,0.08)'"));
      expect(html, contains("close: 'rgba(91,82,72,0.27)'"));
      expect(
        html,
        contains("if (!force && next === _worldBorderVisibility) return"),
      );
      expect(
        html,
        contains('controls.maxDistance = CAMERA_LIMITS.orbitMaxDistance'),
      );
      expect(
        html,
        contains('controls.minDistance = CAMERA_LIMITS.orbitMinDistance'),
      );
      expect(RegExp(r'_globe\s*=\s*Globe\s*\(').hasMatch(html), isTrue);
      expect(html, contains('animateIn: false'));
      expect(html, contains('waitForGlobeReady: true'));
      expect(html, isNot(contains('preserveDrawingBuffer: false')));
      expect(html, isNot(contains('Math.min(1.15')));
      expect(html, contains('ATLAS_RENDER_PIXEL_RATIOS'));
      expect(html, contains('class AtlasPerformanceMonitor'));
      expect(html, contains('setRenderPixelRatio'));
      expect(html, contains('getCountryTransitionAnchor'));
      expect(html, contains('MAX_RENDERBUFFER_SIZE'));
      expect(html, contains('MAX_TEXTURE_SIZE'));
      expect(html, isNot(contains('class AtlasQualityGovernor')));
      expect(html, contains('getPerformanceSnapshot'));
      expect(html, contains('_lastAppliedSize.width === width'));
      expect(html, contains("pathsData(_boundaryPaths)"));
      expect(html, contains("pathColor(() => getWorldBorderColor())"));
      expect(html, contains("return 'rgba(0,0,0,0)'"));
      expect(html, contains('_globe.pauseAnimation()'));
      expect(html, contains('_globe.resumeAnimation()'));
      expect(html, isNot(contains('backdrop-filter')));
      expect(html, isNot(contains('setSunPose')));
      expect(html, contains("console.info('[MM] runtime ready')"));
      expect(html, contains('Content-Security-Policy'));
      expect(html, contains('href="data:,"'));
      expect(html, contains("connect-src 'self'"));
      expect(html, contains('emitBridge'));
      expect(html, contains('setBridgeSession'));
      expect(html, contains("onCountrySelect: 'countrySelect'"));
      expect(html, contains("onCountryCardOpen: 'countryCardOpen'"));
      expect(html, contains("onCountryCardInfo: 'countryCardInfo'"));
      expect(html, contains("onCountryCardClose: 'countryCardClose'"));
      expect(html, contains('id="card-info-btn"'));
      expect(html, isNot(contains("onAtlasSearch: 'atlasSearch'")));
      expect(html, isNot(contains("onAtlasModeChange: 'atlasModeChange'")));
      expect(html, contains("onGlobeFirstFrame: 'globeFirstFrame'"));
      expect(html, contains('callHandler(handlerName'));
      expect(html, isNot(contains("callHandler('onCountrySelect', iso2")));

      final scriptMatches = RegExp(
        r'<script[^>]*>([\s\S]*?)<\/script>',
        caseSensitive: false,
      ).allMatches(html).toList();
      expect(scriptMatches, hasLength(1));

      final script = scriptMatches.single.group(1)!;
      final result = Process.runSync('node', [
        '-e',
        'new Function(process.argv[1]);',
        script,
      ]);

      expect(
        result.exitCode,
        0,
        reason:
            'Globe runtime script must remain valid JavaScript.\n'
            'stdout: ${result.stdout}\n'
            'stderr: ${result.stderr}',
      );
    });

    test('globe runtime assets are present and declared', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final source = File('assets/globe/index.html').readAsStringSync();

      expect(pubspec, contains('- assets/globe/'));
      expect(pubspec, contains('- assets/globe/vendor/'));
      expect(pubspec, contains('- assets/globe/textures/'));
      expect(File('assets/globe/vendor/globe.gl.min.js').existsSync(), isTrue);
      expect(File('assets/globe/textures/earth_day.jpg').existsSync(), isTrue);
      expect(
        File('assets/globe/textures/earth_night.jpg').existsSync(),
        isTrue,
      );
      expect(
        File('assets/globe/textures/earth_topology.png').existsSync(),
        isTrue,
      );
      expect(File('assets/countries.geo.json').existsSync(), isTrue);
      expect(File('assets/globe/world_borders.geojson').existsSync(), isTrue);
      expect(
        source,
        contains(
          '<link rel="preload" href="./vendor/globe.gl.min.js" as="script">',
        ),
      );
      expect(File('assets/globe/vendor/three.min.js').existsSync(), isFalse);
      expect(
        File('assets/globe/vendor/three.module.min.js').existsSync(),
        isFalse,
      );
    });

    test('vendored globe scripts match their reviewed manifest', () {
      final manifest =
          jsonDecode(
                File('assets/globe/vendor/manifest.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      final entries = manifest['libraries'] as List<dynamic>;
      for (final raw in entries) {
        final entry = raw as Map<String, dynamic>;
        final file = File('assets/globe/vendor/${entry['file']}');
        expect(file.existsSync(), isTrue);
        expect(
          sha256.convert(file.readAsBytesSync()).toString(),
          entry['sha256'],
          reason:
              'A vendored Globe dependency changed without manifest review.',
        );
      }
    });
  });
}
