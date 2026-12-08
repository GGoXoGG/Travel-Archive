import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/atlas_quality_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const classifier = AtlasQualityClassifier();

  AtlasNativeCapabilities capabilities({
    bool lowRam = false,
    int ramMb = 8192,
    int memoryClassMb = 256,
    int api = 34,
    int mediaPerformanceClass = 0,
    int width = 1080,
    int height = 2400,
    double refresh = 120,
    int cores = 8,
    int webViewMajor = 140,
  }) => AtlasNativeCapabilities(
    isLowRamDevice: lowRam,
    totalMemoryMb: ramMb,
    memoryClassMb: memoryClassMb,
    apiLevel: api,
    mediaPerformanceClass: mediaPerformanceClass,
    screenWidthPx: width,
    screenHeightPx: height,
    maxRefreshRate: refresh,
    cpuCores: cores,
    webViewMajorVersion: webViewMajor,
  );

  test('low-RAM is an unconditional performance red flag', () {
    final decision = classifier.classify(
      capabilities(lowRam: true, ramMb: 12288, memoryClassMb: 512),
    );

    expect(decision.tier, AtlasQualityTier.performance);
    expect(decision.renderPixelRatio, 1.35);
  });

  test('QHD 120 Hz cost keeps a flagship in HIGH', () {
    final decision = classifier.classify(
      capabilities(
        ramMb: 12288,
        memoryClassMb: 512,
        api: 35,
        mediaPerformanceClass: 34,
        width: 1440,
        height: 3120,
        refresh: 120,
      ),
    );

    expect(decision.tier, AtlasQualityTier.high);
    expect(decision.renderPixelRatio, 1.75);
    expect(decision.reason, contains('display_xheavy'));
  });

  test('the same flagship can use ULTRA on a light display workload', () {
    final decision = classifier.classify(
      capabilities(
        ramMb: 12288,
        memoryClassMb: 512,
        api: 35,
        mediaPerformanceClass: 34,
        width: 1080,
        height: 2340,
        refresh: 60,
      ),
    );

    expect(decision.tier, AtlasQualityTier.ultra);
    expect(decision.renderPixelRatio, 2.0);
  });

  test('invalid native payload cannot escape the BALANCED fallback', () {
    expect(AtlasNativeCapabilities.fromMap(<String, Object?>{}), isNull);
    expect(const AtlasQualityDecision.balancedFallback().renderPixelRatio, 1.5);
  });

  test(
    'native decision is persisted once and reused deterministically',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final preferences = await SharedPreferences.getInstance();
      const channel = MethodChannel('test/atlas-quality');
      var probeCalls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            probeCalls++;
            expect(call.method, 'getAtlasCapabilities');
            return <String, Object>{
              'isLowRamDevice': false,
              'totalMemoryMb': 12288,
              'memoryClassMb': 512,
              'apiLevel': 35,
              'mediaPerformanceClass': 34,
              'screenWidthPx': 1440,
              'screenHeightPx': 3120,
              'maxRefreshRate': 120.0,
              'cpuCores': 8,
              'webViewMajorVersion': 140,
            };
          });

      final first = await AtlasQualityService(
        preferences,
        channel: channel,
      ).ensureConfigured();
      final second = await AtlasQualityService(
        preferences,
        channel: channel,
      ).ensureConfigured();

      expect(first.tier, AtlasQualityTier.high);
      expect(second.tier, AtlasQualityTier.high);
      expect(second.renderPixelRatio, 1.75);
      expect(probeCalls, 1);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    },
  );
}
