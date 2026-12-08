import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_render_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  testWidgets('public facade keeps preview and PDF API callable', (
    tester,
  ) async {
    const service = TravelBookRenderService();
    final spec = TravelBookPageSpec(
      pageKind: TravelBookPageKind.cover,
      templateId: TravelBookTemplateId.coverHero,
      blocks: [
        const TextBlock(field: 'title', generatedValue: 'Facade contract'),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: service.buildPreviewBody(spec: spec, theme: minimalTheme),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(TravelBookRenderService.closingEditorialDecorationAsset, isNotEmpty);
  });
}
