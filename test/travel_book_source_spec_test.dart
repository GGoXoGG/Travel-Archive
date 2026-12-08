import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_source_spec.dart';

void main() {
  group('TravelBookSourceSpec', () {
    test('round-trips every public source kind', () {
      final specs = <TravelBookSourceSpec>[
        const TravelBookSourceSpec.trip(tripId: ' trip-1 ', title: ' Weekend '),
        TravelBookSourceSpec.dateRange(
          startDate: DateTime(2024, 1, 1),
          endDate: DateTime(2024, 1, 31, 23, 59, 59),
          title: ' January ',
        ),
        const TravelBookSourceSpec.place(
          title: ' Istanbul ',
          countryId: ' TR ',
          placeId: ' istanbul ',
        ),
        const TravelBookSourceSpec.selectedMemories(
          memoryIds: {' memory-2 ', 'memory-1', ''},
          title: ' Highlights ',
        ),
      ];

      for (final raw in specs) {
        final normalized = raw.normalized();
        final restored = TravelBookSourceSpec.fromJsonString(
          normalized.toJsonString(),
        );
        expect(restored.kind, normalized.kind);
        expect(restored.title, normalized.title);
        expect(restored.tripId, normalized.tripId);
        expect(restored.startDate, normalized.startDate);
        expect(restored.endDate, normalized.endDate);
        expect(restored.countryId, normalized.countryId);
        expect(restored.placeId, normalized.placeId);
        expect(restored.memoryIds, normalized.memoryIds);
      }
    });

    test('serializes selected memory ids deterministically', () {
      const spec = TravelBookSourceSpec.selectedMemories(
        memoryIds: {'memory-c', 'memory-a', 'memory-b'},
        title: 'Selection',
      );

      expect(spec.toJson()['memoryIds'], <String>[
        'memory-a',
        'memory-b',
        'memory-c',
      ]);
      expect(spec.toJsonString(), spec.toJsonString());
    });

    test('rejects incomplete or unsafe source definitions', () {
      expect(
        () => const TravelBookSourceSpec.trip(tripId: '').normalized(),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => TravelBookSourceSpec.dateRange(
          startDate: DateTime(2024, 2, 1),
          endDate: DateTime(2024, 1, 1),
          title: 'Reverse',
        ).normalized(),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => const TravelBookSourceSpec.place(title: 'Nowhere').normalized(),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => const TravelBookSourceSpec.selectedMemories(
          memoryIds: {},
          title: 'Empty',
        ).normalized(),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects unknown persisted source kinds', () {
      expect(
        () => TravelBookSourceSpec.fromJson(<String, Object?>{
          'version': 1,
          'kind': 'hiddenTrip',
          'title': 'Invalid',
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects future persisted source versions', () {
      expect(
        () => TravelBookSourceSpec.fromJson(<String, Object?>{
          'version': TravelBookSourceSpec.currentVersion + 1,
          'kind': TravelBookSourceKind.trip.name,
          'title': 'Future',
          'tripId': 'trip-1',
        }),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
