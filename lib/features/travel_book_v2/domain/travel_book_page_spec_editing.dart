import 'travel_book_page_spec.dart';
import 'travel_book_template_schema.dart';
import 'travel_book_types.dart';

class TravelBookReplacementPhoto {
  final String photoId;
  final String localPath;
  final String? thumbnailPath;
  final int width;
  final int height;

  const TravelBookReplacementPhoto({
    required this.photoId,
    required this.localPath,
    this.thumbnailPath,
    required this.width,
    required this.height,
  });
}

TravelBookPageSpec? tryParseTravelBookPageSpec(String raw) {
  try {
    return TravelBookPageSpec.fromJsonString(raw);
  } catch (_) {
    return null;
  }
}

List<TextBlock> travelBookTextBlocks(TravelBookPageSpec spec) {
  return spec.blocks.whereType<TextBlock>().toList(growable: false);
}

List<PhotoBlock> travelBookPhotoBlocks(TravelBookPageSpec spec) {
  final photos = <PhotoBlock>[];
  for (final block in spec.blocks) {
    if (block is PhotoBlock) {
      photos.add(block);
    } else if (block is PhotoGridBlock) {
      photos.addAll(block.photos);
    }
  }
  photos.sort((a, b) => a.slot.compareTo(b.slot));
  return photos;
}

int travelBookCurrentPhotoCount(TravelBookPageSpec spec) {
  return travelBookPhotoBlocks(spec).length;
}

int travelBookPreferredPhotoSlots(
  TravelBookTemplateId templateId, {
  required int currentPhotoCount,
}) {
  return switch (templateId) {
    TravelBookTemplateId.coverHero => 1,
    TravelBookTemplateId.memoryStoryOpener => currentPhotoCount <= 0 ? 0 : 1,
    TravelBookTemplateId.memoryStoryContinuation => 0,
    TravelBookTemplateId.memoryGallery1up => 1,
    TravelBookTemplateId.memoryGallery2up => 2,
    TravelBookTemplateId.memoryGallery3up => 3,
    TravelBookTemplateId.memoryGallery4up => 4,
    TravelBookTemplateId.memoryGallery5up => 5,
    TravelBookTemplateId.memoryGallery6up => 6,
    TravelBookTemplateId.memoryFullBleed => 1,
    TravelBookTemplateId.memoryHeroCaption => 1,
    TravelBookTemplateId.memoryDuo => 2,
    TravelBookTemplateId.memoryQuad =>
      currentPhotoCount <= 2 ? 3 : currentPhotoCount.clamp(3, 6),
    _ => 0,
  };
}

List<TravelBookTemplateId> compatibleTravelBookTemplates({
  required TravelBookPageKind kind,
  required TravelBookThemeId themeId,
  required int currentPhotoCount,
}) {
  if (kind == TravelBookPageKind.memory && currentPhotoCount == 0) {
    return findCompatibleTemplates(
      kind: kind,
      themeId: themeId,
    ).map((schema) => schema.templateId).toList(growable: false);
  }

  return findCompatibleTemplates(
    kind: kind,
    themeId: themeId,
    photoCount: currentPhotoCount == 0 ? null : currentPhotoCount,
  ).map((schema) => schema.templateId).toList(growable: false);
}

TravelBookPageSpec withTravelBookTextOverride(
  TravelBookPageSpec spec, {
  required String field,
  required String value,
}) {
  return TravelBookPageSpec(
    pageKind: spec.pageKind,
    templateId: spec.templateId,
    layoutVariant: spec.layoutVariant,
    blocks: [
      for (final block in spec.blocks)
        if (block is TextBlock && block.field == field)
          TextBlock(
            field: block.field,
            generatedValue: block.generatedValue,
            userOverride: value,
            source: 'user',
          )
        else
          block,
    ],
  );
}

TravelBookPageSpec resetTravelBookTextOverride(
  TravelBookPageSpec spec, {
  required String field,
}) {
  return TravelBookPageSpec(
    pageKind: spec.pageKind,
    templateId: spec.templateId,
    layoutVariant: spec.layoutVariant,
    blocks: [
      for (final block in spec.blocks)
        if (block is TextBlock && block.field == field)
          block.resetToGenerated()
        else
          block,
    ],
  );
}

TravelBookPageSpec withTravelBookPhotoOverride(
  TravelBookPageSpec spec, {
  required int slot,
  required TravelBookReplacementPhoto photo,
}) {
  final existingPhotos = travelBookPhotoBlocks(spec);
  final bySlot = <int, PhotoBlock>{
    for (final item in existingPhotos) item.slot: item,
  };
  bySlot[slot] = PhotoBlock(
    slot: slot,
    photoId: photo.photoId,
    localPath: photo.localPath,
    thumbnailPath: photo.thumbnailPath,
    width: photo.width,
    height: photo.height,
    aspectRatio: photo.width > 0 && photo.height > 0
        ? photo.width / photo.height
        : 1.0,
    source: 'user',
  );

  final nextPhotos = bySlot.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));

  return _replacePhotoBlocks(
    spec,
    nextPhotos.map((entry) => entry.value).toList(growable: false),
  );
}

TravelBookPageSpec withTravelBookTemplate(
  TravelBookPageSpec spec, {
  required TravelBookTemplateId templateId,
}) {
  final schema = getTemplateSchema(templateId);
  if (schema.supportedKind != spec.pageKind) {
    throw StateError('Template ${templateId.name} does not match page kind.');
  }

  final photos = travelBookPhotoBlocks(spec);
  if (photos.isNotEmpty && !schema.acceptsPhotoCount(photos.length)) {
    throw StateError(
      'Template ${templateId.name} does not support ${photos.length} photo(s).',
    );
  }

  final updated = _replacePhotoBlocks(spec, photos, templateId: templateId);
  return TravelBookPageSpec(
    pageKind: updated.pageKind,
    templateId: templateId,
    layoutVariant: updated.layoutVariant,
    blocks: updated.blocks,
  );
}

TravelBookPageSpec _replacePhotoBlocks(
  TravelBookPageSpec spec,
  List<PhotoBlock> photos, {
  TravelBookTemplateId? templateId,
}) {
  final effectiveTemplateId = templateId ?? spec.templateId;
  final replacementBlocks = _buildPhotoBlocksForTemplate(
    effectiveTemplateId,
    photos,
  );

  final nextBlocks = <TravelBookBlockSpec>[];
  var inserted = false;
  var hadPhotoBlocks = false;

  for (final block in spec.blocks) {
    if (block is PhotoBlock || block is PhotoGridBlock) {
      hadPhotoBlocks = true;
      if (!inserted) {
        nextBlocks.addAll(replacementBlocks);
        inserted = true;
      }
      continue;
    }
    nextBlocks.add(block);
  }

  if (!hadPhotoBlocks && replacementBlocks.isNotEmpty) {
    final insertAt = nextBlocks.lastIndexWhere(
      (block) => block is BackgroundBlock,
    );
    nextBlocks.insertAll(insertAt + 1, replacementBlocks);
  }

  return TravelBookPageSpec(
    pageKind: spec.pageKind,
    templateId: effectiveTemplateId,
    layoutVariant: spec.layoutVariant,
    blocks: nextBlocks,
  );
}

List<TravelBookBlockSpec> _buildPhotoBlocksForTemplate(
  TravelBookTemplateId templateId,
  List<PhotoBlock> photos,
) {
  if (photos.isEmpty) return const [];

  final normalizedPhotos = [
    for (var index = 0; index < photos.length; index++)
      PhotoBlock(
        slot: index,
        photoId: photos[index].photoId,
        localPath: photos[index].localPath,
        thumbnailPath: photos[index].thumbnailPath,
        width: photos[index].width,
        height: photos[index].height,
        aspectRatio: photos[index].aspectRatio,
        source: photos[index].source,
      ),
  ];

  return switch (templateId) {
    TravelBookTemplateId.memoryGallery4up ||
    TravelBookTemplateId.memoryGallery5up ||
    TravelBookTemplateId.memoryGallery6up ||
    TravelBookTemplateId.memoryQuad => [
      PhotoGridBlock(photos: normalizedPhotos.take(6).toList(growable: false)),
    ],
    _ => normalizedPhotos,
  };
}
