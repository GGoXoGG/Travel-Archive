import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shell keeps branch-root predictive feedback out of pushed routes', () {
    final shell = File('lib/app/bottom_nav_shell.dart').readAsStringSync();

    expect(shell, contains('PopScope<void>'));
    expect(shell, contains('canPop: isHomeBranch'));
    expect(shell, contains('handleStartBackGesture'));
    expect(shell, contains('handleCommitBackGesture'));
    expect(
      shell,
      contains("_shellRootPaths = {'/home', '/globe', '/memories', '/nearby'}"),
    );
    expect(shell, contains('routeInformationProvider.value.uri.path'));
    expect(shell, contains('_modalRoute?.isCurrent != true'));
    expect(shell, isNot(contains('SystemNavigator.setFrameworkHandlesBack')));
    expect(
      shell,
      isNot(contains('NotificationListener<NavigationNotification>')),
    );
  });

  test('route taxonomy distinguishes shell roots from pushed pages', () {
    final router = File('lib/app/router.dart').readAsStringSync();

    expect(router, contains('AppRouteContract contract'));
    expect(router, contains('AppRouteContractScope'));
    expect(
      RegExp(r'AppRouteContract\.rootTab\(\)').allMatches(router).length,
      greaterThanOrEqualTo(5),
    );
    expect(router, contains('AppRouteContract.fullscreenModal()'));
  });

  test(
    'critical nested surfaces expose the standard route leading control',
    () {
      const paths = <String>[
        'lib/features/stats/presentation/stats_screen.dart',
        'lib/features/home/presentation/memory_feed_screen.dart',
        'lib/features/gallery/presentation/gallery_screen.dart',
        'lib/features/home/presentation/on_this_day_screen.dart',
        'lib/features/trips/presentation/trips_screen.dart',
        'lib/features/share_map/presentation/share_map_screen.dart',
        'lib/features/settings/presentation/settings_screen.dart',
        'lib/features/offline_maps/presentation/downloaded_maps_screen.dart',
      ];

      for (final path in paths) {
        final source = File(path).readAsStringSync();
        expect(
          source,
          contains('AppRouteLeadingButton'),
          reason: '$path must expose the shared route-owned leading control',
        );
      }
    },
  );

  test('quick-memory never pushes a second StatefulShellRoute match', () {
    final hub = File(
      'lib/features/memory/presentation/quick_memory_hub_screen.dart',
    ).readAsStringSync();

    final picker = File(
      'lib/features/memory/presentation/quick_memory_sheet.dart',
    ).readAsStringSync();
    expect(hub, contains('QuickMemorySheet(routeMode: true)'));
    for (final source in [hub, picker]) {
      expect(source, isNot(contains("context.push('/nearby')")));
      expect(source, isNot(contains("context.push('/globe')")));
    }
  });

  test('every create-memory chooser entry uses one transaction', () {
    final shell = File('lib/app/bottom_nav_shell.dart').readAsStringSync();
    final home = File(
      'lib/features/home/presentation/home_screen.dart',
    ).readAsStringSync();
    final flow = File(
      'lib/features/memory/application/create_memory_entry_flow.dart',
    ).readAsStringSync();

    expect(shell, contains('_createMemoryEntryFlow.launch'));
    expect(home, contains('_createMemoryEntryFlow.launch'));
    expect(flow, contains('runExclusive<void>'));
    expect(flow, contains('await showChooser(context)'));
    expect(flow, contains('await transactions.settleMutation()'));
  });

  test('visible route controls preserve PopScope and Form veto contracts', () {
    final coordinator = File(
      'lib/app/navigation/navigation_transaction_coordinator.dart',
    ).readAsStringSync();
    final contract = File(
      'lib/app/navigation/app_route_contract.dart',
    ).readAsStringSync();

    expect(coordinator, contains('await navigator.maybePop<T>(result)'));
    expect(coordinator, isNot(contains('navigator?.canPop()')));
    expect(coordinator, isNot(contains('router?.canPop()')));
    expect(contract, contains('_requestFallbackPop'));
    expect(contract, contains('await navigator.maybePop<void>()'));
  });
}
