import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/widgets/travel_atlas_mini_preview.dart';

void main() {
  testWidgets('travel atlas mini preview renders empty and visited states', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const SizedBox(
          width: 320,
          height: 180,
          child: TravelAtlasMiniPreview(countries: []),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const SizedBox(
          width: 320,
          height: 180,
          child: TravelAtlasMiniPreview(
            countries: [
              Country(
                id: 'FR',
                name: 'France',
                status: 'visited',
                visitedAt: null,
                lat: 46.2276,
                lon: 2.2137,
                placeHydrationState: 'idle',
                placesHydratedAt: null,
              ),
            ],
            showVisitedMarkers: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
