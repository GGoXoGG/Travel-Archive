import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/features/home/application/home_travel_book_preview_selector.dart';

void main() {
  final pages = [
    _page(id: 'cover', number: 0, kind: 'cover'),
    _page(id: 'summary', number: 1, kind: 'summary'),
    _page(id: 'memory', number: 2, kind: 'memory'),
    _page(id: 'back', number: 3, kind: 'back'),
  ];

  test('home prefers an interior page over a title-only cover', () {
    final selection = selectHomeTravelBookPage(
      projectId: 'istanbul',
      pages: pages,
      refreshSeed: 400,
    );

    expect(selection.page?.pageKind, isNot(anyOf('cover', 'back')));
    expect(selection.isCover, isFalse);
  });

  test('selects only a meaningful interior page per refresh', () {
    for (final seed in [1, 2, 3, 41, 400, 9001]) {
      final selection = selectHomeTravelBookPage(
        projectId: 'istanbul',
        pages: pages,
        refreshSeed: seed,
      );

      expect(selection.isCover, isFalse);
      expect(selection.page?.pageKind, isNot(anyOf('cover', 'back')));
    }
  });

  test(
    'a refresh advances to a different inside page when one is available',
    () {
      final first = selectHomeTravelBookPage(
        projectId: 'istanbul',
        pages: pages,
        refreshSeed: 88,
      );
      final refreshed = selectHomeTravelBookPage(
        projectId: 'istanbul',
        pages: pages,
        refreshSeed: 89,
      );

      expect(refreshed.page?.id, isNot(first.page?.id));
    },
  );

  test('falls back to the cover before inside pages exist', () {
    final selection = selectHomeTravelBookPage(
      projectId: 'new-book',
      pages: [_page(id: 'cover', number: 0, kind: 'cover')],
      refreshSeed: 9,
    );

    expect(selection.page?.id, 'cover');
    expect(selection.isCover, isTrue);
  });

  test(
    'landscape selects ordered adjacent pages without wrapping at the end',
    () {
      final unordered = [
        _page(id: 'third', number: 3, kind: 'memory'),
        _page(id: 'back', number: 4, kind: 'back'),
        _page(id: 'first', number: 1, kind: 'memory'),
        _page(id: 'cover', number: 0, kind: 'cover'),
        _page(id: 'second', number: 2, kind: 'memory'),
      ];
      final selectedStarts = <int>{};
      for (var seed = 0; seed < 20; seed++) {
        final selection = selectHomeTravelBookPage(
          projectId: 'book',
          pages: unordered,
          refreshSeed: seed,
          preferSpread: true,
        );
        expect(
          selection.secondPage!.pageNumber,
          selection.page!.pageNumber + 1,
        );
        selectedStarts.add(selection.page!.pageNumber);
      }
      expect(selectedStarts, {1, 2});
    },
  );

  test('incomplete books do not pretend nonadjacent pages are a spread', () {
    for (var seed = 0; seed < 4; seed++) {
      final selection = selectHomeTravelBookPage(
        projectId: 'book',
        pages: [
          _page(id: 'first', number: 1, kind: 'memory'),
          _page(id: 'third', number: 3, kind: 'memory'),
        ],
        refreshSeed: seed,
        preferSpread: true,
      );
      expect(selection.page, isNotNull);
      expect(selection.secondPage, isNull);
    }
  });
}

TravelBookPage _page({
  required String id,
  required int number,
  required String kind,
}) {
  return TravelBookPage(
    id: id,
    projectId: 'book',
    pageNumber: number,
    pageKind: kind,
    templateId: kind == 'cover' ? 'coverHero' : 'memoryStoryOpener',
    isManual: false,
    specJson: '{}',
    createdAt: 0,
    updatedAt: 0,
  );
}
