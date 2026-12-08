class CountrySurfaceMetadata {
  final int geonameId;
  final String name;
  final String countryCode;
  final String featureCode;
  final String? admin1Code;
  final String? admin1Name;
  final String? admin2Code;
  final String? admin2Name;

  const CountrySurfaceMetadata({
    required this.geonameId,
    required this.name,
    required this.countryCode,
    required this.featureCode,
    required this.admin1Code,
    required this.admin1Name,
    required this.admin2Code,
    required this.admin2Name,
  });

  factory CountrySurfaceMetadata.fromTsvColumns(List<String> columns) {
    if (columns.length < 8) {
      throw FormatException(
        'Expected 8 columns for country surface metadata, got ${columns.length}.',
      );
    }

    return CountrySurfaceMetadata(
      geonameId: int.parse(columns[0].trim()),
      name: columns[1].trim(),
      countryCode: columns[2].trim().toUpperCase(),
      featureCode: columns[3].trim().toUpperCase(),
      admin1Code: _nullable(columns[4]),
      admin1Name: _nullable(columns[5]),
      admin2Code: _nullable(columns[6]),
      admin2Name: _nullable(columns[7]),
    );
  }

  static String? _nullable(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
