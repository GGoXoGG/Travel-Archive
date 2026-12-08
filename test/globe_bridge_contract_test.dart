import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/globe/application/globe_bridge_contract.dart';
import 'package:travel_archive/features/globe/presentation/globe3d_screen.dart';

void main() {
  Map<String, Object?> command(
    GlobeBridgeSession session,
    String type,
    Map<String, Object?> payload,
  ) => <String, Object?>{
    'version': 1,
    'session': session.value,
    'type': type,
    'payload': payload,
  };

  test(
    'every command rejects its own old session after remount or disposal',
    () {
      var current = true;
      final session = GlobeBridgeSession.create(isCurrent: () => current);
      final payloads = <GlobeBridgeMessageType, Map<String, Object?>>{
        GlobeBridgeMessageType.countrySelect: {'iso2': 'TR'},
        GlobeBridgeMessageType.countryCardOpen: {'iso2': 'TR'},
        GlobeBridgeMessageType.countryCardInfo: {'iso2': 'TR'},
        GlobeBridgeMessageType.countryCardClose: {},
        GlobeBridgeMessageType.globeFirstFrame: {'viewportRevision': 1},
        GlobeBridgeMessageType.atlasFrameRateMode: {'mode': 'idle'},
      };
      for (final entry in payloads.entries) {
        expect(
          session.validate([
            command(session, entry.key.name, entry.value),
          ], expectedType: entry.key),
          isNotNull,
        );
      }
      current = false;
      for (var repeat = 0; repeat < 100; repeat++) {
        for (final entry in payloads.entries) {
          expect(
            session.validate([
              command(session, entry.key.name, entry.value),
            ], expectedType: entry.key),
            isNull,
          );
        }
      }
    },
  );

  test('accepts only a typed current-session country selection', () {
    final session = GlobeBridgeSession.create(random: Random(4));
    final accepted = session.validate([
      command(session, 'countrySelect', {'iso2': 'TR'}),
    ], expectedType: GlobeBridgeMessageType.countrySelect);
    expect(accepted?.iso2, 'TR');
  });

  test('accepts the independent country information command', () {
    final session = GlobeBridgeSession.create(random: Random(14));
    final accepted = session.validate([
      command(session, 'countryCardInfo', {'iso2': 'DE'}),
    ], expectedType: GlobeBridgeMessageType.countryCardInfo);
    expect(accepted?.iso2, 'DE');
  });

  test('accepts a first frame only with a positive viewport revision', () {
    final session = GlobeBridgeSession.create(random: Random(4));
    final accepted = session.validate([
      command(session, 'globeFirstFrame', {'viewportRevision': 3}),
    ], expectedType: GlobeBridgeMessageType.globeFirstFrame);
    expect(accepted?.viewportRevision, 3);
    expect(
      session.validate([
        command(session, 'globeFirstFrame', {'viewportRevision': 0}),
      ], expectedType: GlobeBridgeMessageType.globeFirstFrame),
      isNull,
    );
  });

  test('accepts only bounded Atlas frame-rate modes', () {
    final session = GlobeBridgeSession.create(random: Random(6));
    final accepted = session.validate([
      command(session, 'atlasFrameRateMode', {'mode': 'interactive'}),
    ], expectedType: GlobeBridgeMessageType.atlasFrameRateMode);
    expect(accepted?.mode, 'interactive');
    expect(
      session.validate([
        command(session, 'atlasFrameRateMode', {'mode': 'maximum'}),
      ], expectedType: GlobeBridgeMessageType.atlasFrameRateMode),
      isNull,
    );
  });

  test('rejects stale, unknown, oversized and malformed commands', () {
    final session = GlobeBridgeSession.create(random: Random(4));
    final stale = GlobeBridgeSession.create(random: Random(5));
    expect(
      session.validate([
        command(stale, 'countrySelect', {'iso2': 'TR'}),
      ], expectedType: GlobeBridgeMessageType.countrySelect),
      isNull,
    );
    expect(
      session.validate([
        command(session, 'countrySelect', {'iso2': 'tr'}),
      ], expectedType: GlobeBridgeMessageType.countrySelect),
      isNull,
    );
    expect(
      session.validate([
        <String, Object?>{
          ...command(session, 'countrySelect', {'iso2': 'TR'}),
          'unknown': true,
        },
      ], expectedType: GlobeBridgeMessageType.countrySelect),
      isNull,
    );
    expect(
      session.validate([
        command(session, 'countrySelect', {'iso2': 'TR' * 5000}),
      ], expectedType: GlobeBridgeMessageType.countrySelect),
      isNull,
    );
  });

  test('rate limits commands per session without throwing', () {
    var now = DateTime.utc(2026, 1, 1);
    final session = GlobeBridgeSession.create(
      random: Random(8),
      now: () => now,
    );
    for (var i = 0; i < GlobeBridgeSession.maxEventsPerSecond; i++) {
      expect(
        session.validate([
          command(session, 'countryCardClose', const {}),
        ], expectedType: GlobeBridgeMessageType.countryCardClose),
        isNotNull,
      );
    }
    expect(
      session.validate([
        command(session, 'countryCardClose', const {}),
      ], expectedType: GlobeBridgeMessageType.countryCardClose),
      isNull,
    );
    now = now.add(const Duration(seconds: 1));
    expect(
      session.validate([
        command(session, 'countryCardClose', const {}),
      ], expectedType: GlobeBridgeMessageType.countryCardClose),
      isNotNull,
    );
  });

  test('trusted Globe navigation accepts only package-local asset roots', () {
    expect(
      isTrustedGlobeAssetUri(
        Uri.parse(
          'file:///android_asset/flutter_assets/assets/globe/index.html',
        ),
      ),
      isTrue,
    );
    expect(
      isTrustedGlobeAssetUri(
        Uri.parse(
          'file:///android_asset/flutter_assets/assets/globe/../secret',
        ),
      ),
      isFalse,
    );
    expect(
      isTrustedGlobeAssetUri(
        Uri.parse(
          'https://appassets.androidplatform.net/assets/flutter_assets/'
          'assets/globe/index.html',
        ),
      ),
      isTrue,
    );
    expect(
      isTrustedGlobeAssetUri(
        Uri.parse(
          'https://appassets.androidplatform.net/assets/flutter_assets/'
          'assets/globe/%2e%2e/secret.html',
        ),
      ),
      isFalse,
    );
    expect(
      isTrustedGlobeAssetUri(
        Uri.parse(
          'https://appassets.androidplatform.net/assets/flutter_assets/'
          'assets/globe/index.html?redirect=https://example.com',
        ),
      ),
      isFalse,
    );
    expect(isTrustedGlobeAssetUri(Uri.parse('https://example.com')), isFalse);
  });

  test('Android alone uses the HTTPS APK asset loader', () {
    expect(
      shouldUseAndroidGlobeAssetLoader(
        isWeb: false,
        platform: TargetPlatform.android,
      ),
      isTrue,
    );
    expect(
      shouldUseAndroidGlobeAssetLoader(
        isWeb: true,
        platform: TargetPlatform.android,
      ),
      isFalse,
    );
    expect(
      shouldUseAndroidGlobeAssetLoader(
        isWeb: false,
        platform: TargetPlatform.iOS,
      ),
      isFalse,
    );
  });
}
