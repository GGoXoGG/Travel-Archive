import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

typedef StorageProcessRunner =
    Future<ProcessResult> Function(String executable, List<String> arguments);
typedef NativeStorageReader = Future<int?> Function();

/// Cross-platform free-space probe shared by backup and offline downloads.
///
/// Mobile platforms use the existing native method-channel implementation;
/// desktop platforms use bounded, platform-appropriate system probes. A null
/// result means capacity could not be established safely and callers must fail
/// closed rather than guessing.
class DeviceStorageSpaceProbe {
  DeviceStorageSpaceProbe({
    String? operatingSystem,
    StorageProcessRunner? processRunner,
    NativeStorageReader? nativeReader,
  }) : _operatingSystem = operatingSystem ?? Platform.operatingSystem,
       _processRunner =
           processRunner ??
           ((executable, arguments) => Process.run(executable, arguments)),
       _nativeReader = nativeReader ?? _readNativeAvailableBytes;

  static const MethodChannel _channel = MethodChannel(
    'com.travelarchive.app/offline_storage',
  );

  final String _operatingSystem;
  final StorageProcessRunner _processRunner;
  final NativeStorageReader _nativeReader;

  Future<int?> availableBytes(Directory directory) async {
    try {
      final operation = switch (_operatingSystem) {
        'android' || 'ios' => _nativeReader(),
        'windows' => _windowsAvailableBytes(directory),
        'linux' || 'macos' || 'freebsd' => _posixAvailableBytes(directory),
        _ => Future<int?>.value(),
      };
      final value = await operation.timeout(const Duration(seconds: 3));
      return value != null && value >= 0 ? value : null;
    } catch (_) {
      return null;
    }
  }

  static Future<int?> _readNativeAvailableBytes() async {
    try {
      return await _channel.invokeMethod<int>('availableBytes');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<int?> _posixAvailableBytes(Directory directory) async {
    final result = await _processRunner('df', <String>[
      '-Pk',
      directory.absolute.path,
    ]);
    if (result.exitCode != 0) return null;
    return parsePosixDf(result.stdout.toString());
  }

  Future<int?> _windowsAvailableBytes(Directory directory) async {
    final absolute = p.windows.absolute(directory.path);
    final root = p.windows.rootPrefix(absolute);
    if (root.isEmpty) return null;
    final escapedRoot = root.replaceAll("'", "''");
    final result = await _processRunner('powershell', <String>[
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      "[Console]::Write([Int64]([System.IO.DriveInfo]::new('$escapedRoot')).AvailableFreeSpace)",
    ]);
    if (result.exitCode != 0) return null;
    return int.tryParse(result.stdout.toString().trim());
  }

  static int? parsePosixDf(String output) {
    final lines = output
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
    if (lines.length < 2) return null;
    final fields = lines.last.split(RegExp(r'\s+'));
    if (fields.length < 4) return null;
    final availableBlocks = int.tryParse(fields[3]);
    return availableBlocks == null ? null : availableBlocks * 1024;
  }
}
