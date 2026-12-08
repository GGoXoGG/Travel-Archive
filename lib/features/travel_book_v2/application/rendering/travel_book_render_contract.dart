import 'package:pdf/widgets.dart' as pw;

/// Immutable PDF font contract shared by the public facade and PDF pipeline.
class TravelBookPdfFontBundle {
  final pw.Font base;
  final pw.Font bold;
  final pw.Font? extraBold;
  final pw.Font? display;
  final List<pw.Font> fallback;

  const TravelBookPdfFontBundle({
    required this.base,
    required this.bold,
    this.extraBold,
    this.display,
    this.fallback = const <pw.Font>[],
  });
}
