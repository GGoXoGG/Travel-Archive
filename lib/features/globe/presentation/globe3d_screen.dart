import '../application/atlas_frame_signal.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_design.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/country_surface_providers.dart';
import '../../../app/providers/dashboard_providers.dart';
import '../../../app/providers/entity_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../app/router.dart';
import '../../../core/database/app_database.dart';
import '../../../core/performance/performance_diagnostics.dart';
import '../../../core/services/localized_content_service.dart';
import '../../../core/services/provider_log_sanitizer.dart';
import '../../../core/services/stats_service.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/utils/locale_formatters.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../application/atlas_country_summary_service.dart';
import '../application/atlas_lifecycle_coordinator.dart';
import '../application/globe_bridge_contract.dart';
import 'atlas_accessible_browser.dart';
import '../../../l10n/app_localizations.dart';

void _logGlobeDiag(String message) {
  if (kDebugMode || kProfileMode) {
    debugPrint('[Globe3D] ${ProviderLogSanitizer.redact(message)}');
  }
}

const MethodChannel _globePerformanceChannel = MethodChannel(
  'memory_map/performance',
);

Future<void> _enableGlobeWebViewDebuggingIfSupported() async {
  if (!kDebugMode && !kProfileMode) return;
  try {
    await _globePerformanceChannel.invokeMethod<bool>('enableWebViewDebugging');
  } on MissingPluginException {
    // Non-Android platforms do not need the Android WebView debug hook.
  } on PlatformException catch (error) {
    _logGlobeDiag('webview debugging unavailable code=${error.code}');
  }
}

Future<void> _setAndroidAtlasFrameRateMode(String mode) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    final state = await _globePerformanceChannel.invokeMethod<Object?>(
      'setAtlasFrameRateMode',
      <String, Object?>{'mode': mode},
    );
    if (kDebugMode || kProfileMode) {
      _logGlobeDiag('frame-rate mode=$mode state=$state');
    }
  } on MissingPluginException {
    // Android is the only platform with this compositor hint.
  } on PlatformException catch (error) {
    _logGlobeDiag('frame-rate hint unavailable code=${error.code}');
  }
}

const _globeAssetLoaderDomain = 'appassets.androidplatform.net';
const _globeAssetLoaderAssetPath = '/assets/';
const _globeAssetLoaderGlobePath = '/assets/flutter_assets/assets/globe/';
const _globeAssetLoaderDocumentPath = '${_globeAssetLoaderGlobePath}index.html';

@visibleForTesting
bool shouldUseAndroidGlobeAssetLoader({
  required bool isWeb,
  required TargetPlatform platform,
}) {
  return !isWeb && platform == TargetPlatform.android;
}

bool get _usesAndroidGlobeAssetLoader => shouldUseAndroidGlobeAssetLoader(
  isWeb: kIsWeb,
  platform: defaultTargetPlatform,
);

@visibleForTesting
String globeThemeForBrightness(Brightness brightness) =>
    brightness == Brightness.dark ? 'night' : 'day';

WebUri get _androidGlobeAssetDocumentUri =>
    WebUri('https://$_globeAssetLoaderDomain$_globeAssetLoaderDocumentPath');

String _globeRequestCategory(Object? value) {
  if (value == null) return 'request/none';
  final uri = Uri.tryParse(value.toString());
  if (uri == null) return 'request/invalid';
  if (isTrustedGlobeAssetUri(uri)) return 'request/local-asset';
  return ProviderLogSanitizer.endpointCategory(uri);
}

@visibleForTesting
bool isTrustedGlobeAssetUri(Uri? uri) {
  if (uri == null || uri.pathSegments.contains('..')) return false;
  final path = uri.path;
  if (uri.scheme == 'file') {
    return path.startsWith('/android_asset/flutter_assets/assets/globe/') ||
        path.contains('/assets/globe/');
  }
  return uri.scheme == 'https' &&
      uri.host == _globeAssetLoaderDomain &&
      !uri.hasPort &&
      uri.userInfo.isEmpty &&
      !uri.hasQuery &&
      !uri.hasFragment &&
      path.startsWith(_globeAssetLoaderGlobePath);
}

/// Only a confirmed missing APK-local document is fatal to Atlas. Connectivity
/// and generic WebView errors are deliberately not part of Atlas availability:
/// the renderer has no network dependency.
@visibleForTesting
bool shouldFailGlobeAssetLoad({
  required Uri? uri,
  required bool isMainFrame,
  required int? statusCode,
}) {
  return isMainFrame && isTrustedGlobeAssetUri(uri) && (statusCode ?? 0) >= 400;
}

@visibleForTesting
bool retainGlobeWebViewAfterFirstMount({
  required bool hasMounted,
  required bool shouldBeActive,
}) {
  return hasMounted || shouldBeActive;
}

class Globe3DScreen extends ConsumerStatefulWidget {
  const Globe3DScreen({super.key});

  @override
  ConsumerState<Globe3DScreen> createState() => _Globe3DScreenState();
}

class _Globe3DScreenState extends ConsumerState<Globe3DScreen>
    with WidgetsBindingObserver {
  InAppWebViewController? _webCtrl;
  bool _isAppVisible = true;
  bool _isGlobeTabActive = false;
  bool _disposed = false;
  bool? _lastAppliedWebActive;
  bool? _lastAppliedWebSuspended;
  Future<void> _webActivityQueue = Future<void>.value();
  int _webActivityRequestGeneration = 0;
  bool _pausedBecauseInactiveLogged = false;
  Locale? _currentLocale;
  List<Country>? _latestCountries;
  StatsDashboardData? _latestStats;
  String? _lastStatusesPayload;
  String? _pendingStatusesPayload;
  String? _lastCountryNamesPayload;
  String? _pendingCountryNamesPayload;
  int _countryDataDeliveryGeneration = 0;
  Future<void> _countryDataDeliveryQueue = Future<void>.value();
  String? _lastStatsPayload;
  String? _lastLegendPayload;
  ProviderSubscription<String>? _tabSubscription;
  ProviderSubscription<AsyncValue<List<Country>>>? _countriesSubscription;
  ProviderSubscription<AsyncValue<StatsDashboardData>>? _statsSubscription;
  ProviderSubscription<AsyncValue<int>>? _geoRevisionSubscription;
  final _countriesNotifier = ValueNotifier<List<Country>>(<Country>[]);
  final _selectedCountryIso2 = ValueNotifier<String?>(null);
  final _atlasLifecycle = AtlasLifecycleCoordinator();
  Timer? _inactiveReleaseTimer;
  Timer? _atlasMetricsTimer;
  int _countryEntryPreparationGeneration = 0;
  bool _resumeLivenessProbePending = false;
  bool? _lastScheduledBuildActivity;
  bool _buildActivitySyncQueued = false;
  String? _lastMotionPreferencesPayload;
  String? _lastAppliedGlobeTheme;
  GlobeBridgeSession? _bridgeSession;

  bool _hasMountedWebView = false;
  bool _hasEstablishedCanonicalInitialView = false;
  int? _deferredAtlasDetailMountGeneration;

  bool get _ready => _atlasLifecycle.acceptsRendererCommands;
  late final ValueNotifier<bool> _frameSignal;

  bool get _loadFailed => _atlasLifecycle.value.isFailed;
  bool get _firstFrameReady => _atlasLifecycle.value.hasStableFrame;
  int get _webViewMountGeneration => _atlasLifecycle.mountGeneration;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _frameSignal = ref.read(atlasFrameSignalProvider);
    _frameSignal.value = false;
    _atlasLifecycle.addListener(_onAtlasLifecycleChanged);
    _isGlobeTabActive = ref.read(currentTabProvider) == 'globe';
    if (_isGlobeTabActive) {
      unawaited(_enableGlobeWebViewDebuggingIfSupported());
      _atlasLifecycle.requestMount(shouldBeActive: true);
    }
    // Do not prewarm Chromium/WebView from Home. Atlas is intentionally lazy:
    // its platform view and renderer are created only when the Globe tab is
    // actually selected. Hidden WebView construction was measurable startup
    // work and merely moved the same stall behind the first Home frame.
    routerProvider.routerDelegate.addListener(_onRouteChanged);
    _tabSubscription = ref.listenManual<String>(currentTabProvider, (
      previous,
      next,
    ) {
      if (_disposed || !mounted) return;
      final isGlobeTabActive = next == 'globe';
      if (_isGlobeTabActive == isGlobeTabActive) return;
      if (isGlobeTabActive) {
        unawaited(_enableGlobeWebViewDebuggingIfSupported());
        _atlasLifecycle.requestMount(shouldBeActive: _isAppVisible);
      }
      _atlasLifecycle.setDesiredActivity(isGlobeTabActive && _isAppVisible);
      setState(() => _isGlobeTabActive = isGlobeTabActive);
      unawaited(_syncWebViewActivity());
    });
    _countriesSubscription = ref.listenManual<AsyncValue<List<Country>>>(
      atlasCountriesProvider,
      (previous, next) {
        if (_disposed || !mounted) return;
        next.whenData((countries) {
          if (_disposed || !mounted) return;
          _latestCountries = countries;
          _countriesNotifier.value = countries;
          unawaited(_pushCountryDataIfReady(countries));
        });
      },
      fireImmediately: true,
    );
    _statsSubscription = ref.listenManual<AsyncValue<StatsDashboardData>>(
      travelStatsProvider,
      (previous, next) {
        if (_disposed || !mounted) return;
        next.whenData((stats) {
          if (_disposed || !mounted) return;
          _latestStats = stats;
          if (_currentLocale != null) {
            _pushStatsToJS(stats, context.l10n);
          }
        });
      },
      fireImmediately: true,
    );
    _geoRevisionSubscription = ref.listenManual<AsyncValue<int>>(
      countryUserGeoRevisionProvider,
      (previous, next) {
        if (_disposed ||
            !mounted ||
            !next.hasValue ||
            previous?.hasValue != true) {
          return;
        }
        if (previous!.requireValue == next.requireValue) return;
        final iso2 = _selectedCountryIso2.value;
        if (iso2 != null) unawaited(_refreshSelectedCountrySummary(iso2));
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    if (_currentLocale != locale) {
      _currentLocale = locale;
      // Locale changes are a new delivery generation. Serializing country-data
      // bridge writes below guarantees an older locale can never finish after
      // and overwrite the newer locale payload.
      _beginLocalizedCountryDataDeliveryGeneration();
      _lastStatsPayload = null;
      _lastLegendPayload = null;
      unawaited(_pushCountryDataIfReady(_latestCountries));
      final stats = _latestStats;
      if (stats != null) {
        _pushStatsToJS(stats, context.l10n);
      }
    }
    unawaited(_pushMotionPreferences());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed || !mounted) return;
    final isVisible = state == AppLifecycleState.resumed;
    if (_isAppVisible == isVisible) return;
    if (!isVisible) {
      _resumeLivenessProbePending = true;
      unawaited(_captureGlobeViewState());
    }
    setState(() => _isAppVisible = isVisible);
    unawaited(_syncWebViewActivity());
  }

  @override
  void didHaveMemoryPressure() {
    if (_disposed || !mounted || _isGlobeTabActive) return;
    _webActivityRequestGeneration++;
    _webCtrl = null;
    _bridgeSession = null;
    _lastAppliedWebActive = null;
    _lastAppliedWebSuspended = null;
    _lastAppliedGlobeTheme = null;
    _hasMountedWebView = false;
    _atlasLifecycle.releaseForMemoryPressure();
  }

  @override
  void dispose() {
    _disposed = true;
    _frameSignal.value = false;
    _webActivityRequestGeneration++;
    _webCtrl = null;
    _bridgeSession = null;
    _lastAppliedWebActive = null;
    _lastAppliedWebSuspended = null;
    _lastAppliedGlobeTheme = null;
    _inactiveReleaseTimer?.cancel();
    _atlasMetricsTimer?.cancel();
    _countryEntryPreparationGeneration++;
    routerProvider.routerDelegate.removeListener(_onRouteChanged);
    _tabSubscription?.close();
    _countriesSubscription?.close();
    _statsSubscription?.close();
    _geoRevisionSubscription?.close();
    _countriesNotifier.dispose();
    _selectedCountryIso2.dispose();
    _atlasLifecycle.removeListener(_onAtlasLifecycleChanged);
    _atlasLifecycle.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onAtlasLifecycleChanged() {
    if (!_disposed && mounted) {
      _frameSignal.value = _firstFrameReady && !_loadFailed;
      setState(() {});
    }
  }

  void _onRouteChanged() {
    if (_disposed || !mounted) return;
    unawaited(_syncWebViewActivity());
  }

  void _tryRevealGlobe() {
    if (_disposed || !mounted) return;
    _atlasLifecycle.setDesiredActivity(_shouldWebViewBeActive);
  }

  Future<void> _pushMotionPreferences({bool force = false}) async {
    final ctrl = _webCtrl;
    if (_disposed || !mounted || ctrl == null || !_ready) return;
    final preferences = AppMotion.preferencesOf(context);
    final scheme = AppMotion.schemeOf(context);
    final payload = jsonEncode({
      ...scheme.toBridgePayload(),
      'reduceMotion': preferences.reduceMotion,
      'accessibleNavigation': preferences.accessibleNavigation,
      'cameraDurationMs': preferences.reduceMotion
          ? 0
          : AppMotion.globeFocus.inMilliseconds,
      'polygonDurationMs': preferences.reduceMotion
          ? 0
          : AppMotion.standard.inMilliseconds,
      'autoRotate': !preferences.reduceMotion,
    });
    if (!force && _lastMotionPreferencesPayload == payload) return;
    try {
      await ctrl.evaluateJavascript(
        source:
            'if(window.MM && window.MM.setMotionPreferences) '
            'window.MM.setMotionPreferences($payload);',
      );
      _lastMotionPreferencesPayload = payload;
    } catch (error) {
      if (_isDisposedControllerError(error)) {
        _recoverDisposedWebController(
          ctrl,
          operation: 'motion preference sync',
        );
        return;
      }
      _logGlobeDiag('motion preference sync failed: $error');
    }
  }

  Future<void> _syncWebViewActivity() {
    if (_disposed || !mounted) return Future<void>.value();
    final requestGeneration = ++_webActivityRequestGeneration;
    // A StatefulShell branch can report its shell route rather than
    // `/globe` as the final GoRouter match. The branch provider is the stable
    // ownership signal; coupling startup to a literal path left a blank Atlas
    // on Android even though its tab was selected. TickerMode still pauses
    // the persistent host underneath nested routes.
    final shouldBeActive = _shouldWebViewBeActive;
    // Returning from a child map route is just as risky for a hardware
    // WebView as returning from an app pause. The renderer may have been
    // paused while its Android surface was detached, so prove it is alive
    // before trusting the retained instance again.
    if (!shouldBeActive && _lastAppliedWebActive == true) {
      _resumeLivenessProbePending = true;
    }
    _atlasLifecycle.setDesiredActivity(shouldBeActive);

    if (shouldBeActive) {
      _inactiveReleaseTimer?.cancel();
      _pausedBecauseInactiveLogged = false;
      _startAtlasMetricsTimer();
    } else {
      _atlasMetricsTimer?.cancel();
      _scheduleInactiveRendererRelease();
      _logPausedBecauseInactive();
    }

    _webActivityQueue = _webActivityQueue.then(
      (_) => _applyWebViewActivity(
        requestGeneration: requestGeneration,
        shouldBeActive: shouldBeActive,
      ),
    );
    if (shouldBeActive && _resumeLivenessProbePending) {
      _resumeLivenessProbePending = false;
      unawaited(
        _webActivityQueue.then(
          (_) => _verifyRendererLivenessAfterResume(requestGeneration),
        ),
      );
    }
    return _webActivityQueue;
  }

  /// TickerMode changes after a route or StatefulShell branch transition has
  /// completed. The provider listener can observe the old TickerMode value and
  /// leave an otherwise visible WebView paused forever. Reconcile on the next
  /// committed frame, where the platform view has its final visibility.
  void _scheduleWebViewActivityFromBuild(bool buildShouldBeActive) {
    if (_disposed || !mounted) return;
    if (_lastScheduledBuildActivity == buildShouldBeActive &&
        !_buildActivitySyncQueued) {
      return;
    }
    _lastScheduledBuildActivity = buildShouldBeActive;
    if (_buildActivitySyncQueued) return;
    _buildActivitySyncQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _buildActivitySyncQueued = false;
      if (_disposed || !mounted) return;
      final settledShouldBeActive = _shouldWebViewBeActive;
      _lastScheduledBuildActivity = settledShouldBeActive;
      if (_lastAppliedWebActive == settledShouldBeActive) return;
      unawaited(_syncWebViewActivity());
    });
  }

  bool get _shouldWebViewBeActive =>
      _ready &&
      _isAppVisible &&
      _isGlobeTabActive &&
      TickerMode.valuesOf(context).enabled;

  Future<void> _applyWebViewActivity({
    required int requestGeneration,
    required bool shouldBeActive,
  }) async {
    if (_disposed ||
        !mounted ||
        requestGeneration != _webActivityRequestGeneration) {
      return;
    }
    final ctrl = _webCtrl;
    final shouldSuspendWebView = !_isAppVisible;
    if (ctrl == null ||
        (_lastAppliedWebActive == shouldBeActive &&
            _lastAppliedWebSuspended == shouldSuspendWebView)) {
      return;
    }

    try {
      // Native pause/resume are Android-only. Every platform controls the
      // globe animation through MM.setActive below.
      if (_usesAndroidGlobeAssetLoader &&
          !shouldSuspendWebView &&
          _lastAppliedWebSuspended != false) {
        await ctrl.resume();
        if (!_canContinueWebActivity(requestGeneration, ctrl)) return;
      }
      await ctrl.evaluateJavascript(
        source:
            'if(window.MM && window.MM.setActive) window.MM.setActive($shouldBeActive);',
      );
      if (!_canContinueWebActivity(requestGeneration, ctrl)) return;
      if (_usesAndroidGlobeAssetLoader && shouldSuspendWebView) {
        await ctrl.pause();
        if (!_canContinueWebActivity(requestGeneration, ctrl)) return;
      }
      _lastAppliedWebActive = shouldBeActive;
      _lastAppliedWebSuspended = shouldSuspendWebView;
    } catch (error, stackTrace) {
      _lastAppliedWebActive = null;
      _lastAppliedWebSuspended = null;
      if (_isDisposedControllerError(error)) {
        _recoverDisposedWebController(ctrl, operation: 'activity sync');
        return;
      }
      _logGlobeDiag('syncWebViewActivity failed: $error');
      if (kDebugMode) {
        debugPrintStack(stackTrace: stackTrace);
      }
    }
  }

  bool _canContinueWebActivity(
    int requestGeneration,
    InAppWebViewController ctrl,
  ) {
    final canContinue =
        requestGeneration == _webActivityRequestGeneration &&
        _isCurrentWebController(ctrl);
    if (!canContinue) {
      // A partially applied request cannot be treated as authoritative. The
      // latest queued request must re-apply its complete desired state.
      _lastAppliedWebActive = null;
      _lastAppliedWebSuspended = null;
    }
    return canContinue;
  }

  void _recoverDisposedWebController(
    InAppWebViewController ctrl, {
    required String operation,
  }) {
    if (_disposed || !mounted || !identical(ctrl, _webCtrl)) return;
    final shouldBeActive = _isAppVisible && _isGlobeTabActive;
    if (!_atlasLifecycle.recoverOnce(shouldBeActive: shouldBeActive)) {
      _logGlobeDiag('$operation exhausted automatic recovery; showing retry');
      _atlasLifecycle.fail(mountGeneration: _webViewMountGeneration);
      return;
    }
    _logGlobeDiag('$operation remounting WebView');
    _webActivityRequestGeneration++;
    _webCtrl = null;
    _lastAppliedWebActive = null;
    _lastAppliedWebSuspended = null;
    _lastAppliedGlobeTheme = null;
    _lastStatusesPayload = null;
    _lastCountryNamesPayload = null;
    _lastStatsPayload = null;
    _lastLegendPayload = null;
    _hasMountedWebView = false;
    setState(() {});
  }

  void _recoverGoneWebRenderer(InAppWebViewController ctrl) {
    _logGlobeDiag('renderer process gone; remounting retained WebView');
    _recoverDisposedWebController(ctrl, operation: 'renderer process gone');
  }

  void _markLoadFailed() {
    if (!mounted || _disposed || _firstFrameReady || _loadFailed) return;
    _atlasLifecycle.fail(mountGeneration: _webViewMountGeneration);
  }

  void _retryGlobe() {
    _atlasLifecycle.retry(shouldBeActive: _isAppVisible && _isGlobeTabActive);
    _lastMotionPreferencesPayload = null;
    _lastAppliedGlobeTheme = null;
    _lastStatsPayload = null;
    _lastLegendPayload = null;
    _webCtrl = null;
    _bridgeSession = null;
    _hasMountedWebView = false;
    setState(() {});
  }

  void _scheduleInactiveRendererRelease() {
    _inactiveReleaseTimer?.cancel();
    if (!_hasMountedWebView || _isGlobeTabActive) return;
    _inactiveReleaseTimer = Timer(const Duration(minutes: 3), () {
      if (_disposed || !mounted || _isGlobeTabActive) return;
      _releaseInactiveRenderer();
    });
  }

  void _releaseInactiveRenderer() {
    _webActivityRequestGeneration++;
    _webCtrl = null;
    _bridgeSession = null;
    _lastAppliedWebActive = null;
    _lastAppliedWebSuspended = null;
    _lastAppliedGlobeTheme = null;
    _hasMountedWebView = false;
    _atlasLifecycle.releaseForMemoryPressure();
    if (mounted) setState(() {});
  }

  void _logPausedBecauseInactive() {
    if (_pausedBecauseInactiveLogged) return;
    _pausedBecauseInactiveLogged = true;
    _logGlobeDiag('paused because inactive');
  }

  void _startAtlasMetricsTimer() {
    if ((!kDebugMode && !kProfileMode) || _disposed || !mounted) return;
    _atlasMetricsTimer?.cancel();
    _atlasMetricsTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_logRuntimeProbe()),
    );
  }

  Future<void> _applyGlobeTheme(Brightness brightness) async {
    final ctrl = _webCtrl;
    if (_disposed || !mounted || ctrl == null || !_ready) return;
    final theme = globeThemeForBrightness(brightness);
    if (_lastAppliedGlobeTheme == theme) return;
    _lastAppliedGlobeTheme = theme;
    try {
      await ctrl.evaluateJavascript(
        source:
            'if(window.MM && window.MM.setTheme) window.MM.setTheme("$theme");',
      );
    } catch (error, stackTrace) {
      if (identical(ctrl, _webCtrl) && _lastAppliedGlobeTheme == theme) {
        _lastAppliedGlobeTheme = null;
      }
      if (_isDisposedControllerError(error)) {
        _recoverDisposedWebController(ctrl, operation: 'theme update');
        return;
      }
      _logGlobeDiag('applyTheme failed: $error');
      if (kDebugMode) {
        debugPrintStack(stackTrace: stackTrace);
      }
    }
  }

  Future<void> _pushFixedRenderQuality() async {
    final ctrl = _webCtrl;
    if (_disposed || !mounted || ctrl == null || !_ready) return;
    final decision = ref.read(atlasQualityServiceProvider).loadDecision();
    final dpr = decision.renderPixelRatio.toStringAsFixed(2);
    final diagnostics = kDebugMode || kProfileMode;
    await ctrl.evaluateJavascript(
      source:
          'if(window.MM){'
          'window.MM.setDiagnosticsEnabled(${diagnostics ? 'true' : 'false'});'
          'window.MM.setRenderPixelRatio($dpr);'
          '}',
    );
    _logGlobeDiag(
      'fixed quality tier=${decision.tier.name} dpr=$dpr reason=${decision.reason}',
    );
  }

  Future<void> _pushBootstrapRenderQuality() async {
    final ctrl = _webCtrl;
    if (_disposed || !mounted || ctrl == null || !_ready) return;
    final diagnostics = kDebugMode || kProfileMode;
    await ctrl.evaluateJavascript(
      source:
          'if(window.MM){'
          'window.MM.setDiagnosticsEnabled(${diagnostics ? 'true' : 'false'});'
          'window.MM.setRenderPixelRatio(1.35);'
          '}',
    );
    _logGlobeDiag('bootstrap quality dpr=1.35');
  }

  Future<void> _logRuntimeProbe() async {
    final ctrl = _webCtrl;
    if ((!kDebugMode && !kProfileMode) ||
        _disposed ||
        !mounted ||
        ctrl == null ||
        !_ready) {
      return;
    }
    try {
      final state = await ctrl.evaluateJavascript(
        source:
            'JSON.stringify(window.MM && window.MM.getRuntimeState ? window.MM.getRuntimeState() : {missing:true})',
      );
      _logGlobeDiag('runtime state=$state');
      final probe = await ctrl.evaluateJavascript(
        source:
            'JSON.stringify(window.MM && window.MM.getRenderProbe ? window.MM.getRenderProbe() : {missing:true})',
      );
      _logGlobeDiag('render probe=$probe');
    } catch (error, stackTrace) {
      if (_isDisposedControllerError(error)) {
        _recoverDisposedWebController(ctrl, operation: 'runtime probe');
        return;
      }
      _logGlobeDiag('runtime probe failed: $error');
      if (kDebugMode) {
        debugPrintStack(stackTrace: stackTrace);
      }
    }
  }

  void _beginCountryDataDeliveryGeneration() {
    _countryDataDeliveryGeneration++;
    _lastStatusesPayload = null;
    _pendingStatusesPayload = null;
    _lastCountryNamesPayload = null;
    _pendingCountryNamesPayload = null;
  }

  void _beginLocalizedCountryDataDeliveryGeneration() {
    _countryDataDeliveryGeneration++;
    _lastCountryNamesPayload = null;
    _pendingCountryNamesPayload = null;
  }

  bool _canCommitCountryDataDelivery(
    InAppWebViewController ctrl,
    int deliveryGeneration,
  ) {
    return !_disposed &&
        mounted &&
        identical(ctrl, _webCtrl) &&
        deliveryGeneration == _countryDataDeliveryGeneration;
  }

  Future<void> _pushStatuses(
    List<Country> countries, {
    required InAppWebViewController ctrl,
    required int deliveryGeneration,
  }) async {
    if (_disposed || !mounted || !_ready) return;
    final statusMap = <String, String>{
      for (final country in countries)
        country.id.trim().toUpperCase(): country.status,
    };
    final json = jsonEncode(statusMap);
    if (_lastStatusesPayload == json || _pendingStatusesPayload == json) return;
    _pendingStatusesPayload = json;
    try {
      await ctrl.evaluateJavascript(source: 'window.MM.setStatuses($json);');
      if (_canCommitCountryDataDelivery(ctrl, deliveryGeneration)) {
        _lastStatusesPayload = json;
      }
    } finally {
      if (_pendingStatusesPayload == json) _pendingStatusesPayload = null;
    }
  }

  Future<void> _pushCountryNames(
    List<Country> countries,
    LocalizedContentService localizedContent,
    Locale locale, {
    required InAppWebViewController ctrl,
    required int deliveryGeneration,
  }) async {
    if (_disposed || !mounted || !_ready) return;
    final localizedNames = <String, String>{
      for (final country in countries)
        country.id.trim().toUpperCase(): localizedContent.countryDisplayName(
          country,
          locale,
        ),
    };
    final json = jsonEncode(localizedNames);
    if (_lastCountryNamesPayload == json ||
        _pendingCountryNamesPayload == json) {
      return;
    }
    _pendingCountryNamesPayload = json;
    try {
      await ctrl.evaluateJavascript(
        source: 'window.MM.setCountryNames($json);',
      );
      if (_canCommitCountryDataDelivery(ctrl, deliveryGeneration)) {
        _lastCountryNamesPayload = json;
      }
    } finally {
      if (_pendingCountryNamesPayload == json) {
        _pendingCountryNamesPayload = null;
      }
    }
  }

  Future<void> _pushCountryDataIfReady(
    List<Country>? countries, {
    bool propagateFailure = false,
  }) {
    final ctrl = _webCtrl;
    final locale = _currentLocale;
    if (_disposed ||
        !mounted ||
        ctrl == null ||
        !_ready ||
        countries == null ||
        locale == null) {
      return Future<void>.value();
    }

    final deliveryGeneration = _countryDataDeliveryGeneration;
    final countrySnapshot = List<Country>.unmodifiable(countries);
    final operation = _countryDataDeliveryQueue.then((_) async {
      if (!_canCommitCountryDataDelivery(ctrl, deliveryGeneration)) return;
      final localizedContent = ref.read(localizedContentServiceProvider);
      try {
        await _pushStatuses(
          countrySnapshot,
          ctrl: ctrl,
          deliveryGeneration: deliveryGeneration,
        );
        if (!_canCommitCountryDataDelivery(ctrl, deliveryGeneration)) return;
        await _pushCountryNames(
          countrySnapshot,
          localizedContent,
          locale,
          ctrl: ctrl,
          deliveryGeneration: deliveryGeneration,
        );
      } catch (error, stackTrace) {
        if (_isDisposedControllerError(error)) {
          _recoverDisposedWebController(ctrl, operation: 'country data push');
          return;
        }
        _logGlobeDiag('pushCountryData failed: $error');
        if (kDebugMode || kProfileMode) {
          debugPrintStack(stackTrace: stackTrace);
        }
        if (propagateFailure) rethrow;
      }
    });

    // Keep the serialization queue healthy even when a caller requests
    // failure propagation (for example initial renderer synchronization).
    _countryDataDeliveryQueue = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }

  Future<void> _injectCountryGeoJson() async {
    final ctrl = _webCtrl;
    if (_disposed || !mounted || ctrl == null) return;
    final result = await ctrl.callAsyncJavaScript(
      functionBody: r'''
        if (!window.MM || !window.MM.loadGeoJsonFromUrl) {
          throw new Error('geojson_loader_unavailable');
        }
        return await window.MM.loadGeoJsonFromUrl('../countries.geo.json');
      ''',
    );
    if (!_isCurrentWebController(ctrl)) return;
    if (result == null || result.error != null) {
      throw StateError('atlas_country_geometry_load_failed');
    }
    _logGlobeDiag(
      'atlas country geometry loaded in WebView count=${result.value}',
    );
  }

  Future<void> _injectBoundaryGeoJson({
    required InAppWebViewController ctrl,
    required int mountGeneration,
  }) async {
    if (!_isCurrentWebController(ctrl) ||
        mountGeneration != _webViewMountGeneration) {
      return;
    }
    final result = await ctrl.callAsyncJavaScript(
      functionBody: r'''
        if (!window.MM || !window.MM.loadBoundaryGeoJsonFromUrl) {
          throw new Error('boundary_loader_unavailable');
        }
        return await window.MM.loadBoundaryGeoJsonFromUrl('./world_borders.geojson');
      ''',
    );
    if (!_isCurrentWebController(ctrl) ||
        mountGeneration != _webViewMountGeneration) {
      return;
    }
    if (result == null || result.error != null) {
      throw StateError('atlas_boundary_geometry_load_failed');
    }
    _logGlobeDiag(
      'atlas boundary geometry loaded in WebView count=${result.value}',
    );
  }

  void _scheduleDeferredAtlasDetail({
    required InAppWebViewController? ctrl,
    required int mountGeneration,
  }) {
    if (ctrl == null ||
        _deferredAtlasDetailMountGeneration == mountGeneration) {
      return;
    }
    _deferredAtlasDetailMountGeneration = mountGeneration;
    unawaited(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!_isCurrentWebController(ctrl) ||
          mountGeneration != _webViewMountGeneration ||
          !_firstFrameReady) {
        return;
      }
      try {
        await _pushFixedRenderQuality();
      } catch (error) {
        if (_isDisposedControllerError(error)) {
          _recoverDisposedWebController(
            ctrl,
            operation: 'deferred render quality',
          );
        } else {
          _logGlobeDiag('deferred render quality failed: $error');
        }
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!_isCurrentWebController(ctrl) ||
          mountGeneration != _webViewMountGeneration ||
          !_firstFrameReady) {
        return;
      }
      try {
        await _injectBoundaryGeoJson(
          ctrl: ctrl,
          mountGeneration: mountGeneration,
        );
      } catch (error) {
        if (_isDisposedControllerError(error)) {
          _recoverDisposedWebController(
            ctrl,
            operation: 'deferred boundary geometry',
          );
        } else {
          _logGlobeDiag('deferred boundary geometry failed: $error');
        }
      }
    }());
  }

  int _reportViewport(Size size) {
    final update = _atlasLifecycle.updateViewport(
      width: size.width,
      height: size.height,
    );
    return update?.revision ?? _atlasLifecycle.value.viewport?.revision ?? 0;
  }

  Future<void> _pushBridgeSessionToJS() async {
    final ctrl = _webCtrl;
    final session = _bridgeSession;
    if (ctrl == null || session == null || _disposed || !mounted) return;
    final payload = jsonEncode(session.value);
    await ctrl.evaluateJavascript(
      source:
          'if(window.MM && window.MM.setBridgeSession) window.MM.setBridgeSession($payload);',
    );
  }

  bool _isCurrentWebController(InAppWebViewController ctrl) {
    return !_disposed && mounted && identical(ctrl, _webCtrl);
  }

  bool _isDisposedControllerError(Object error) {
    final message = error.toString();
    return message.contains('used after being disposed') ||
        message.contains('has been disposed') ||
        message.contains('disposed');
  }

  void _recoverIfDisposed(
    InAppWebViewController ctrl,
    Object error,
    String operation,
  ) {
    if (_isDisposedControllerError(error)) {
      _recoverDisposedWebController(ctrl, operation: operation);
    }
  }

  Future<void> _confirmFirstFrameFallback(
    InAppWebViewController? ctrl,
    int mountGeneration,
  ) async {
    final viewport = _atlasLifecycle.value.viewport;
    if (ctrl == null ||
        viewport == null ||
        !_isCurrentWebController(ctrl) ||
        mountGeneration != _webViewMountGeneration) {
      return;
    }
    try {
      final raw = await ctrl
          .evaluateJavascript(
            source:
                'window.MM && window.MM.getRuntimeState '
                '? JSON.stringify(window.MM.getRuntimeState()) : null;',
          )
          .timeout(const Duration(seconds: 2));
      if (!_isCurrentWebController(ctrl) ||
          mountGeneration != _webViewMountGeneration) {
        return;
      }
      final state = _decodeRuntimeState(raw);
      final confirmed =
          state?['runtimeReady'] == true &&
          state?['globeReady'] == true &&
          state?['viewportRevision'] == viewport.revision &&
          (state?['canvasWidth'] as num? ?? 0) > 0 &&
          (state?['canvasHeight'] as num? ?? 0) > 0;
      if (confirmed) {
        _atlasLifecycle.markFirstStableFrame(
          mountGeneration: mountGeneration,
          viewportRevision: viewport.revision,
        );
        _scheduleDeferredAtlasDetail(
          ctrl: ctrl,
          mountGeneration: mountGeneration,
        );
      } else {
        _logGlobeDiag('first-frame fallback probe not ready');
      }
    } catch (error) {
      if (_isDisposedControllerError(error)) {
        _recoverDisposedWebController(ctrl, operation: 'first-frame probe');
      }
    }
  }

  Future<void> _verifyRendererLivenessAfterResume(int requestGeneration) async {
    final ctrl = _webCtrl;
    final viewport = _atlasLifecycle.value.viewport;
    if (_disposed ||
        !mounted ||
        ctrl == null ||
        viewport == null ||
        !_ready ||
        requestGeneration != _webActivityRequestGeneration) {
      return;
    }
    try {
      final raw = await ctrl.evaluateJavascript(
        source:
            'window.MM && window.MM.getRuntimeState '
            '? JSON.stringify(window.MM.getRuntimeState()) : null;',
      );
      if (!_isCurrentWebController(ctrl) ||
          requestGeneration != _webActivityRequestGeneration) {
        return;
      }
      final state = _decodeRuntimeState(raw);
      final renderProbeRaw = await ctrl
          .evaluateJavascript(
            source:
                'window.MM && window.MM.getRenderProbe '
                '? JSON.stringify(window.MM.getRenderProbe()) : null;',
          )
          .timeout(const Duration(seconds: 2));
      if (!_isCurrentWebController(ctrl) ||
          requestGeneration != _webActivityRequestGeneration) {
        return;
      }
      final renderProbe = _decodeRuntimeState(renderProbeRaw);
      final isHealthy =
          state != null &&
          state['runtimeReady'] == true &&
          state['globeReady'] == true &&
          state['viewportRevision'] == viewport.revision &&
          state['forcedWidth'] == viewport.width &&
          state['forcedHeight'] == viewport.height &&
          (state['canvasWidth'] as num? ?? 0) > 0 &&
          (state['canvasHeight'] as num? ?? 0) > 0 &&
          renderProbe != null &&
          renderProbe['hasCanvas'] == true &&
          renderProbe['renderedFrame'] == true &&
          (renderProbe['width'] as num? ?? 0) > 0 &&
          (renderProbe['height'] as num? ?? 0) > 0 &&
          (renderProbe['alphaSamples'] as num? ?? 0) > 0 &&
          (renderProbe['error'] as String? ?? '').isEmpty;
      if (!isHealthy) {
        _recoverDisposedWebController(ctrl, operation: 'resume liveness probe');
      } else {
        _logGlobeDiag('resume renderer liveness verified');
      }
    } catch (error) {
      if (_isDisposedControllerError(error)) {
        _recoverDisposedWebController(ctrl, operation: 'resume liveness probe');
      } else {
        _logGlobeDiag('resume liveness probe failed: $error');
        _recoverDisposedWebController(ctrl, operation: 'resume liveness probe');
      }
    }
  }

  Map<String, Object?>? _decodeRuntimeState(dynamic raw) {
    try {
      dynamic decoded = raw;
      if (decoded is String) decoded = jsonDecode(decoded);
      if (decoded is String) decoded = jsonDecode(decoded);
      if (decoded is! Map) return null;
      return <String, Object?>{
        for (final entry in decoded.entries)
          if (entry.key is String) entry.key as String: entry.value,
      };
    } catch (_) {
      return null;
    }
  }

  Future<void> _captureGlobeViewState() async {
    final ctrl = _webCtrl;
    if (_disposed || !mounted || ctrl == null || !_ready) return;
    try {
      final result = await ctrl.evaluateJavascript(
        source:
            'window.MM && window.MM.getViewState '
            '? JSON.stringify(window.MM.getViewState()) : null;',
      );
      if (result == null) return;
      dynamic decoded = result;
      if (decoded is String) {
        decoded = jsonDecode(decoded);
        if (decoded is String) decoded = jsonDecode(decoded);
      }
      if (decoded is! Map) return;
      final lat = (decoded['lat'] as num?)?.toDouble();
      final lng = (decoded['lng'] as num?)?.toDouble();
      final altitude = (decoded['altitude'] as num?)?.toDouble();
      if (lat == null || lng == null || altitude == null) return;
      await ref
          .read(sessionServiceProvider)
          .updateMapPosition(lat, lng, altitude, mapKey: 'globe', force: true);
    } catch (error) {
      if (_isDisposedControllerError(error)) {
        _recoverDisposedWebController(ctrl, operation: 'view state capture');
      } else {
        _logGlobeDiag('view state capture failed: $error');
      }
    }
  }

  Future<void> _restoreGlobeViewState() async {
    final ctrl = _webCtrl;
    if (_disposed || !mounted || ctrl == null || !_ready) return;
    final restored = ref
        .read(sessionServiceProvider)
        .restoreMapPositionFor('globe');
    if (restored == null) return;
    final payload = jsonEncode({
      'lat': restored.lat,
      'lng': restored.lon,
      'altitude': restored.zoom,
    });
    try {
      await ctrl.evaluateJavascript(
        source:
            'if(window.MM && window.MM.restoreViewState) '
            'window.MM.restoreViewState($payload);',
      );
    } catch (error) {
      if (_isDisposedControllerError(error)) {
        _recoverDisposedWebController(ctrl, operation: 'view state restore');
      } else {
        _logGlobeDiag('view state restore failed: $error');
      }
    }
  }

  void _prepareCountryEntry(String countryId) {
    final performanceSpan = PerformanceDiagnostics.begin(
      'screen_data',
      'country_entry_prepare',
    );
    final generation = ++_countryEntryPreparationGeneration;
    final locale = _currentLocale ?? Localizations.localeOf(context);
    final policy = ref
        .read(countrySurfacePolicyRegistryProvider)
        .policyFor(countryId);
    final surfaceType = policy.defaultSurfaceType;
    final surfaceArgs = (
      countryId: countryId,
      surfaceType: surfaceType,
      selectedAdmin1Code: null as String?,
      languageCode: locale.languageCode as String?,
    );
    final stopwatch = Stopwatch()..start();
    unawaited(
      Future.wait<Object?>(<Future<Object?>>[
            ref.read(countryProvider(countryId).future),
            ref.read(destinationsByCountryProvider(countryId).future),
            ref.read(countryBoundaryViewportProvider(countryId).future),
            ref.read(countryVisibleSurfaceProvider(surfaceArgs).future),
          ])
          .then((_) {
            stopwatch.stop();
            if (_disposed || generation != _countryEntryPreparationGeneration) {
              performanceSpan.finish(
                fields: const <String, Object?>{'outcome': 'stale'},
              );
              return;
            }
            performanceSpan.finish(
              fields: const <String, Object?>{'outcome': 'ready'},
            );
            _logGlobeDiag(
              'country entry prepared iso=$countryId '
              'durationMs=${stopwatch.elapsedMilliseconds}',
            );
          })
          .catchError((Object error) {
            stopwatch.stop();
            performanceSpan.finish(error: error);
            if (!_disposed &&
                generation == _countryEntryPreparationGeneration) {
              _logGlobeDiag(
                'country entry preparation failed iso=$countryId '
                'type=${error.runtimeType}',
              );
            }
            return null;
          }),
    );
  }

  Future<void> _navigateToCountry([String? countryId]) async {
    final selectedIso2 = countryId ?? _selectedCountryIso2.value;
    if (selectedIso2 != null && mounted) {
      unawaited(_captureGlobeViewState());
      _logGlobeDiag('country CTA iso=$selectedIso2');
      context.push('/country/$selectedIso2/map');
    }
  }

  Future<void> _navigateToCountryInfo([String? countryId]) async {
    final selectedIso2 = countryId ?? _selectedCountryIso2.value;
    if (selectedIso2 != null && mounted) {
      unawaited(_captureGlobeViewState());
      _logGlobeDiag('country info CTA iso=$selectedIso2');
      final explore = await context.push<bool>('/country/$selectedIso2/info');
      if (explore == true && mounted) {
        await _navigateToCountry(selectedIso2);
      }
    }
  }

  void _openCountryFromBrowser(Country country) {
    if (!mounted) return;
    _selectedCountryIso2.value = country.id;
    unawaited(_captureGlobeViewState());
    context.push('/country/${country.id}');
  }

  void _showCountryOnGlobe(Country country) {
    _selectedCountryIso2.value = country.id;
    _showCountryCardViaJS(
      country.id,
      context.l10n,
      Localizations.localeOf(context),
    );
    _prepareCountryEntry(country.id);
    final ctrl = _webCtrl;
    if (ctrl != null && _ready) {
      final payload = jsonEncode({
        'iso2': country.id,
        'lat': country.lat,
        'lng': country.lon,
      });
      unawaited(
        ctrl
            .evaluateJavascript(
              source:
                  'if(window.MM && window.MM.selectCountry) '
                  'window.MM.selectCountry($payload);',
            )
            .catchError(
              (error) =>
                  _recoverIfDisposed(ctrl, error, 'accessible map focus'),
            ),
      );
    }
    _showCountryCardViaJS(
      country.id,
      context.l10n,
      Localizations.localeOf(context),
    );
  }

  Future<void> _openAccessibleCountryBrowser() {
    final colors = AppColorTokens.of(context);
    return showAppModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.appBackground,
      builder: (sheetContext) => ValueListenableBuilder<String?>(
        valueListenable: _selectedCountryIso2,
        builder: (context, selectedCountryId, _) => SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.88,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: ExcludeSemantics(
                  child: DecoratedBox(
                    key: const Key('atlas-country-browser-inline-handle'),
                    decoration: BoxDecoration(
                      color: colors.outlineStrong.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: const SizedBox(width: 44, height: 5),
                  ),
                ),
              ),
              Expanded(
                child: AtlasAccessibleBrowser(
                  selectedCountryId: selectedCountryId,
                  embedded: true,
                  onSelected: (country) =>
                      _selectedCountryIso2.value = country.id,
                  onOpenCountry: (country) {
                    Navigator.of(sheetContext).pop();
                    _openCountryFromBrowser(country);
                  },
                  onOpenCountryInfo: (country) {
                    Navigator.of(sheetContext).pop();
                    unawaited(_navigateToCountryInfo(country.id));
                  },
                  onShowOnMap: (country) {
                    _showCountryOnGlobe(country);
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _dismissCountryCard() {
    if (_disposed || !mounted) return;
    _selectedCountryIso2.value = null;
    final ctrl = _webCtrl;
    if (ctrl != null) {
      unawaited(
        ctrl
            .evaluateJavascript(
              source:
                  'if(window.clearSelection) window.clearSelection(); '
                  'else if(window.MM && window.MM.clearSelection) window.MM.clearSelection();'
                  'if(window.MM && window.MM.hideCountryCard) window.MM.hideCountryCard();',
            )
            .catchError((error) {
              if (_isDisposedControllerError(error)) {
                _recoverDisposedWebController(
                  ctrl,
                  operation: 'country card dismissal',
                );
              }
            }),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);

    final colors = AppColorTokens.of(context);
    final brightness = Theme.of(context).brightness;
    final isTickerActive = TickerMode.valuesOf(context).enabled;
    final isGlobeTabActive = ref.watch(currentTabProvider) == 'globe';

    return ListenableBuilder(
      listenable: routerProvider.routerDelegate,
      builder: (context, _) {
        final shouldBeActive =
            isGlobeTabActive && isTickerActive && _isAppVisible;
        _scheduleWebViewActivityFromBuild(shouldBeActive);

        final retainWebView = retainGlobeWebViewAfterFirstMount(
          hasMounted: _hasMountedWebView,
          shouldBeActive: shouldBeActive,
        );
        final shouldRetainWebView =
            retainWebView ||
            _atlasLifecycle.value.phase != AtlasLifecyclePhase.dormant;
        if (!shouldRetainWebView) {
          _logPausedBecauseInactive();
          return const SizedBox.shrink();
        }

        if (_ready && _webCtrl != null) {
          unawaited(_applyGlobeTheme(brightness));
          _pushLegendToJS(l10n, colors);
        }

        return Scaffold(
          backgroundColor: colors.appBackground,
          // Atlas has no editable control. Android WebView can nevertheless
          // request focus while it is being attached, which briefly opens the
          // IME. On Samsung hybrid composition that temporary resize can leave
          // the native WebView permanently stuck at the smaller height. Keep
          // the renderer's viewport independent from that unrelated inset.
          resizeToAvoidBottomInset: false,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final viewportSize = Size(
                constraints.maxWidth,
                constraints.maxHeight,
              );
              final media = MediaQuery.of(context);
              final webViewMountGeneration = _webViewMountGeneration;
              return Stack(
                children: [
                  Positioned.fill(
                    child: _GlobeEngine(
                      key: ValueKey<int>(webViewMountGeneration),
                      viewportSize: viewportSize,
                      onViewportReported: _reportViewport,
                      onWebViewReady: (ctrl) {
                        if (_disposed ||
                            !mounted ||
                            webViewMountGeneration != _webViewMountGeneration) {
                          return;
                        }
                        _logGlobeDiag('webview created');
                        _hasMountedWebView = true;
                        _webCtrl = ctrl;
                        // Delivery caches belong to one JavaScript runtime.
                        // A remounted WebView starts with an empty status map
                        // even when the Dart payload itself has not changed.
                        _beginCountryDataDeliveryGeneration();
                        _lastAppliedGlobeTheme = null;
                        _lastStatsPayload = null;
                        _lastLegendPayload = null;
                        late final GlobeBridgeSession bridgeSession;
                        bridgeSession = GlobeBridgeSession.create(
                          isCurrent: () =>
                              !_disposed &&
                              mounted &&
                              webViewMountGeneration ==
                                  _webViewMountGeneration &&
                              identical(ctrl, _webCtrl) &&
                              identical(bridgeSession, _bridgeSession),
                        );
                        _bridgeSession = bridgeSession;
                        _lastAppliedWebActive = null;
                        _lastAppliedWebSuspended = null;
                        // Country select: show card via JS
                        ctrl.addJavaScriptHandler(
                          handlerName: 'onCountrySelect',
                          callback: (args) {
                            final message = bridgeSession.validate(
                              args,
                              expectedType:
                                  GlobeBridgeMessageType.countrySelect,
                            );
                            if (message == null || _disposed || !mounted) {
                              return;
                            }
                            final iso2 = message.iso2!;
                            _selectedCountryIso2.value = iso2;
                            _showCountryCardViaJS(
                              iso2,
                              context.l10n,
                              Localizations.localeOf(context),
                            );
                            _prepareCountryEntry(iso2);
                          },
                        );
                        // Card open button
                        ctrl.addJavaScriptHandler(
                          handlerName: 'onCountryCardOpen',
                          callback: (args) {
                            final message = bridgeSession.validate(
                              args,
                              expectedType:
                                  GlobeBridgeMessageType.countryCardOpen,
                            );
                            if (message == null || _disposed || !mounted) {
                              return;
                            }
                            unawaited(_navigateToCountry(message.iso2!));
                          },
                        );
                        ctrl.addJavaScriptHandler(
                          handlerName: 'onCountryCardInfo',
                          callback: (args) {
                            final message = bridgeSession.validate(
                              args,
                              expectedType:
                                  GlobeBridgeMessageType.countryCardInfo,
                            );
                            if (message == null || _disposed || !mounted) {
                              return;
                            }
                            unawaited(_navigateToCountryInfo(message.iso2!));
                          },
                        );
                        // Card close button
                        ctrl.addJavaScriptHandler(
                          handlerName: 'onCountryCardClose',
                          callback: (args) {
                            if (bridgeSession.validate(
                                  args,
                                  expectedType:
                                      GlobeBridgeMessageType.countryCardClose,
                                ) ==
                                null) {
                              return;
                            }
                            _dismissCountryCard();
                          },
                        );
                        ctrl.addJavaScriptHandler(
                          handlerName: 'onGlobeFirstFrame',
                          callback: (args) {
                            final message = bridgeSession.validate(
                              args,
                              expectedType:
                                  GlobeBridgeMessageType.globeFirstFrame,
                            );
                            if (message == null) {
                              return;
                            }
                            if (_disposed ||
                                !mounted ||
                                webViewMountGeneration !=
                                    _webViewMountGeneration) {
                              return;
                            }
                            final revision = message.viewportRevision;
                            if (revision == null) return;
                            _atlasLifecycle.markFirstStableFrame(
                              mountGeneration: webViewMountGeneration,
                              viewportRevision: revision,
                            );
                            _scheduleDeferredAtlasDetail(
                              ctrl: _webCtrl,
                              mountGeneration: webViewMountGeneration,
                            );
                          },
                        );
                        ctrl.addJavaScriptHandler(
                          handlerName: 'onAtlasFrameRateMode',
                          callback: (args) {
                            final message = bridgeSession.validate(
                              args,
                              expectedType:
                                  GlobeBridgeMessageType.atlasFrameRateMode,
                            );
                            if (message == null || _disposed || !mounted) {
                              return;
                            }
                            unawaited(
                              _setAndroidAtlasFrameRateMode(message.mode!),
                            );
                          },
                        );
                      },
                      onDisposed: () {
                        if (_disposed ||
                            webViewMountGeneration != _webViewMountGeneration) {
                          return;
                        }
                        _webActivityRequestGeneration++;
                        _webCtrl = null;
                        _lastMotionPreferencesPayload = null;
                        _lastAppliedWebActive = null;
                        _lastAppliedWebSuspended = null;
                        _lastAppliedGlobeTheme = null;
                        _lastStatsPayload = null;
                        _lastLegendPayload = null;
                        _hasMountedWebView = false;
                        unawaited(_setAndroidAtlasFrameRateMode('idle'));
                      },
                      onRenderProcessGone: _recoverGoneWebRenderer,
                      onLoadFailed: _markLoadFailed,
                      onLoaded: () async {
                        if (_disposed ||
                            !mounted ||
                            webViewMountGeneration != _webViewMountGeneration) {
                          return;
                        }
                        _logGlobeDiag('onLoaded start');
                        final loadedController = _webCtrl;
                        _atlasLifecycle.markRendererReady(
                          mountGeneration: webViewMountGeneration,
                        );
                        try {
                          await _pushBridgeSessionToJS();
                          await _applyGlobeTheme(brightness);
                          await _pushBootstrapRenderQuality();
                          await _injectCountryGeoJson();
                          _logGlobeDiag('atlas country geometry injected');
                          await _pushMotionPreferences(force: true);
                          if (_hasEstablishedCanonicalInitialView) {
                            // Renderer reconstruction within this screen may
                            // restore its last camera. A cold Atlas entry must
                            // retain the explicit JS default POV instead of
                            // being overwritten by a previous app session.
                            await _restoreGlobeViewState();
                          } else {
                            _hasEstablishedCanonicalInitialView = true;
                          }
                          // HTML chrome initially has no access to Flutter's
                          // system insets. Apply them before the lifecycle can
                          // expose the first stable frame; otherwise the stats
                          // dock visibly jumps upward after Atlas appears.
                          await _pushSafeAreaToJS(media);

                          final countries =
                              _latestCountries ??
                              await ref.read(atlasCountriesProvider.future) ??
                              const <Country>[];
                          if (webViewMountGeneration !=
                              _webViewMountGeneration) {
                            return;
                          }
                          _logGlobeDiag(
                            'pushing statuses/names count=${countries.length} locale=${locale.languageCode}',
                          );
                          _latestCountries = countries;
                          await _pushCountryDataIfReady(
                            countries,
                            propagateFailure: true,
                          );
                          if (webViewMountGeneration !=
                              _webViewMountGeneration) {
                            return;
                          }

                          _atlasLifecycle.markInitialSyncComplete(
                            mountGeneration: webViewMountGeneration,
                          );
                          _tryRevealGlobe();
                          _logGlobeDiag(
                            'theme, motion preferences, and view state applied',
                          );
                          // Push stats & legend to JS
                          final currentStats = ref.read(travelStatsProvider);
                          currentStats.whenData((stats) {
                            _pushStatsToJS(stats, l10n);
                          });
                          _pushLegendToJS(l10n, colors);
                          final selectedCountry = _selectedCountryIso2.value;
                          if (selectedCountry != null &&
                              webViewMountGeneration ==
                                  _webViewMountGeneration) {
                            _showCountryCardViaJS(
                              selectedCountry,
                              l10n,
                              locale,
                            );
                          }
                          await _syncWebViewActivity();
                          _logGlobeDiag('onLoaded complete');
                          unawaited(
                            Future<void>.delayed(
                              const Duration(milliseconds: 350),
                              () {
                                if (mounted && _ready && !_firstFrameReady) {
                                  unawaited(
                                    _confirmFirstFrameFallback(
                                      loadedController,
                                      webViewMountGeneration,
                                    ),
                                  );
                                }
                                _logRuntimeProbe();
                              },
                            ),
                          );
                        } catch (error, stackTrace) {
                          if (loadedController != null &&
                              _isDisposedControllerError(error)) {
                            _recoverDisposedWebController(
                              loadedController,
                              operation: 'initial content load',
                            );
                            return;
                          }
                          _logGlobeDiag('onLoaded failed: $error');
                          _markLoadFailed();
                          if (kDebugMode) {
                            debugPrintStack(stackTrace: stackTrace);
                          }
                        }
                      },
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: _firstFrameReady && !_loadFailed,
                      child: AnimatedOpacity(
                        opacity: _firstFrameReady && !_loadFailed ? 0 : 1,
                        duration: AppMotion.durationOf(
                          context,
                          AppMotion.fast,
                          reducedDuration: Duration.zero,
                        ),
                        curve: AppMotion.opacityCurve,
                        child: _loadFailed
                            ? ColoredBox(
                                color: colors.appBackground,
                                child: AppStateView(
                                  kind: AppStateKind.error,
                                  title: l10n.commonSomethingWentWrong,
                                  message: l10n.commonTryAgainLater,
                                  primaryActionLabel: l10n.commonRetry,
                                  onPrimaryAction: _retryGlobe,
                                ),
                              )
                            : Center(
                                child: Semantics(
                                  liveRegion: true,
                                  label:
                                      '${l10n.atlasTopTitle}: ${l10n.commonLoading}',
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: colors.surface.withValues(
                                        alpha: 0.94,
                                      ),
                                      borderRadius: AppRadius.borderMd,
                                      border: Border.all(
                                        color: colors.outlineSoft,
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.lg,
                                        vertical: AppSpacing.md,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox.square(
                                            dimension: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.4,
                                              color: colors.accentWarm,
                                            ),
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          Text(
                                            l10n.atlasTopTitle,
                                            style: AppTypography.buttonLabel(
                                              colors.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: AppSpacing.xxs,
                    end: AppSpacing.sm,
                    child: SafeArea(
                      bottom: false,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _atlasCornerAction(
                            icon: Icons.format_list_bulleted_rounded,
                            tooltip: l10n.a11yBrowseCountries,
                            onTap: _openAccessibleCountryBrowser,
                          ),
                          const SizedBox(width: 10),
                          _atlasCornerAction(
                            icon: Icons.search_rounded,
                            tooltip: l10n.atlasSearchTooltip,
                            onTap: () => context.push('/search'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _atlasCornerAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    final colors = AppColorTokens.of(context);
    return PressableScale(
      pressedScale: 0.94,
      pressedOpacity: 0.76,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: Tooltip(
          message: tooltip,
          child: Material(
            color: colors.surfaceGlassLike,
            shape: CircleBorder(side: BorderSide(color: colors.outlineSoft)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox.square(
                dimension: 42,
                child: Icon(icon, color: colors.textPrimary, size: 21),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── JS-driven UI methods ──

  void _pushStatsToJS(StatsDashboardData stats, AppLocalizations l10n) {
    final ctrl = _webCtrl;
    if (ctrl == null || _disposed || !mounted || !_ready) return;
    final statsJson = jsonEncode([
      {
        'icon': 'public',
        'value': '${stats.visitedCountries}',
        'label': l10n.atlasCountCountries(stats.visitedCountries),
        'color': '#3f8f6b',
      },
      {
        'icon': 'destination',
        'value': '${stats.totalDestinations}',
        'label': l10n.atlasCountDestinations(stats.totalDestinations),
        'color': '#4d83a4',
      },
      {
        'icon': 'place',
        'value': '${stats.totalPlaces}',
        'label': l10n.atlasCountPlaces(stats.totalPlaces),
        'color': '#b8792f',
      },
      {
        'icon': 'explore',
        'value': LocaleFormatters.percentage(context, stats.worldCoverage),
        'label': l10n.homeAtlasMetricExplored,
        'color': '#3f8f6b',
      },
    ]);
    if (_lastStatsPayload == statsJson) return;
    unawaited(
      ctrl
          .evaluateJavascript(
            source:
                'if(window.MM && window.MM.setStats) window.MM.setStats($statsJson);',
          )
          .then((_) {
            if (_isCurrentWebController(ctrl)) {
              _lastStatsPayload = statsJson;
            }
          })
          .catchError((error) {
            if (_lastStatsPayload == statsJson) {
              _lastStatsPayload = null;
            }
            _recoverIfDisposed(ctrl, error, 'stats update');
          }),
    );
  }

  void _pushLegendToJS(AppLocalizations l10n, AppColorTokens colors) {
    final ctrl = _webCtrl;
    if (ctrl == null || _disposed || !mounted || !_ready) return;
    final legendJson = jsonEncode([
      {'label': l10n.statsVisited, 'color': '#3f8f6b'},
      {'label': l10n.statsPlanned, 'color': '#4d83a4'},
      {'label': l10n.statsWishlist, 'color': '#d49a42'},
    ]);
    if (_lastLegendPayload == legendJson) return;
    unawaited(
      ctrl
          .evaluateJavascript(
            source:
                'if(window.MM && window.MM.setLegend) window.MM.setLegend($legendJson);',
          )
          .then((_) {
            if (_isCurrentWebController(ctrl)) {
              _lastLegendPayload = legendJson;
            }
          })
          .catchError((error) {
            if (_lastLegendPayload == legendJson) {
              _lastLegendPayload = null;
            }
            _recoverIfDisposed(ctrl, error, 'legend update');
          }),
    );
  }

  Future<void> _pushSafeAreaToJS(MediaQueryData media) async {
    final ctrl = _webCtrl;
    if (ctrl == null || _disposed || !mounted || !_ready) return;
    final topPad = media.padding.top.round();
    final bottomPad = (media.padding.bottom + 16).round();
    try {
      await ctrl.evaluateJavascript(
        source:
            'if(window.MM) { window.MM.setTopPadding($topPad); window.MM.setBottomPadding($bottomPad); }',
      );
    } catch (error) {
      _recoverIfDisposed(ctrl, error, 'safe area update');
    }
  }

  void _showCountryCardViaJS(
    String iso2,
    AppLocalizations l10n,
    Locale locale,
  ) {
    final ctrl = _webCtrl;
    if (ctrl == null || _disposed || !mounted || !_ready) return;
    final localizedContent = ref.read(localizedContentServiceProvider);
    final countries = _latestCountries;
    Country? selectedCountry;
    if (countries != null) {
      selectedCountry = countries.cast<Country?>().firstWhere(
        (c) => c?.id == iso2,
        orElse: () => null,
      );
    }
    final displayName = selectedCountry == null
        ? localizedContent.countryDisplayNameByCode(
            iso2,
            locale,
            fallbackName: iso2,
          )
        : localizedContent.countryDisplayName(selectedCountry, locale);
    final status = selectedCountry?.status ?? 'default';
    final statusLabel = _statusLabel(l10n, status);
    final flag = _countryFlagEmoji(iso2);

    _pushCountryCardToJS({
      'name': displayName,
      'iso2': iso2,
      'flag': flag,
      'status': status,
      'statusLabel': statusLabel,
      'openLabel': l10n.atlasCountryCta,
      'infoLabel': l10n.geographicInfoCta,
      'loading': true,
      'memoryCount': null,
      'memoryCountLabel': l10n.atlasCountryMetricMemories,
      'locationCount': null,
      'locationCountLabel': l10n.homeAtlasMetricDestinations,
      'imageDataUrl': null,
    });

    unawaited(
      _loadSelectedCountrySummary(
        iso2: iso2,
        fallbackName: displayName,
        fallbackStatus: status,
        fallbackStatusLabel: statusLabel,
        flag: flag,
        l10n: l10n,
      ),
    );
  }

  Future<void> _refreshSelectedCountrySummary(String iso2) async {
    if (_disposed || !mounted || _selectedCountryIso2.value != iso2) return;
    final locale = _currentLocale ?? Localizations.localeOf(context);
    final l10n = context.l10n;
    final localizedContent = ref.read(localizedContentServiceProvider);
    Country? selectedCountry;
    final countries = _latestCountries;
    if (countries != null) {
      selectedCountry = countries.cast<Country?>().firstWhere(
        (country) => country?.id == iso2,
        orElse: () => null,
      );
    }
    final displayName = selectedCountry == null
        ? localizedContent.countryDisplayNameByCode(
            iso2,
            locale,
            fallbackName: iso2,
          )
        : localizedContent.countryDisplayName(selectedCountry, locale);
    final status = selectedCountry?.status ?? 'default';
    await _loadSelectedCountrySummary(
      iso2: iso2,
      fallbackName: displayName,
      fallbackStatus: status,
      fallbackStatusLabel: _statusLabel(l10n, status),
      flag: _countryFlagEmoji(iso2),
      l10n: l10n,
    );
  }

  Future<void> _loadSelectedCountrySummary({
    required String iso2,
    required String fallbackName,
    required String fallbackStatus,
    required String fallbackStatusLabel,
    required String flag,
    required AppLocalizations l10n,
  }) async {
    final summary = await ref
        .read(atlasCountrySummaryServiceProvider)
        .fetchCountrySummary(iso2);
    if (_disposed || !mounted || _selectedCountryIso2.value != iso2) return;

    final status = summary?.status ?? fallbackStatus;
    final statusLabel = _statusLabel(l10n, status);
    _pushCountryCardToJS({
      'name': fallbackName,
      'iso2': iso2,
      'flag': flag,
      'status': status,
      'statusLabel': summary == null ? fallbackStatusLabel : statusLabel,
      'openLabel': l10n.atlasCountryCta,
      'infoLabel': l10n.geographicInfoCta,
      'loading': false,
      'memoryCount': summary?.memoryCount,
      'memoryCountLabel': l10n.atlasCountryMetricMemories,
      'locationCount': summary?.locationCount,
      'locationCountLabel': l10n.homeAtlasMetricDestinations,
      'imageDataUrl': summary?.imageDataUrl,
    });
  }

  void _pushCountryCardToJS(Map<String, Object?> data) {
    final ctrl = _webCtrl;
    if (ctrl == null || _disposed || !mounted || !_ready) return;
    final cardData = jsonEncode(data);
    unawaited(
      ctrl
          .evaluateJavascript(
            source:
                'if(window.MM && window.MM.showCountryCard) window.MM.showCountryCard($cardData);',
          )
          .catchError(
            (error) => _recoverIfDisposed(ctrl, error, 'country card update'),
          ),
    );
  }

  String _countryFlagEmoji(String iso2) {
    if (iso2.length != 2) return '';
    final upper = iso2.toUpperCase();
    final flag =
        String.fromCharCode(upper.codeUnitAt(0) + 0x1F1A5) +
        String.fromCharCode(upper.codeUnitAt(1) + 0x1F1A5);
    return flag;
  }

  String _statusLabel(AppLocalizations l10n, String status) {
    switch (status.toLowerCase()) {
      case 'visited':
        return l10n.statsVisited;
      case 'planned':
        return l10n.statsPlanned;
      case 'wishlist':
        return l10n.statsWishlist;
      default:
        return l10n.countryNotVisitedState;
    }
  }
}

class _GlobeEngine extends StatefulWidget {
  final Size viewportSize;
  final int Function(Size viewportSize) onViewportReported;
  final void Function(InAppWebViewController ctrl) onWebViewReady;
  final Future<void> Function() onLoaded;
  final VoidCallback onLoadFailed;
  final VoidCallback onDisposed;
  final ValueChanged<InAppWebViewController> onRenderProcessGone;

  const _GlobeEngine({
    super.key,
    required this.viewportSize,
    required this.onViewportReported,
    required this.onWebViewReady,
    required this.onLoaded,
    required this.onLoadFailed,
    required this.onDisposed,
    required this.onRenderProcessGone,
  });

  @override
  State<_GlobeEngine> createState() => _GlobeEngineState();
}

class _GlobeEngineState extends State<_GlobeEngine> {
  InAppWebViewController? _ctrl;
  Size? _lastPushedSize;
  bool _loaded = false;
  bool _disposed = false;
  int _viewportRequestGeneration = 0;
  Future<void> _viewportPushQueue = Future<void>.value();

  Future<void> _clearInitialPlatformFocus(
    InAppWebViewController controller,
  ) async {
    try {
      await controller.clearFocus();
    } catch (_) {
      // The platform view can be disposed between the creation callback and
      // this best-effort focus cleanup. Lifecycle recovery owns that case.
    }
  }

  Future<void> _loadIosAssets(InAppWebViewController controller) async {
    try {
      final location = await const MethodChannel(
        'com.travelarchive.app/atlas_assets',
      ).invokeMapMethod<String, String>('getAtlasAssetLocation');
      if (_disposed || !mounted || !identical(controller, _ctrl)) return;
      final document = location?['documentUrl'];
      final readAccess = location?['readAccessUrl'];
      if (document == null || readAccess == null) {
        throw StateError('atlas_asset_location_missing');
      }
      await controller.loadUrl(
        urlRequest: URLRequest(url: WebUri(document)),
        allowingReadAccessTo: WebUri(readAccess),
      );
    } catch (_) {
      if (_disposed || !mounted) return;
      _logGlobeDiag('iOS bundled asset load failed');
      widget.onLoadFailed();
    }
  }

  @override
  void didUpdateWidget(covariant _GlobeEngine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewportSize != widget.viewportSize) {
      unawaited(_scheduleViewportPush());
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _viewportRequestGeneration++;
    _ctrl = null;
    _logGlobeDiag('unmounted');
    widget.onDisposed();
    super.dispose();
  }

  Future<void> _scheduleViewportPush({bool force = false}) {
    final requestGeneration = ++_viewportRequestGeneration;
    final operation = _viewportPushQueue
        .catchError((Object _, StackTrace _) {})
        .then((_) async {
          if (_disposed ||
              !mounted ||
              requestGeneration != _viewportRequestGeneration) {
            return;
          }
          try {
            await _pushViewportSize(force: force);
          } catch (error, stackTrace) {
            if (_disposed || !mounted) return;
            FlutterError.reportError(
              FlutterErrorDetails(
                exception: error,
                stack: stackTrace,
                library: 'Travel Archive Atlas',
                context: ErrorDescription('while synchronizing viewport size'),
              ),
            );
          }
        });
    _viewportPushQueue = operation;
    return operation;
  }

  Future<void> _pushViewportSize({bool force = false}) async {
    final ctrl = _ctrl;
    final size = widget.viewportSize;
    if (ctrl == null || size.width <= 16 || size.height <= 16) return;
    final rounded = Size(
      size.width.roundToDouble(),
      size.height.roundToDouble(),
    );
    if (!force && _lastPushedSize == rounded) return;
    final revision = widget.onViewportReported(rounded);
    await ctrl.evaluateJavascript(
      source:
          'if(window.MM && window.MM.setViewportSize) '
          'window.MM.setViewportSize(${rounded.width.round()},${rounded.height.round()},$revision);',
    );
    if (!_disposed && mounted && identical(ctrl, _ctrl)) {
      _lastPushedSize = rounded;
    }
  }

  Future<void> _completeLoadOnce() async {
    if (_loaded) return;
    _loaded = true;
    await _scheduleViewportPush(force: true);
    if (_disposed || !mounted) return;
    await widget.onLoaded();
  }

  @override
  Widget build(BuildContext context) {
    final useAndroidAssetLoader = _usesAndroidGlobeAssetLoader;
    final useIosAssetLoader =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    return InAppWebView(
      initialUrlRequest: useAndroidAssetLoader
          ? URLRequest(url: _androidGlobeAssetDocumentUri)
          : null,
      // iOS loads with explicit WKWebView read access in onWebViewCreated. Android
      // uses WebViewAssetLoader so all relative JS, texture, and vendor asset
      // requests have one APK-local HTTPS origin instead of a `file:` origin.
      initialFile: useAndroidAssetLoader || useIosAssetLoader
          ? null
          : 'assets/globe/index.html',
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        // The Globe is a gesture surface, not a text editor. Avoid WebView's
        // automatic initial focus, which otherwise starts an IME resize cycle
        // before the first stable frame on some Android devices.
        needInitialFocus: false,
        supportZoom: false,
        transparentBackground: false,
        useHybridComposition: true,
        useOnRenderProcessGone: true,
        cacheEnabled: false,
        incognito: true,
        // Non-Android package assets load from a local file origin. Permit
        // only same-file-origin asset reads so the WebView can fetch the large
        // GeoJSON without transferring it through the Dart/JS bridge.
        allowFileAccessFromFileURLs: !useAndroidAssetLoader,
        allowUniversalAccessFromFileURLs: false,
        allowFileAccess: !useAndroidAssetLoader,
        allowContentAccess: false,
        mixedContentMode: MixedContentMode.MIXED_CONTENT_NEVER_ALLOW,
        safeBrowsingEnabled: true,
        geolocationEnabled: false,
        domStorageEnabled: false,
        javaScriptCanOpenWindowsAutomatically: false,
        supportMultipleWindows: false,
        useShouldOverrideUrlLoading: true,
        webViewAssetLoader: useAndroidAssetLoader
            ? WebViewAssetLoader(
                domain: _globeAssetLoaderDomain,
                httpAllowed: false,
                pathHandlers: [
                  AssetsPathHandler(path: _globeAssetLoaderAssetPath),
                ],
              )
            : null,
      ),
      onWebViewCreated: (ctrl) {
        _ctrl = ctrl;
        widget.onWebViewReady(ctrl);
        if (useIosAssetLoader) unawaited(_loadIosAssets(ctrl));
        unawaited(_clearInitialPlatformFocus(ctrl));
        unawaited(_scheduleViewportPush());
      },
      onLoadStart: (ctrl, url) {
        _logGlobeDiag('loadStart endpoint=${_globeRequestCategory(url)}');
      },
      onLoadStop: (ctrl, url) {
        _logGlobeDiag('loadStop endpoint=${_globeRequestCategory(url)}');
        if (isTrustedGlobeAssetUri(url)) unawaited(_completeLoadOnce());
      },
      shouldOverrideUrlLoading: (ctrl, navigationAction) async {
        return isTrustedGlobeAssetUri(navigationAction.request.url)
            ? NavigationActionPolicy.ALLOW
            : NavigationActionPolicy.CANCEL;
      },
      onCreateWindow: (ctrl, action) async => false,
      onPermissionRequest: (ctrl, request) async {
        return PermissionResponse(
          resources: request.resources,
          action: PermissionResponseAction.DENY,
        );
      },
      onDownloadStartRequest: (ctrl, request) {
        _logGlobeDiag(
          'downloadBlocked endpoint=${_globeRequestCategory(request.url)}',
        );
      },
      onReceivedError: (ctrl, request, error) {
        _logGlobeDiag(
          'receivedError mainFrame=${request.isForMainFrame} '
          'endpoint=${_globeRequestCategory(request.url)} type=${error.type}',
        );
      },
      onReceivedHttpError: (ctrl, request, errorResponse) {
        _logGlobeDiag(
          'receivedHttpError mainFrame=${request.isForMainFrame} '
          'endpoint=${_globeRequestCategory(request.url)} '
          'status=${errorResponse.statusCode}',
        );
        if (shouldFailGlobeAssetLoad(
          uri: request.url,
          isMainFrame: request.isForMainFrame == true,
          statusCode: errorResponse.statusCode,
        )) {
          widget.onLoadFailed();
        }
      },
      onRenderProcessGone: (ctrl, detail) {
        _logGlobeDiag('renderer process gone didCrash=${detail.didCrash}');
        widget.onRenderProcessGone(ctrl);
      },
      onWebContentProcessDidTerminate: (ctrl) {
        _logGlobeDiag('iOS WebKit content process terminated');
        widget.onRenderProcessGone(ctrl);
      },
      onConsoleMessage: (ctrl, consoleMessage) {
        if (!kDebugMode && !kProfileMode) return;
        final message = consoleMessage.message;
        final level = consoleMessage.messageLevel.toString();
        if (message.contains('[MM]') ||
            level.contains('ERROR') ||
            level.contains('WARNING')) {
          _logGlobeDiag('console level=$level message=$message');
        }
        if (message.contains('[MM] runtime ready')) {
          unawaited(_completeLoadOnce());
        }
      },
    );
  }
}
