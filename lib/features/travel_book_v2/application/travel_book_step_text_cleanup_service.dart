class TravelBookStepTextCleanupService {
  const TravelBookStepTextCleanupService();

  String? clean(String? rawText) {
    if (rawText == null) return null;
    var value = rawText.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
    if (value.isEmpty) return null;

    // Remove emoji and unsupported pictographic glyphs that commonly turn into
    // tofu in print fonts, while leaving ordinary punctuation intact.
    value = value.replaceAll(
      RegExp(r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}]', unicode: true),
      '',
    );
    value = value
        .replaceAll('\u00A0', ' ')
        .replaceAll('\t', ' ')
        .replaceAll(RegExp(r'[ ]{2,}'), ' ');

    final paragraphs = value
        .split(RegExp(r'\n\s*\n'))
        .map(
          (paragraph) => paragraph.replaceAll(RegExp(r'\s*\n\s*'), ' ').trim(),
        )
        .where((paragraph) => paragraph.isNotEmpty)
        .toList(growable: false);

    if (paragraphs.isEmpty) return null;
    return paragraphs.join('\n\n');
  }
}
