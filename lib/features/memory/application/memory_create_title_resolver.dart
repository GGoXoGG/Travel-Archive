/// Resolves the title persisted for a newly created memory.
///
/// The composer deliberately stays visually empty. A place-derived title is
/// applied only when the person commits without typing one.
String resolveMemoryCreateTitle({
  String? enteredTitle,
  String? poiName,
  String? placeName,
  String? snapshotName,
  required String fallbackTitle,
}) {
  final candidates = <String?>[
    enteredTitle,
    poiName,
    placeName,
    snapshotName,
    fallbackTitle,
  ];
  for (final candidate in candidates) {
    final normalized = candidate?.trim() ?? '';
    if (normalized.isNotEmpty) return normalized;
  }
  throw ArgumentError.value(
    fallbackTitle,
    'fallbackTitle',
    'A localized fallback title must not be blank.',
  );
}
