import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/app_colors.dart';

double _contrastRatio(Object foreground, Object background) {
  final fg = foreground as dynamic;
  final bg = background as dynamic;
  final a = fg.computeLuminance() as double;
  final b = bg.computeLuminance() as double;
  final lighter = a > b ? a : b;
  final darker = a > b ? b : a;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Patch 7 kritik kontrast çiftleri', () {
    test('açık tema metin ve kontrol çiftleri WCAG eşiğini karşılar', () {
      final tokens = AppColorTokens.light;
      expect(
        _contrastRatio(tokens.textPrimary, tokens.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(tokens.textSecondary, tokens.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(tokens.textMuted, tokens.appBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(
          tokens.primaryActionForeground,
          tokens.primaryActionDark,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(tokens.outlineStrong, tokens.surface),
        greaterThanOrEqualTo(3.0),
      );
      expect(
        _contrastRatio(tokens.error, tokens.surface),
        greaterThanOrEqualTo(3.0),
      );
    });

    test('koyu tema metin ve kontrol çiftleri WCAG eşiğini karşılar', () {
      final tokens = AppColorTokens.dark;
      expect(
        _contrastRatio(tokens.textPrimary, tokens.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(tokens.textSecondary, tokens.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(tokens.textMuted, tokens.appBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(
          tokens.primaryActionForeground,
          tokens.primaryActionDark,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(tokens.outlineStrong, tokens.surface),
        greaterThanOrEqualTo(3.0),
      );
      expect(
        _contrastRatio(tokens.error, tokens.surface),
        greaterThanOrEqualTo(3.0),
      );
    });
  });
}
