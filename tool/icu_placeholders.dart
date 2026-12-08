/// Extracts argument names from the ICU subset used by Flutter gen-l10n.
/// Branch bodies are messages, so `one {memory}` contains literal text while
/// `other {{count} memories}` contains a nested argument. Escaping is disabled
/// by this project's l10n.yaml; gen-l10n remains the syntax validator.
Set<String> icuPlaceholders(String message) {
  final names = <String>{};

  int closingBrace(int start, int limit) {
    var depth = 1;
    for (var i = start + 1; i < limit; i++) {
      if (message[i] == '{') depth++;
      if (message[i] == '}' && --depth == 0) return i;
    }
    throw const FormatException('Unbalanced ICU argument');
  }

  void visitMessage(int start, int end) {
    for (var i = start; i < end; i++) {
      if (message[i] != '{') continue;
      final close = closingBrace(i, end);
      final header = RegExp(
        r'^\s*([A-Za-z][A-Za-z0-9_]*)\s*([,}])',
      ).firstMatch(message.substring(i + 1, close + 1));
      if (header == null) throw const FormatException('Invalid ICU argument');
      names.add(header.group(1)!);
      if (header.group(2) == ',') {
        final contentStart = i + 1 + header.end;
        final kind = RegExp(
          r'^\s*(plural|select|selectordinal)\s*,',
        ).firstMatch(message.substring(contentStart, close));
        if (kind != null) {
          for (var branch = contentStart + kind.end; branch < close; branch++) {
            if (message[branch] != '{') continue;
            final branchEnd = closingBrace(branch, close);
            visitMessage(branch + 1, branchEnd);
            branch = branchEnd;
          }
        }
      }
      i = close;
    }
  }

  visitMessage(0, message.length);
  return names;
}
