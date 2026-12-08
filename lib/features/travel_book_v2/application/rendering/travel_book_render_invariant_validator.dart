import '../../domain/travel_book_page_spec.dart';
import '../travel_book_adaptive_memory_page_validator.dart';

/// Shared fail-closed boundary used before either preview or PDF rendering.
class TravelBookRenderInvariantValidator {
  final TravelBookAdaptiveMemoryPageValidator _adaptiveMemoryPageValidator;

  const TravelBookRenderInvariantValidator({
    TravelBookAdaptiveMemoryPageValidator adaptiveMemoryPageValidator =
        const TravelBookAdaptiveMemoryPageValidator(),
  }) : _adaptiveMemoryPageValidator = adaptiveMemoryPageValidator;

  void validate(
    TravelBookPageSpec spec, {
    required String? localeTag,
    required String surface,
  }) {
    if (!_adaptiveMemoryPageValidator.isAdaptiveMemorySpec(spec)) return;
    final normalizedLocale = localeTag?.trim();
    if (normalizedLocale == null || normalizedLocale.isEmpty) {
      throw StateError(
        'Unsafe adaptive memory page rejected at $surface: '
        'adaptive_memory_locale_missing',
      );
    }
    final issues = _adaptiveMemoryPageValidator.validate(
      spec,
      localeTag: normalizedLocale,
    );
    if (issues.isNotEmpty) {
      throw StateError(
        'Unsafe adaptive memory page rejected at $surface: ${issues.join(',')}',
      );
    }
  }
}
