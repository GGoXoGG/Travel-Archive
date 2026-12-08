import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/rendering/travel_book_page_resolver.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  test(
    'preserves text override and photo slot ordering for every renderer',
    () {
      final page = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryDuo,
        blocks: const [
          TextBlock(
            field: 'title',
            generatedValue: 'generated',
            userOverride: 'user',
          ),
          PhotoBlock(
            slot: 2,
            photoId: 'two',
            localPath: 'two.jpg',
            width: 2,
            height: 1,
            aspectRatio: 2,
          ),
          PhotoBlock(
            slot: 1,
            photoId: 'one',
            localPath: 'one.jpg',
            width: 1,
            height: 2,
            aspectRatio: .5,
          ),
          PhotoLayoutBlock(
            stageAspectRatio: 1.46,
            debugLabel: 'duo_side_by_side',
            rects: [
              PhotoLayoutRectSpec(
                slot: 0,
                left: 0.1,
                top: 0.1,
                width: 0.25,
                height: 0.73,
              ),
              PhotoLayoutRectSpec(
                slot: 1,
                left: 0.55,
                top: 0.1,
                width: 0.25,
                height: 0.73,
              ),
            ],
          ),
        ],
      );
      final resolved = const TravelBookPageResolver().resolve(
        page,
        localeTag: 'tr',
      );
      expect(resolved.localeTag, 'tr');
      expect(resolved.textByField['title']!.displayValue, 'user');
      expect(resolved.photos.map((photo) => photo.photoId), ['one', 'two']);
      expect(resolved.photoLayout?.debugLabel, 'duo_side_by_side');
    },
  );

  test('semantic resolver falls back to StoryHeader and StepMeta metadata', () {
    const page = TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryStoryOpener,
      blocks: <TravelBookBlockSpec>[
        StoryHeaderBlock(
          countryId: 'TR',
          countryName: 'Türkiye',
          title: 'Alaaddin Tepesi',
          locationLabel: 'Konya · Türkiye',
        ),
        StepMetaBlock(dateLabel: '27 Tem 2025'),
      ],
    );

    final resolved = const TravelBookPageResolver().resolve(
      page,
      localeTag: 'tr',
    );

    expect(resolved.title, 'Alaaddin Tepesi');
    expect(resolved.location, 'Konya · Türkiye');
    expect(resolved.date, '27 Tem 2025');
  });
}
