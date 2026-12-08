import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/rendering/travel_book_page_resolver.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  test(
    'memory surface policy survives page-spec round trip and is resolved',
    () {
      const spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryHeroCaption,
        blocks: <TravelBookBlockSpec>[
          StoryHeaderBlock(title: 'Meclis Parkı', countryId: 'TR'),
          MemorySurfacePolicyBlock(showMetadata: false),
        ],
      );

      final decoded = TravelBookPageSpec.fromJsonString(spec.toJsonString());
      expect(decoded, spec);

      final data = const TravelBookPageResolver().resolve(
        decoded,
        localeTag: 'tr',
      );
      expect(data.showMemoryMetadata, isFalse);
      expect(data.storyHeader?.title, 'Meclis Parkı');
    },
  );

  test(
    'bounded metadata scale round-trips exactly and reaches the render resolver',
    () {
      const spec = TravelBookPageSpec(
        pageKind: TravelBookPageKind.memory,
        templateId: TravelBookTemplateId.memoryStoryOpener,
        blocks: <TravelBookBlockSpec>[
          TextBlock(field: 'title', generatedValue: 'Uzun Anı Başlığı'),
          StoryHeaderBlock(title: 'Uzun Anı Başlığı', countryId: 'TR'),
          MemorySurfacePolicyBlock(metadataScale: 0.76),
        ],
      );

      final encoded = spec.toJsonString();
      final decoded = TravelBookPageSpec.fromJsonString(encoded);
      expect(decoded, spec);
      final data = const TravelBookPageResolver().resolve(
        decoded,
        localeTag: 'tr',
      );
      expect(data.showMemoryMetadata, isTrue);
      expect(data.memoryMetadataScale, 0.76);
    },
  );

  test('legacy pages without a policy keep visible metadata by default', () {
    const spec = TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryHeroCaption,
      blocks: <TravelBookBlockSpec>[
        TextBlock(field: 'title', generatedValue: 'Anı'),
        StoryHeaderBlock(title: 'Anı'),
      ],
    );

    final data = const TravelBookPageResolver().resolve(spec, localeTag: 'tr');
    expect(data.showMemoryMetadata, isTrue);
  });
}
