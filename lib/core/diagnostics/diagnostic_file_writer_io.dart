import 'dart:io';

import 'diagnostic_file_writer_contract.dart';

DiagnosticFileWriter createDiagnosticFileWriter(String path) {
  final file = File(path);
  return (String line, int maxFileBytes) async {
    await file.parent.create(recursive: true);
    if (await file.exists() && await file.length() > maxFileBytes) {
      final rotated = File('${file.path}.previous');
      if (await rotated.exists()) await rotated.delete();
      await file.rename(rotated.path);
    }
    await file.writeAsString(line, mode: FileMode.append, flush: true);
  };
}
