import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:travel_archive/app/providers/operations_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/services/photo_library_service.dart';
import 'package:travel_archive/features/import/presentation/import_memories_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'native authorization preserves every decision without requesting access',
    () async {
      const channel = MethodChannel('com.fluttercandies/photo_manager');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var state = PermissionState.notDetermined;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return state.index;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final service = PhotoLibraryService();
      for (final entry in {
        PermissionState.notDetermined: PhotoLibraryAccess.notDetermined,
        PermissionState.denied: PhotoLibraryAccess.denied,
        PermissionState.restricted: PhotoLibraryAccess.restricted,
        PermissionState.limited: PhotoLibraryAccess.limited,
        PermissionState.authorized: PhotoLibraryAccess.full,
      }.entries) {
        state = entry.key;
        expect(await service.accessLevel(), entry.value);
        expect(await service.hasPermission(), entry.value.canRead);
      }
      expect(calls, everyElement('getPermissionState'));
    },
  );

  _iosTest('iOS primer is neutral, single action, and waits for user input', (
    tester,
  ) async {
    final service = _Photos(PhotoLibraryAccess.notDetermined);
    await _mount(tester, service);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
    expect(
      tester
          .widget<PopScope>(
            find.byWidgetPredicate((widget) => widget is PopScope),
          )
          .canPop,
      isFalse,
    );
    expect(service.requests, 0);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(service.requests, 1);
    expect(find.text('Photo access settings'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(
      tester
          .widget<PopScope>(
            find.byWidgetPredicate((widget) => widget is PopScope),
          )
          .canPop,
      isTrue,
    );
    await tester.pumpWidget(const SizedBox());
    await _mount(tester, service);
    expect(find.text('Continue'), findsNothing);
    expect(find.text('Photo access settings'), findsOneWidget);
    expect(service.requests, 1);
  });

  for (final grant in [PhotoLibraryAccess.limited, PhotoLibraryAccess.full]) {
    _iosTest('Continue accepts $grant without asking for broader access', (
      tester,
    ) async {
      final service = _Photos(PhotoLibraryAccess.notDetermined)
        ..requestResult = grant;
      await _mount(tester, service);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(service.requests, 1);
      expect(service.albumReads, 1);
      expect(service.settingsVisits, 0);
      expect(find.text('Continue'), findsNothing);
      expect(
        find.text('Manage photo selection'),
        grant == PhotoLibraryAccess.limited ? findsOneWidget : findsNothing,
      );
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    });
  }

  _iosTest(
    'previous denial opens settings, limited grant returns to usable picker',
    (tester) async {
      final service = _Photos(PhotoLibraryAccess.denied);
      await _mount(tester, service);
      expect(service.requests, 0);
      service.settingsResult = PhotoLibraryAccess.limited;
      await tester.tap(find.text('Photo access settings'));
      await tester.pumpAndSettle();
      expect(service.settingsVisits, 1);
      expect(service.requests, 0);
      expect(find.text('Manage photo selection'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'Manage photo selection'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(OutlinedButton, 'Photo access settings'),
        findsOneWidget,
      );
      expect(find.text('Allow all photos'), findsNothing);
      expect(service.albumReads, greaterThan(0));
      await tester.tap(find.text('Manage photo selection'));
      await tester.pumpAndSettle();
      expect(service.selectionVisits, 1);
    },
  );

  _iosTest(
    'restricted access offers no impossible permission or settings action',
    (tester) async {
      final service = _Photos(PhotoLibraryAccess.restricted);
      await _mount(tester, service);
      expect(find.text('Continue'), findsNothing);
      expect(find.text('Photo access settings'), findsNothing);
      expect(find.textContaining('restricted on this device'), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      expect(service.requests, 0);
    },
  );

  _iosTest('query failure can retry and never masquerades as a denial', (
    tester,
  ) async {
    final service = _Photos(PhotoLibraryAccess.notDetermined)..failQuery = true;
    await _mount(tester, service);
    expect(
      find.text('Photo access could not be checked. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Photo access settings'), findsNothing);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    service.failQuery = false;
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
    expect(service.requests, 0);
  });

  _iosTest('pending request cannot duplicate and failure restores exit', (
    tester,
  ) async {
    final service = _Photos(PhotoLibraryAccess.notDetermined)
      ..pending = Completer<bool>();
    await _mount(tester, service);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    expect(service.requests, 1);
    service.pending!.completeError(
      PlatformException(code: 'permission_failed'),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  _iosTest('access revoked in Settings is reflected after resuming', (
    tester,
  ) async {
    final service = _Photos(PhotoLibraryAccess.limited);
    await _mount(tester, service);
    expect(find.text('Manage photo selection'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    service.access = PhotoLibraryAccess.denied;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Manage photo selection'), findsNothing);
    expect(find.textContaining('Photo access is off'), findsOneWidget);
    expect(service.requests, 0);
  });

  _iosTest(
    'all 11 locales fit small screens with large text in every access state',
    (tester) async {
      for (final locale in MemoryMapLocalizations.supportedLocales) {
        for (final access in [
          PhotoLibraryAccess.notDetermined,
          PhotoLibraryAccess.denied,
          PhotoLibraryAccess.restricted,
          PhotoLibraryAccess.limited,
        ]) {
          await tester.pumpWidget(const SizedBox());
          await _mount(
            tester,
            _Photos(access),
            locale: locale,
            textScale: 2,
            size: const Size(360, 800),
          );
          expect(
            tester.takeException(),
            isNull,
            reason: '${locale.languageCode}: $access',
          );
          final copy = MemoryMapLocalizations.of(
            tester.element(find.byType(ImportMemoriesScreen)),
          );
          if (access == PhotoLibraryAccess.notDetermined) {
            expect(find.text(copy.commonContinue), findsOneWidget);
          }
        }
      }
    },
  );

  testWidgets(
    'Android initial denied state still allows contextual permission request',
    (tester) async {
      final service = _Photos(PhotoLibraryAccess.denied);
      await _mount(tester, service);
      expect(find.text('Continue'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Photo access settings'), findsOneWidget);
      expect(service.requests, 1);
    },
  );
}

Future<void> _mount(
  WidgetTester tester,
  _Photos service, {
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(430, 1100),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [photoLibraryServiceProvider.overrideWithValue(service)],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        locale: locale,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
        supportedLocales: MemoryMapLocalizations.supportedLocales,
        home: const ImportMemoriesScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Photos extends PhotoLibraryService {
  _Photos(this.access);
  PhotoLibraryAccess access;
  PhotoLibraryAccess? settingsResult;
  PhotoLibraryAccess requestResult = PhotoLibraryAccess.denied;
  bool failQuery = false;
  Completer<bool>? pending;
  int requests = 0;
  int settingsVisits = 0;
  int selectionVisits = 0;
  int albumReads = 0;
  @override
  Future<PhotoLibraryAccess> accessLevel() async {
    if (failQuery) throw PlatformException(code: 'status_failed');
    return access;
  }

  @override
  Future<bool> requestPermission() async {
    requests++;
    if (pending != null) return pending!.future;
    access = requestResult;
    return access.canRead;
  }

  @override
  Future<void> openAccessSettings() async {
    settingsVisits++;
    access = settingsResult ?? access;
  }

  @override
  Future<void> manageLimitedAccess() async {
    selectionVisits++;
  }

  @override
  Future<List<AssetPathEntity>> fetchAlbums() async {
    albumReads++;
    return [];
  }
}

void _iosTest(String description, WidgetTesterCallback callback) {
  testWidgets(
    description,
    callback,
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
