class CountryFlag {
  const CountryFlag._();

  static const _regionalIndicatorOffset = 0x1F1E6 - 0x41;

  static String? emoji(String? countryCode) {
    final normalized = countryCode?.trim().toUpperCase();
    if (normalized == null || normalized.length != 2) return null;

    final codeUnits = normalized.codeUnits;
    if (codeUnits.any((unit) => unit < 0x41 || unit > 0x5A)) return null;

    return String.fromCharCodes(
      codeUnits.map((unit) => unit + _regionalIndicatorOffset),
    );
  }
}
