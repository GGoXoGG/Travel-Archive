import 'diagnostic_file_writer_contract.dart';
import 'diagnostic_file_writer_stub.dart'
    if (dart.library.io) 'diagnostic_file_writer_io.dart'
    as implementation;

export 'diagnostic_file_writer_contract.dart';

DiagnosticFileWriter createDiagnosticFileWriter(String path) =>
    implementation.createDiagnosticFileWriter(path);
