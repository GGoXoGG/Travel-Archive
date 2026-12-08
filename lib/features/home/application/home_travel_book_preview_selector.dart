import '../../../core/database/app_database.dart';

/// The Home module deliberately distinguishes a first encounter with a book
/// from a return visit. A new book presents its cover; a previously opened
/// book gets an interior-page surprise that changes on an explicit refresh.
enum HomeTravelBookPreviewMode { cover, randomInterior }

class HomeTravelBookPageSelection {
  final TravelBookPage? page;

  /// The next consecutive interior page, used for landscape spread previews.
  final TravelBookPage? secondPage;
  final HomeTravelBookPreviewMode mode;

  const HomeTravelBookPageSelection({
    required this.page,
    this.secondPage,
    required this.mode,
  });

  bool get isCover => mode == HomeTravelBookPreviewMode.cover;
}

HomeTravelBookPageSelection selectHomeTravelBookPage({
  required String projectId,
  required List<TravelBookPage> pages,
  required int refreshSeed,
  bool preferSpread = false,
}) {
  final cover = pages.where((page) => page.pageKind == 'cover').firstOrNull;

  // Home is a living preview of the book, so always prefer a meaningful
  // inside page. Cover and back pages are excluded because they often contain
  // only the title; the cover remains the honest fallback while generation is
  // incomplete and no interior page exists yet.
  final interiors =
      pages
          .where((page) => page.pageKind != 'cover' && page.pageKind != 'back')
          .toList(growable: false)
        ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
  if (interiors.isEmpty) {
    return HomeTravelBookPageSelection(
      page: cover ?? pages.firstOrNull,
      mode: HomeTravelBookPreviewMode.cover,
    );
  }

  // The initial seed is randomised by Home. Advancing it on every explicit
  // refresh walks the available interiors without changing during unrelated
  // rebuilds.
  if (preferSpread) {
    final starts = <int>[
      for (var i = 0; i + 1 < interiors.length; i++)
        if (interiors[i + 1].pageNumber == interiors[i].pageNumber + 1) i,
    ];
    if (starts.isNotEmpty) {
      final index =
          starts[(_stablePositiveHash(projectId) + refreshSeed) %
              starts.length];
      return HomeTravelBookPageSelection(
        page: interiors[index],
        secondPage: interiors[index + 1],
        mode: HomeTravelBookPreviewMode.randomInterior,
      );
    }
  }
  final index =
      (_stablePositiveHash(projectId) + refreshSeed) % interiors.length;
  // Pick the next consecutive interior page for landscape spread previews.
  final nextIndex = index + 1;
  final second =
      nextIndex < interiors.length &&
          interiors[nextIndex].pageNumber == interiors[index].pageNumber + 1
      ? interiors[nextIndex]
      : null;
  return HomeTravelBookPageSelection(
    page: interiors[index],
    secondPage: second,
    mode: HomeTravelBookPreviewMode.randomInterior,
  );
}

int _stablePositiveHash(String value) {
  var hash = 0;
  for (final unit in value.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return hash;
}

extension on Iterable<TravelBookPage> {
  TravelBookPage? get firstOrNull {
    final iterator = this.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }
}
