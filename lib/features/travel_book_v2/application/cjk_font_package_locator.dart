import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract interface class CjkFontPackageLocator {
  Future<Uint8List> load(String languageCode);
}

/// Resolves the platform-hosted font pack for a CJK locale.
///
/// Store builds use Play Asset Delivery on Android and on-demand resources on
/// iOS. Standalone Android builds include the fonts in the app package.
/// Each platform returns a path once the requested font is available locally.
final class PlatformCjkFontPackageLocator implements CjkFontPackageLocator {
  static const _channel = MethodChannel('com.travelarchive.app/cjk_fonts');

  const PlatformCjkFontPackageLocator();

  @override
  Future<Uint8List> load(String languageCode) async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      throw UnsupportedError(
        'Platform CJK PDF fonts are supported only on Android and iOS.',
      );
    }
    final path = await _channel.invokeMethod<String>('getCjkFontPath', {
      'locale': languageCode,
    });
    if (path == null || path.trim().isEmpty) {
      throw StateError('The CJK PDF font package returned no local path.');
    }
    final file = File(path);
    if (!await file.exists()) {
      throw StateError('The platform CJK PDF font is unavailable.');
    }
    return file.readAsBytes();
  }
}
