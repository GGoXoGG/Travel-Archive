enum CountrySurfaceOverrideAction {
  forceSurface,
  forceSearchOnly,
  forceHidden,
  scoreAdjust,
}

class CountrySurfaceOverride {
  final String countryCode;
  final int geonameId;
  final CountrySurfaceOverrideAction action;
  final double scoreDelta;
  final String note;

  const CountrySurfaceOverride({
    required this.countryCode,
    required this.geonameId,
    required this.action,
    required this.scoreDelta,
    required this.note,
  });

  factory CountrySurfaceOverride.fromTsvColumns(List<String> columns) {
    if (columns.length < 5) {
      throw FormatException(
        'Expected 5 columns for country surface override, got ${columns.length}.',
      );
    }

    return CountrySurfaceOverride(
      countryCode: columns[0].trim().toUpperCase(),
      geonameId: int.parse(columns[1].trim()),
      action: _parseAction(columns[2].trim()),
      scoreDelta: double.parse(columns[3].trim()),
      note: columns[4].trim(),
    );
  }

  static CountrySurfaceOverrideAction _parseAction(String value) {
    return switch (value.trim().toLowerCase()) {
      'force_surface' => CountrySurfaceOverrideAction.forceSurface,
      'force_search_only' => CountrySurfaceOverrideAction.forceSearchOnly,
      'force_hidden' => CountrySurfaceOverrideAction.forceHidden,
      'score_adjust' => CountrySurfaceOverrideAction.scoreAdjust,
      _ => throw FormatException(
        'Unknown country surface override action: $value',
      ),
    };
  }
}
