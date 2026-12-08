import '../domain/travel_book_page_spec.dart';

/// Immutable diagnostics emitted by the canonical Adaptive Travel Book pass.
class TravelBookGenerationWarning {
  final String code;
  final String message;

  const TravelBookGenerationWarning({
    required this.code,
    required this.message,
  });
}

/// A fully resolved page ready for persistence and rendering.
class GeneratedTravelBookPage {
  final TravelBookPageSpec spec;
  final String? memoryId;
  final bool isManual;

  const GeneratedTravelBookPage({
    required this.spec,
    this.memoryId,
    this.isManual = false,
  });
}

/// Result of the single production composition pipeline.
class TravelBookGenerationResult {
  final List<GeneratedTravelBookPage> pages;
  final List<TravelBookGenerationWarning> warnings;

  const TravelBookGenerationResult({
    required this.pages,
    this.warnings = const <TravelBookGenerationWarning>[],
  });
}
