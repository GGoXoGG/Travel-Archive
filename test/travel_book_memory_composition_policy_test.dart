import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_composition_policy.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_layout_solver.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_grouping_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  group('TravelBookMemoryCompositionPolicy', () {
    test('one or two photos may share prose; dense pages may not', () {
      expect(
        [
          for (var count = 0; count <= 7; count++)
            TravelBookMemoryCompositionPolicy.canShareNarrativeWithPhotoCount(
              count,
            ),
        ],
        orderedEquals(const [
          false,
          true,
          true,
          false,
          false,
          false,
          false,
          false,
        ]),
      );
    });

    test(
      'all engine/editor page-capacity contracts share one domain constant',
      () {
        expect(travelBookMaxPhotosPerMemoryPage, 6);
        expect(
          TravelBookMemoryCompositionPolicy.maxPhotosPerPage,
          travelBookMaxPhotosPerMemoryPage,
        );
        expect(
          TravelBookPhotoGroupingService.maxPhotosPerPage,
          travelBookMaxPhotosPerMemoryPage,
        );
        expect(
          TravelBookMemoryLayoutSolver.maxPhotosPerPage,
          travelBookMaxPhotosPerMemoryPage,
        );
        expect(
          TravelBookPhotoPageGroup.maxPhotosPerPage,
          travelBookMaxPhotosPerMemoryPage,
        );
      },
    );
  });
}
