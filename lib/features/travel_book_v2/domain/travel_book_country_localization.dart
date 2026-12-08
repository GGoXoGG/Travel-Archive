import '../../../core/data/country_display_names.dart';
import '../../../core/utils/country_flag.dart';

class TravelBookCountryLocalization {
  const TravelBookCountryLocalization._();

  static String? resolveCountryCode(
    String? countryCode, {
    String? fallbackName,
  }) {
    final normalizedCode = countryCode?.trim().toUpperCase();
    final knownCodes = localizedCountryDisplayNames['en']?.keys;
    if (normalizedCode != null &&
        knownCodes?.contains(normalizedCode) == true) {
      return normalizedCode;
    }

    final candidate =
        (fallbackName?.trim().isNotEmpty == true ? fallbackName : countryCode)
            ?.trim()
            .toUpperCase();
    if (candidate == null || candidate.isEmpty) return null;
    for (final names in localizedCountryDisplayNames.values) {
      for (final entry in names.entries) {
        if (entry.value.trim().toUpperCase() == candidate) return entry.key;
      }
    }
    return null;
  }

  static String? flagEmoji(String? countryCode) =>
      CountryFlag.emoji(countryCode);

  static String? countryDisplayName(
    String? countryCode, {
    required String localeTag,
    String? fallbackName,
  }) {
    final normalizedCode = countryCode?.trim().toUpperCase();
    final fallback = fallbackName?.trim();
    if (normalizedCode == null || normalizedCode.isEmpty) {
      return fallback?.isNotEmpty == true ? fallback : null;
    }

    for (final languageCode in _languageFallback(localeTag)) {
      final localized =
          localizedCountryDisplayNames[languageCode]?[normalizedCode]?.trim();
      if (localized != null && localized.isNotEmpty) return localized;
    }

    if (fallback != null && fallback.isNotEmpty) return fallback;
    return normalizedCode;
  }

  static List<String> _languageFallback(String localeTag) {
    final chain = <String>[];

    void add(String code) {
      final normalized = code.trim().toLowerCase().replaceAll('_', '-');
      if (normalized.isEmpty) return;
      final languageCode = normalized.split('-').first;
      if (languageCode.isEmpty || chain.contains(languageCode)) return;
      chain.add(languageCode);
    }

    add(localeTag);
    add('en');
    return chain;
  }
}
