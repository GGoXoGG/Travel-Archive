import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/database_providers.dart';
import 'package:travel_archive/app/providers/operations_providers.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/operations/patch5_operation_store.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/features/poi/application/poi_relationship_operation_service.dart';
import 'package:travel_archive/features/poi/presentation/poi_screen.dart';
import 'package:travel_archive/features/poi/presentation/poi_ui.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

const poi = Poi(
  id: 'reference-probe',
  travelPlaceId: 'tr:istanbul',
  name: 'Test POI',
  source: 'geo_vnext',
  hydrationState: 'hydrated',
  type: 'museum',
  status: 'visited',
  lat: 41,
  lon: 29,
  isPredefined: true,
  isUserCreated: false,
);

class RecordingRelationships extends PoiRelationshipOperationService {
  RecordingRelationships(AppDatabase db, StatusPropagationService propagation)
    : super(
        database: db,
        propagation: propagation,
        operations: Patch5OperationStore(db),
      );
  Future<OperationResult<PoiRelationshipChange>>? last;
  @override
  Future<OperationResult<PoiRelationshipChange>> toggleStatus({
    required String poiId,
    required String status,
  }) => last = super.toggleStatus(poiId: poiId, status: status);
}

void main() {
  for (final visited in [false, true]) {
    for (final relation in ['none', 'wishlist', 'planned', 'both']) {
      testWidgets(
        'detail independent selection visited=$visited relation=$relation survives refresh and reopen',
        (tester) async {
          final db = AppDatabase.forTesting(NativeDatabase.memory());
          final propagation = StatusPropagationService(database: db);
          await tester.runAsync(() async {
            if (visited) {
              await propagation.togglePoiStatus(
                poiId: poi.id,
                status: 'visited',
              );
            }
            if (relation == 'both') {
              await db.customStatement(
                "INSERT INTO geo_entity_user_relations(subject_kind,subject_id,is_favorite,is_planned,updated_at) VALUES('reference_poi','reference-probe',1,1,1)",
              );
            } else if (relation != 'none') {
              await propagation.togglePoiStatus(
                poiId: poi.id,
                status: relation,
              );
            }
          });
          final container = ProviderContainer(
            overrides: [databaseProvider.overrideWithValue(db)],
          );
          addTearDown(() async {
            container.dispose();
            await db.close();
          });
          Widget app(bool open) => UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: const Locale('tr'),
              localizationsDelegates:
                  MemoryMapLocalizations.localizationsDelegates,
              supportedLocales: MemoryMapLocalizations.supportedLocales,
              home: Scaffold(
                body: open
                    ? const PoiRelationshipStatusBar(poi: poi)
                    : const SizedBox(),
              ),
            ),
          );
          Future<void> expectSelection() async {
            await tester.runAsync(
              () => container.read(poiRelationshipStateProvider(poi.id).future),
            );
            await tester.pumpAndSettle();
            final chips = tester
                .widgetList<PoiStatusChip>(find.byType(PoiStatusChip))
                .toList();
            expect(chips.map((c) => c.selected), [
              visited,
              relation == 'wishlist' || relation == 'both',
              relation == 'planned' || relation == 'both',
            ]);
            expect(chips.every((c) => c.onTap != null), isTrue);
          }

          await tester.pumpWidget(app(true));
          await expectSelection();
          container.invalidate(poiRelationshipStateProvider(poi.id));
          await expectSelection();
          await tester.pumpWidget(app(false));
          await tester.pump();
          await tester.pumpWidget(app(true));
          await expectSelection();
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
  for (final relation in ['wishlist', 'planned']) {
    for (final previouslySelected in [false, true]) {
      testWidgets(
        '$relation while visited reports ${previouslySelected ? "remove" : "add"}',
        (tester) async {
          final db = AppDatabase.forTesting(NativeDatabase.memory());
          final propagation = StatusPropagationService(database: db);
          final service = RecordingRelationships(db, propagation);
          await tester.runAsync(() async {
            await propagation.togglePoiStatus(poiId: poi.id, status: 'visited');
            if (previouslySelected) {
              await propagation.togglePoiStatus(
                poiId: poi.id,
                status: relation,
              );
            }
          });
          final container = ProviderContainer(
            overrides: [
              databaseProvider.overrideWithValue(db),
              poiRelationshipOperationServiceProvider.overrideWithValue(
                service,
              ),
            ],
          );
          addTearDown(() async {
            container.dispose();
            await db.close();
          });
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                locale: const Locale('tr'),
                localizationsDelegates:
                    MemoryMapLocalizations.localizationsDelegates,
                supportedLocales: MemoryMapLocalizations.supportedLocales,
                home: const Scaffold(body: PoiRelationshipStatusBar(poi: poi)),
              ),
            ),
          );
          await tester.runAsync(
            () => container.read(poiRelationshipStateProvider(poi.id).future),
          );
          await tester.pumpAndSettle();
          final l10n = MemoryMapLocalizations.of(
            tester.element(find.byType(PoiRelationshipStatusBar)),
          );
          final label = relation == 'wishlist'
              ? l10n.poiWishlist
              : l10n.poiPlanned;
          await tester.runAsync(() async {
            await tester.tap(find.text(label));
            final result =
                await service.last! as OperationSuccess<PoiRelationshipChange>;
            expect(result.value.previouslySelected, previouslySelected);
            final state = await propagation.poiRelationships(poi.id);
            expect(state.visited, isTrue);
            expect(
              relation == 'wishlist' ? state.wishlist : state.planned,
              !previouslySelected,
            );
          });
          await tester.pump(const Duration(milliseconds: 300));
          final message = relation == 'wishlist'
              ? (previouslySelected
                    ? l10n.poiStatusWishlistRemoved(poi.name)
                    : l10n.poiStatusWishlistAdded(poi.name))
              : (previouslySelected
                    ? l10n.poiStatusPlannedRemoved(poi.name)
                    : l10n.poiStatusPlannedAdded(poi.name));
          expect(find.text(message), findsOneWidget);
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 5));
        },
      );
    }
  }
}
