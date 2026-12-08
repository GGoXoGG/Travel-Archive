import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AtlasQualityTier {
  performance(1.35),
  balanced(1.50),
  high(1.75),
  ultra(2.00);

  const AtlasQualityTier(this.renderPixelRatio);

  final double renderPixelRatio;
}

@immutable
class AtlasNativeCapabilities {
  const AtlasNativeCapabilities({
    required this.isLowRamDevice,
    required this.totalMemoryMb,
    required this.memoryClassMb,
    required this.apiLevel,
    required this.mediaPerformanceClass,
    required this.screenWidthPx,
    required this.screenHeightPx,
    required this.maxRefreshRate,
    required this.cpuCores,
    required this.webViewMajorVersion,
  });

  final bool isLowRamDevice;
  final int totalMemoryMb;
  final int memoryClassMb;
  final int apiLevel;
  final int mediaPerformanceClass;
  final int screenWidthPx;
  final int screenHeightPx;
  final double maxRefreshRate;
  final int cpuCores;
  final int webViewMajorVersion;

  double get displayWorkloadMillions =>
      screenWidthPx * screenHeightPx * maxRefreshRate / 1000000;

  static AtlasNativeCapabilities? fromMap(Object? raw) {
    if (raw is! Map) return null;
    int readInt(String key) => (raw[key] as num?)?.round() ?? 0;
    final refresh = (raw['maxRefreshRate'] as num?)?.toDouble() ?? 0;
    final value = AtlasNativeCapabilities(
      isLowRamDevice: raw['isLowRamDevice'] == true,
      totalMemoryMb: readInt('totalMemoryMb'),
      memoryClassMb: readInt('memoryClassMb'),
      apiLevel: readInt('apiLevel'),
      mediaPerformanceClass: readInt('mediaPerformanceClass'),
      screenWidthPx: readInt('screenWidthPx'),
      screenHeightPx: readInt('screenHeightPx'),
      maxRefreshRate: refresh,
      cpuCores: readInt('cpuCores'),
      webViewMajorVersion: readInt('webViewMajorVersion'),
    );
    if (value.totalMemoryMb <= 0 ||
        value.memoryClassMb <= 0 ||
        value.apiLevel <= 0 ||
        value.screenWidthPx <= 0 ||
        value.screenHeightPx <= 0 ||
        value.maxRefreshRate <= 0) {
      return null;
    }
    return value;
  }
}

@immutable
class AtlasQualityDecision {
  const AtlasQualityDecision({
    required this.tier,
    required this.score,
    required this.reason,
  });

  const AtlasQualityDecision.balancedFallback()
    : tier = AtlasQualityTier.balanced,
      score = 50,
      reason = 'fallback';

  final AtlasQualityTier tier;
  final int score;
  final String reason;

  double get renderPixelRatio => tier.renderPixelRatio;
}

class AtlasQualityClassifier {
  const AtlasQualityClassifier();

  AtlasQualityDecision classify(AtlasNativeCapabilities capabilities) {
    if (capabilities.isLowRamDevice ||
        capabilities.totalMemoryMb < 3500 ||
        capabilities.memoryClassMb < 192) {
      return const AtlasQualityDecision(
        tier: AtlasQualityTier.performance,
        score: 20,
        reason: 'low_memory_budget',
      );
    }

    var score = 50;
    final reasons = <String>[];

    if (capabilities.totalMemoryMb >= 11500) {
      score += 18;
      reasons.add('ram_xhigh');
    } else if (capabilities.totalMemoryMb >= 7500) {
      score += 14;
      reasons.add('ram_high');
    } else if (capabilities.totalMemoryMb >= 5500) {
      score += 8;
      reasons.add('ram_mid');
    }

    if (capabilities.memoryClassMb >= 512) {
      score += 15;
      reasons.add('heap_xhigh');
    } else if (capabilities.memoryClassMb >= 384) {
      score += 10;
      reasons.add('heap_high');
    } else if (capabilities.memoryClassMb >= 256) {
      score += 4;
      reasons.add('heap_mid');
    }

    if (capabilities.apiLevel >= 34) {
      score += 8;
      reasons.add('api_modern');
    } else if (capabilities.apiLevel >= 31) {
      score += 5;
    } else if (capabilities.apiLevel < 26) {
      score -= 8;
      reasons.add('api_old');
    }

    // Media Performance Class is positive evidence, never a WebGL guarantee.
    if (capabilities.mediaPerformanceClass >= 34) {
      score += 12;
      reasons.add('mpc_high');
    } else if (capabilities.mediaPerformanceClass >= 31) {
      score += 8;
      reasons.add('mpc_present');
    }

    final workload = capabilities.displayWorkloadMillions;
    if (workload <= 180) {
      score += 8;
      reasons.add('display_light');
    } else if (workload <= 300) {
      score += 2;
    } else if (workload <= 450) {
      score -= 5;
      reasons.add('display_heavy');
    } else {
      score -= 10;
      reasons.add('display_xheavy');
    }

    // Core count and WebView age are deliberately weak tie-breakers.
    if (capabilities.cpuCores >= 8) score += 2;
    if (capabilities.cpuCores < 6) score -= 2;
    if (capabilities.webViewMajorVersion > 0 &&
        capabilities.webViewMajorVersion < 100) {
      score -= 4;
      reasons.add('webview_old');
    }

    final tier = switch (score) {
      < 31 => AtlasQualityTier.performance,
      < 65 => AtlasQualityTier.balanced,
      < 100 => AtlasQualityTier.high,
      _ => AtlasQualityTier.ultra,
    };
    return AtlasQualityDecision(
      tier: tier,
      score: score,
      reason: reasons.isEmpty ? 'balanced_capability' : reasons.join(';'),
    );
  }
}

class AtlasQualityService {
  AtlasQualityService(
    this._preferences, {
    MethodChannel channel = const MethodChannel('memory_map/performance'),
    AtlasQualityClassifier classifier = const AtlasQualityClassifier(),
  }) : _channel = channel,
       _classifier = classifier;

  static const schema = 1;
  static const _profileKey = 'atlas_quality_profile';
  static const _dprKey = 'atlas_dpr';
  static const _schemaKey = 'atlas_quality_schema';
  static const _reasonKey = 'atlas_quality_reason';
  static const _scoreKey = 'atlas_quality_score';

  final SharedPreferences _preferences;
  final MethodChannel _channel;
  final AtlasQualityClassifier _classifier;
  Future<AtlasQualityDecision>? _configuration;

  AtlasQualityDecision loadDecision() {
    if (_preferences.getInt(_schemaKey) != schema) {
      return const AtlasQualityDecision.balancedFallback();
    }
    final tierName = _preferences.getString(_profileKey);
    final tier = AtlasQualityTier.values
        .where((candidate) => candidate.name == tierName)
        .firstOrNull;
    final storedDpr = _preferences.getDouble(_dprKey);
    if (tier == null ||
        storedDpr == null ||
        (storedDpr - tier.renderPixelRatio).abs() > 0.001) {
      return const AtlasQualityDecision.balancedFallback();
    }
    return AtlasQualityDecision(
      tier: tier,
      score: _preferences.getInt(_scoreKey) ?? 50,
      reason: _preferences.getString(_reasonKey) ?? 'stored',
    );
  }

  Future<AtlasQualityDecision> ensureConfigured() =>
      _configuration ??= _ensureConfigured();

  Future<AtlasQualityDecision> _ensureConfigured() async {
    if (_preferences.getInt(_schemaKey) == schema) return loadDecision();
    AtlasQualityDecision decision;
    try {
      final raw = await _channel.invokeMethod<Object?>('getAtlasCapabilities');
      final capabilities = AtlasNativeCapabilities.fromMap(raw);
      decision = capabilities == null
          ? const AtlasQualityDecision.balancedFallback()
          : _classifier.classify(capabilities);
    } on MissingPluginException {
      decision = const AtlasQualityDecision.balancedFallback();
    } on PlatformException {
      decision = const AtlasQualityDecision.balancedFallback();
    } catch (_) {
      decision = const AtlasQualityDecision.balancedFallback();
    }

    // Schema is the commit marker. A partial write can never be mistaken for
    // a valid profile and always falls back to deterministic BALANCED.
    await _preferences.setString(_profileKey, decision.tier.name);
    await _preferences.setDouble(_dprKey, decision.renderPixelRatio);
    await _preferences.setString(_reasonKey, decision.reason);
    await _preferences.setInt(_scoreKey, decision.score);
    await _preferences.setInt(_schemaKey, schema);
    return decision;
  }
}
