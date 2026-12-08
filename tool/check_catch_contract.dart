import 'dart:io';

/// Empty catch blocks erase both the failure class and the evidence needed to
/// distinguish a safe fallback from a false-success path. Fail closed in CI;
/// a catch must either return an explicit typed fallback, rethrow, or record a
/// privacy-safe diagnostic with its recovery rationale.
void main() {
  final root = Directory('lib');
  if (!root.existsSync()) {
    stderr.writeln('Catch contract check requires a lib directory.');
    exitCode = 2;
    return;
  }

  final emptyCatch = RegExp(r'catch\s*\([^)]*\)\s*\{\s*\}');
  final findings = <String>[];
  for (final entity in root.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final source = entity.readAsStringSync();
    for (final match in emptyCatch.allMatches(source)) {
      final line = '\n'.allMatches(source.substring(0, match.start)).length + 1;
      findings.add('${entity.path}:$line');
    }
  }

  if (findings.isEmpty) {
    stdout.writeln('Catch contract check passed.');
    return;
  }

  stderr.writeln('Empty production catch blocks are forbidden:');
  for (final finding in findings) {
    stderr.writeln('  $finding');
  }
  exitCode = 1;
}
