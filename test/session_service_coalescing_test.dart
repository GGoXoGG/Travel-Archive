import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/session_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SessionService in-flight sharing', () {
    test('concurrent restoreSession calls share one future', () async {
      SharedPreferences.setMockInitialValues({
        'session_updatedAt': _validUpdatedAt(),
        'session_lastActiveTab': 'home',
        'session_lastCountryId': 'TR',
      });
      final prefs = await SharedPreferences.getInstance();
      final service = SessionService(prefs);

      final first = service.restoreSession();
      final second = service.restoreSession();

      expect(identical(first, second), isTrue);

      final session = await first;
      expect(session?.lastActiveTab, 'home');
      expect(session?.lastCountryId, 'TR');
    });

    test(
      'restoreSession clears in-flight state after expired-session cleanup',
      () async {
        SharedPreferences.setMockInitialValues({
          'session_updatedAt': _expiredUpdatedAt(),
          'session_lastActiveTab': 'home',
        });
        final prefs = await SharedPreferences.getInstance();
        final service = SessionService(prefs);

        final first = service.restoreSession();
        final second = service.restoreSession();

        expect(identical(first, second), isTrue);
        expect(await first, isNull);

        await prefs.setInt('session_updatedAt', _validUpdatedAt());
        await prefs.setString('session_lastActiveTab', 'globe');

        final retry = service.restoreSession();

        expect(identical(first, retry), isFalse);
        expect((await retry)?.lastActiveTab, 'globe');
      },
    );

    test('restoreSession reuses a short-lived snapshot', () async {
      var now = DateTime.utc(2026, 7, 3, 12);
      SharedPreferences.setMockInitialValues({
        'session_updatedAt': _validUpdatedAt(),
        'session_lastActiveTab': 'home',
        'session_lastCountryId': 'TR',
      });
      final prefs = await SharedPreferences.getInstance();
      final service = SessionService(
        prefs,
        now: () => now,
        restoreCacheWindow: const Duration(seconds: 10),
      );

      expect((await service.restoreSession())?.lastActiveTab, 'home');

      await prefs.setString('session_lastActiveTab', 'memories');
      expect((await service.restoreSession())?.lastActiveTab, 'home');

      await service.updateTab('globe');
      expect((await service.restoreSession())?.lastActiveTab, 'globe');

      // Once the versioned envelope exists it is authoritative. A stale
      // compatibility key must not overwrite the committed snapshot after the
      // short-lived in-memory cache expires.
      await prefs.setString('session_lastActiveTab', 'nearby');
      now = now.add(const Duration(seconds: 11));
      expect((await service.restoreSession())?.lastActiveTab, 'globe');
    });

    test('map camera snapshots are isolated by surface identity', () async {
      var now = DateTime.utc(2026, 7, 13, 12);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = SessionService(prefs, now: () => now);

      await service.updateMapPosition(39, 35, 5.5, mapKey: 'country:TR');
      now = now.add(const Duration(seconds: 3));
      await service.updateMapPosition(41, 29, 13, mapKey: 'place:TR:istanbul');

      final country = service.restoreMapPositionFor('country:TR');
      final place = service.restoreMapPositionFor('place:TR:istanbul');
      expect(country?.lat, 39);
      expect(country?.zoom, 5.5);
      expect(place?.lat, 41);
      expect(place?.zoom, 13);
      expect(service.restoreMapPositionFor('country:FR'), isNull);
    });

    test('forced spatial snapshot bypasses the camera save throttle', () async {
      var now = DateTime.utc(2026, 7, 13, 12);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = SessionService(prefs, now: () => now);

      await service.updateMapPosition(39, 35, 5.5, mapKey: 'country:TR');
      await service.updateMapPosition(
        41,
        29,
        13,
        mapKey: 'nearby',
        force: true,
      );

      final nearby = service.restoreMapPositionFor('nearby');
      expect(nearby?.lat, 41);
      expect(nearby?.lon, 29);
      expect(nearby?.zoom, 13);

      await service.updateTab('nearby');
      expect(prefs.getString('session_lastActiveTab'), 'nearby');
    });

    test(
      'forced lifecycle tab save preserves the latest throttled tab',
      () async {
        var now = DateTime.utc(2026, 7, 13, 12);
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final service = SessionService(prefs, now: () => now);

        await service.updateTab('globe');
        await service.updateTab('nearby');
        expect(prefs.getString('session_lastActiveTab'), 'globe');

        await service.updateTab('nearby', force: true);
        expect(prefs.getString('session_lastActiveTab'), 'nearby');
      },
    );

    test('latest queued location write wins', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = SessionService(prefs);

      final stale = service.updateLastCountry('OLD');
      final latest = service.updateLocation(countryId: 'TR', placeId: 'konya');
      await Future.wait([stale, latest]);

      expect(prefs.getString('session_lastCountryId'), 'TR');
      expect(prefs.getString('session_lastPlaceId'), 'konya');
    });

    test(
      'versioned session snapshot clears nullable fields atomically',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final service = SessionService(prefs);

        await service.saveSession(
          AppSession(
            lastActiveTab: 'globe',
            lastCountryId: 'TR',
            lastPlaceId: 'ankara',
            updatedAt: _validUpdatedAt(),
          ),
          force: true,
        );
        await service.saveSession(
          AppSession(lastActiveTab: 'home', updatedAt: _validUpdatedAt()),
          force: true,
        );

        final restored = await SessionService(prefs).restoreSession();
        expect(restored?.lastActiveTab, 'home');
        expect(restored?.lastCountryId, isNull);
        expect(restored?.lastPlaceId, isNull);
        expect(prefs.getString('session_lastCountryId'), isNull);
        expect(prefs.getString('session_lastPlaceId'), isNull);
        expect(prefs.getString('session_envelopeV2'), isNotEmpty);
      },
    );

    test('different map surfaces do not throttle each other', () async {
      var now = DateTime.utc(2026, 7, 28, 12);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = SessionService(prefs, now: () => now);

      await service.updateMapPosition(39, 35, 5, mapKey: 'country:TR');
      await service.updateMapPosition(41, 29, 13, mapKey: 'city:istanbul');

      expect(service.restoreMapPositionFor('country:TR')?.lat, 39);
      expect(service.restoreMapPositionFor('city:istanbul')?.lat, 41);

      await service.updateMapPosition(40, 36, 6, mapKey: 'country:TR');
      expect(service.restoreMapPositionFor('country:TR')?.lat, 39);
      now = now.add(const Duration(seconds: 3));
      await service.updateMapPosition(40, 36, 6, mapKey: 'country:TR');
      expect(service.restoreMapPositionFor('country:TR')?.lat, 40);
    });

    test('concurrent validateSession calls share one future', () async {
      SharedPreferences.setMockInitialValues({
        'session_updatedAt': _validUpdatedAt(),
        'session_lastCountryId': 'missing-country',
      });
      final prefs = await SharedPreferences.getInstance();
      final service = SessionService(prefs);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final first = service.validateSession(db);
      final second = service.validateSession(db);

      expect(identical(first, second), isTrue);
      await first;

      // Immutable geographic identities belong to the active VNext package.
      // AppDatabase validation must preserve the opaque id for route-level
      // validation instead of probing removed legacy geography tables.
      expect(prefs.getString('session_lastCountryId'), 'missing-country');
    });

    test(
      'validateSession preserves VNext ids and caches repeated success',
      () async {
        var now = DateTime.utc(2026, 7, 3, 12);
        SharedPreferences.setMockInitialValues({
          'session_updatedAt': _validUpdatedAt(),
          'session_lastCountryId': 'missing-country',
        });
        final prefs = await SharedPreferences.getInstance();
        final service = SessionService(
          prefs,
          now: () => now,
          validationCacheWindow: const Duration(seconds: 10),
        );
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        await service.validateSession(db);
        expect(prefs.getString('session_lastCountryId'), 'missing-country');

        await prefs.setString('session_lastCountryId', 'still-missing');
        await service.validateSession(db);
        expect(prefs.getString('session_lastCountryId'), 'still-missing');

        now = now.add(const Duration(seconds: 11));
        await service.validateSession(db);
        expect(prefs.getString('session_lastCountryId'), 'still-missing');
      },
    );

    test('validateSession clears in-flight state after completion', () async {
      SharedPreferences.setMockInitialValues({
        'session_updatedAt': _validUpdatedAt(),
        'session_lastCountryId': 'missing-country',
      });
      final prefs = await SharedPreferences.getInstance();
      final service = SessionService(prefs);
      final db = AppDatabase.forTesting(NativeDatabase.memory());

      await db.close();

      final first = service.validateSession(db);
      final second = service.validateSession(db);

      expect(identical(first, second), isTrue);
      await first;

      final retryDb = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(retryDb.close);
      final retry = service.validateSession(retryDb);

      expect(identical(first, retry), isFalse);
      await retry;
      expect(prefs.getString('session_lastCountryId'), 'missing-country');
    });
  });
}

int _validUpdatedAt() => DateTime.now().millisecondsSinceEpoch;

int _expiredUpdatedAt() =>
    DateTime.now().subtract(const Duration(days: 31)).millisecondsSinceEpoch;
