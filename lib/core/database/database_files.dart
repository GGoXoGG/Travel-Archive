import 'dart:io';
import 'package:path/path.dart' as p;

abstract final class AppDatabaseFiles {
  static const databaseName = 'memory_map_user_v1';
  static const sqliteFileName = '$databaseName.sqlite';
  static const backupEntryName = 'memory_map_user_v1.sqlite';
  static String sqlitePath(Directory d) => p.join(d.path, sqliteFileName);
  static Future<File> resolveExistingOrPreferred(Directory d) async =>
      File(sqlitePath(d));
}
