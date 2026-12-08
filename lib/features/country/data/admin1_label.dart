class Admin1Label {
  final String countryCode;
  final String admin1Code;
  final String officialName;
  final String asciiName;
  final String source;
  final int? admin1GeonameId;

  const Admin1Label({
    required this.countryCode,
    required this.admin1Code,
    required this.officialName,
    required this.asciiName,
    required this.source,
    required this.admin1GeonameId,
  });

  String get displayName {
    final trimmed = officialName.trim();
    final lower = trimmed.toLowerCase();
    if (lower.endsWith(' province')) {
      return trimmed.substring(0, trimmed.length - ' Province'.length).trim();
    }
    return trimmed;
  }

  factory Admin1Label.fromTsvColumns(List<String> columns) {
    if (columns.length < 6) {
      throw FormatException(
        'Expected 6 columns for admin1 label, got ${columns.length}.',
      );
    }

    return Admin1Label(
      countryCode: columns[0].trim().toUpperCase(),
      admin1Code: columns[1].trim(),
      officialName: columns[2].trim(),
      asciiName: columns[3].trim(),
      source: columns[4].trim(),
      admin1GeonameId: int.tryParse(columns[5].trim()),
    );
  }
}
