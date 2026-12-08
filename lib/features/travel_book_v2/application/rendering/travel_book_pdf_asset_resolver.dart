import 'dart:io';
import 'dart:ui' as ui;

import 'package:pdf/widgets.dart' as pw;

/// Owns export-time source reads without changing encoded image data.
///
/// The caller supplies the already-resolved path so the original-first photo
/// policy remains owned by [TravelBookPhotoResolver]. Failures deliberately
/// resolve to null, retaining the existing template-level fallback behaviour.
class TravelBookPdfAssetResolver {
  const TravelBookPdfAssetResolver();

  Future<pw.MemoryImage?> loadPdfImage(String? path) async {
    if (path == null) return null;
    final file = File(path);
    if (!await file.exists()) return null;
    try {
      // Passing the original JPEG/PNG through avoids both a quality-changing
      // transcode and the large decoded/encoded image copies it creates.
      return pw.MemoryImage(await file.readAsBytes());
    } catch (_) {
      return null;
    }
  }

  Future<ui.Image?> loadUiImage(String? path) async {
    if (path == null) return null;
    final file = File(path);
    if (!await file.exists()) return null;
    ui.Codec? codec;
    try {
      final bytes = await file.readAsBytes();
      codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (_) {
      return null;
    } finally {
      codec?.dispose();
    }
  }
}
