import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

import '../tool/generate_travel_book_polarsteps_sample_pdfs.dart' as samples;

const _outputRoot = String.fromEnvironment('TB_THEME_COMPARISON_DIR');

void main() {
  test(
    'generates identical sample books for every editorial theme',
    () async {
      for (final themeId in TravelBookThemeId.values) {
        await samples.generatePolarstepsSamplePdfs(
          baseThemeId: themeId,
          outputRoot: '$_outputRoot/${themeId.name}',
        );
      }
    },
    skip: _outputRoot.isEmpty,
    timeout: Timeout.none,
  );
}
