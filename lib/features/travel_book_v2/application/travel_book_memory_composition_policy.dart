import '../domain/travel_book_types.dart';

/// Product-level guardrails for adaptive Memory pages.
///
/// Keep these rules in one place so automatic composition, editor option
/// discovery and validation cannot drift apart. A measured narrative may share
/// a page with one or two archival photos when the exact metadata/body budget
/// proves that it fits. Three-to-six-photo pages remain deliberately photo-led so
/// the engine never turns prose into an unreadable strip merely to save a page.
abstract final class TravelBookMemoryCompositionPolicy {
  static const int maxPhotosPerPage = travelBookMaxPhotosPerMemoryPage;
  static const int maxNarrativePhotosPerPage = 2;

  /// Short-side threshold used only for diagnostics/automatic ranking. A user
  /// selected photo is never removed merely because it falls below this value.
  static const int lowResolutionWarningShortSidePx = 720;

  static bool canShareNarrativeWithPhotoCount(int photoCount) =>
      photoCount >= 1 && photoCount <= maxNarrativePhotosPerPage;
}
