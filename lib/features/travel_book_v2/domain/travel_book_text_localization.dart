/// Locale-aware text helpers for Travel Book display surfaces.
///
/// These helpers are intentionally small and dependency-free so PDF/render
/// code can use them without depending on Flutter localization objects.
class TravelBookTextLocalization {
  const TravelBookTextLocalization._();

  /// Uppercase text for display labels while preserving Turkish dotted/dotless I.
  ///
  /// Dart's default [String.toUpperCase] is locale-insensitive, so Turkish
  /// labels such as "Amerika Birleşik Devletleri" become
  /// "AMERIKA BIRLEŞIK DEVLETLERI". Travel Book uses prominent uppercase
  /// labels in PDF/editor surfaces, so this helper applies Turkish casing when
  /// the locale is Turkish or the source string already contains Turkish-only
  /// characters.
  static String displayUppercase(String value, {String? localeTag}) {
    final shouldUseTurkishCasing =
        _isTurkishLocale(localeTag) ||
        RegExp(r'[çğıöşüÇĞİÖŞÜ]').hasMatch(value);
    if (!shouldUseTurkishCasing) return value.toUpperCase();
    return value.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
  }

  static bool _isTurkishLocale(String? localeTag) {
    final normalized = localeTag?.toLowerCase().replaceAll('_', '-') ?? '';
    return normalized.split('-').first == 'tr';
  }
}
