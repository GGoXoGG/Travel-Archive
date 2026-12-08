import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/features/nearby/application/nearby_discovery_provider.dart';
import 'package:travel_archive/features/nearby/application/nearby_radius_policy.dart';
import 'package:travel_archive/features/nearby/presentation/nearby_radius_selector.dart';
import 'package:travel_archive/features/nearby/presentation/nearby_ui.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

NearbyPoiItem item(int index, double latitude) => NearbyPoiItem(
  key: '$index',
  localPoiId: '$index',
  name: 'Place $index',
  type: 'museum',
  kinds: 'museum',
  rate: 0,
  lat: latitude,
  lng: 0,
  status: 'default',
  destinationStableId: 'test',
  memoryCount: 0,
  source: NearbyPoiItemSource.reference,
);

void main() {
  List<NearbyPoiItem> sample(int total, int within1km) => [
    for (var i = 0; i < total; i++)
      item(i, i < within1km ? .006 + i * .0001 : .02),
  ];
  bool shows(List<NearbyPoiItem> items) => NearbyRadiusPolicy.showsSelector(
    broadItems: items,
    latitude: 0,
    longitude: 0,
  );
  List<NearbyPoiItem> visible(List<NearbyPoiItem> items, double radius) =>
      NearbyRadiusPolicy.visibleItems(
        broadItems: items,
        latitude: 0,
        longitude: 0,
        selectedRadiusMeters: radius,
      );

  test('requires at least 10 broad results and at least 3 within 1 km', () {
    expect(shows(sample(9, 3)), isFalse);
    expect(shows(sample(10, 2)), isFalse);
    expect(shows(sample(69, 2)), isFalse);
    expect(shows(sample(10, 3)), isTrue);
    expect(shows(sample(69, 3)), isTrue);
    expect(shows([]), isFalse);
  });

  test(
    'disabled control leaves 3 km results visible for every prior choice',
    () {
      for (final items in [sample(9, 3), sample(69, 2)]) {
        for (final radius in NearbyRadiusPolicy.options) {
          expect(visible(items, radius), items);
        }
      }
    },
  );

  test('dense default selects 1 km; narrowing never changes eligibility', () {
    final items = sample(10, 3);
    expect(
      visible(
        items,
        NearbyRadiusPolicy.defaultDenseRadiusMeters,
      ).map((p) => p.key),
      ['0', '1', '2'],
    );
    expect(visible(items, 500), isEmpty);
    expect(shows(items), isTrue);
    expect(visible(items, 3000), items);
    expect(visible(items, 1000), hasLength(3));
  });

  testWidgets('compact button opens three choices and matches map controls', (
    tester,
  ) async {
    var selected = 1000.0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('tr'),
        localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
        supportedLocales: MemoryMapLocalizations.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: Align(
                alignment: Alignment.topRight,
                child: NearbyMapControlStack(
                  twoDimensional: false,
                  followingUser: true,
                  isBusy: false,
                  onToggleDimension: () {},
                  onRecenter: () {},
                  dimensionTooltip: '2D',
                  recenterTooltip: 'Konum',
                  radiusControl: NearbyRadiusSelector(
                    selectedRadiusMeters: selected,
                    onChanged: (radius) => setState(() => selected = radius),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final button = find.byKey(const ValueKey('nearby-radius-button'));
    expect(find.text('1km'), findsOneWidget);
    expect(find.text('500 m'), findsNothing);
    expect(find.text('3 km'), findsNothing);
    final dimension = find.byType(NearbyMapTextButton).first;
    expect(tester.getSize(button), tester.getSize(dimension));
    expect(tester.getRect(button).left, tester.getRect(dimension).left);
    expect(
      tester.getRect(button).top,
      greaterThan(tester.getRect(dimension).bottom),
    );
    for (final radius in [500, 3000, 1000]) {
      await tester.tap(button);
      await tester.pumpAndSettle();
      for (final option in [500, 1000, 3000]) {
        expect(find.byKey(ValueKey('nearby-radius-$option')), findsOneWidget);
      }
      await tester.tap(find.byKey(ValueKey('nearby-radius-$radius')));
      await tester.pumpAndSettle();
      expect(selected, radius.toDouble());
      expect(find.byKey(ValueKey('nearby-radius-$radius')), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('compact menu leaves outside map taps usable without a barrier', (
    tester,
  ) async {
    var mapTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
        supportedLocales: MemoryMapLocalizations.supportedLocales,
        home: Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => mapTaps++,
                  child: const ColoredBox(color: Colors.white),
                ),
              ),
              Align(
                alignment: Alignment.topRight,
                child: NearbyRadiusSelector(
                  selectedRadiusMeters: 1000,
                  onChanged: (_) {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('nearby-radius-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nearby-radius-500')), findsOneWidget);
    // Verify actual outside interaction; route/tooltip overlays may also
    // contain a ModalBarrier unrelated to the radius menu.
    await tester.tapAt(const Offset(50, 400));
    await tester.pumpAndSettle();
    expect(mapTaps, 1);
    expect(find.byKey(const ValueKey('nearby-radius-500')), findsNothing);
  });
}
