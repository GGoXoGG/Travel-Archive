import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/offline_map/offline_map_models.dart';
import 'package:travel_archive/features/offline_maps/presentation/offline_destination_download_sheet.dart';
import 'package:travel_archive/l10n/app_localizations.dart';

void main() {
  testWidgets('destination package sheet keeps the download decision simple', (
    tester,
  ) async {
    final progress = StreamController<OfflineMapProgress>();
    addTearDown(progress.close);
    OfflineThemeSelection? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        locale: const Locale('en'),
        localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
        supportedLocales: MemoryMapLocalizations.supportedLocales,
        home: Scaffold(
          body: OfflineDestinationDownloadSheet(
            plan: _plan,
            initialThemeSelection: OfflineThemeSelection.dark,
            allowMobileData: false,
            progress: progress.stream,
            onMobileDataChanged: (_) {},
            onStart: (themeSelection, _) async {
              selected = themeSelection;
              throw const OfflineMapException(
                OfflineDestinationFailureCode.downloadFailed,
              );
            },
            onCancel: () async {},
          ),
        ),
      ),
    );

    expect(find.text('Ankara'), findsOneWidget);
    expect(find.text('About 8 MB–12 MB'), findsOneWidget);
    expect(find.text('Up to zoom 14'), findsNothing);
    expect(find.text('Light'), findsNothing);
    expect(find.text('Dark'), findsNothing);
    expect(find.text('Light and dark'), findsNothing);

    await tester.tap(find.text('Download for offline use'));
    await tester.pump();

    expect(selected, OfflineThemeSelection.light);
    expect(tester.takeException(), isNull);
  });
}

const _plan = OfflineMapDownloadPlan(
  coverage: OfflineDestinationCoverage(
    destinationId: 'ankara',
    destinationName: 'Ankara',
    bounds: OfflineDestinationBounds(
      south: 39.92,
      west: 32.84,
      north: 39.95,
      east: 32.89,
    ),
    source: 'test',
  ),
  tileCount: OfflineTileCount(
    requestedTilesByZoom: <int, int>{14: 12},
    newUniqueBaseTilesByZoom: <int, int>{14: 12},
    totalUniqueBaseTiles: 12,
    styleResourceCountEstimate: 4,
    sourceCount: 1,
    confidenceNote: 'test',
  ),
  estimates: <OfflineThemeSelection, OfflineMapSizeEstimate>{
    OfflineThemeSelection.light: OfflineMapSizeEstimate(
      estimatedMinBytes: 8 * 1024 * 1024,
      estimatedMaxBytes: 12 * 1024 * 1024,
      confidence: OfflineEstimateConfidence.conservative,
      modelVersion: 'test',
    ),
    OfflineThemeSelection.dark: OfflineMapSizeEstimate(
      estimatedMinBytes: 8 * 1024 * 1024,
      estimatedMaxBytes: 12 * 1024 * 1024,
      confidence: OfflineEstimateConfidence.conservative,
      modelVersion: 'test',
    ),
    OfflineThemeSelection.both: OfflineMapSizeEstimate(
      estimatedMinBytes: 10 * 1024 * 1024,
      estimatedMaxBytes: 16 * 1024 * 1024,
      confidence: OfflineEstimateConfidence.conservative,
      modelVersion: 'test',
    ),
  },
  availableStorageBytes: 1024 * 1024 * 1024,
  networkKind: OfflineNetworkKind.wifi,
  requiresLargeCoverageConfirmation: false,
  includeIdeographs: false,
);
