import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_memory_composition_policy.dart';
import 'travel_book_memory_layout_solver.dart';
import 'travel_book_narrative_layout_service.dart';
import 'travel_book_resolved_photo_layout_validator.dart';

/// Final, renderer-independent safety gate for one Adaptive V4 Memory page.
///
/// Composition already validates the pages it creates. This validator exists
/// as a second boundary for persisted/user overrides that can be merged after
/// composition. Those overrides must never bypass no-crop geometry or measured
/// typography and reach preview/PDF as an invalid physical page.
class TravelBookAdaptiveMemoryPageValidator {
  final TravelBookNarrativeLayoutService _narrativeLayout;
  final TravelBookResolvedPhotoLayoutValidator _photoLayoutValidator;

  const TravelBookAdaptiveMemoryPageValidator({
    TravelBookNarrativeLayoutService narrativeLayout =
        const TravelBookNarrativeLayoutService(),
    TravelBookResolvedPhotoLayoutValidator photoLayoutValidator =
        const TravelBookResolvedPhotoLayoutValidator(),
  }) : _narrativeLayout = narrativeLayout,
       _photoLayoutValidator = photoLayoutValidator;

  static const Set<TravelBookTemplateId> adaptiveTemplates =
      <TravelBookTemplateId>{
        TravelBookTemplateId.memoryStoryOpener,
        TravelBookTemplateId.memoryStoryContinuation,
        TravelBookTemplateId.memoryHeroCaption,
        TravelBookTemplateId.memoryDuo,
        TravelBookTemplateId.memoryTrio,
        TravelBookTemplateId.memoryQuad,
      };

  bool isAdaptiveMemorySpec(TravelBookPageSpec spec) =>
      spec.pageKind == TravelBookPageKind.memory &&
      adaptiveTemplates.contains(spec.templateId);

  /// Returns stable diagnostic keys. An empty list means the page is safe for
  /// canonical preview/PDF rendering.
  List<String> validate(TravelBookPageSpec spec, {required String localeTag}) {
    final issues = <String>[];
    if (spec.pageKind != TravelBookPageKind.memory) return issues;
    if (!adaptiveTemplates.contains(spec.templateId)) {
      return <String>[
        'unsupported_adaptive_memory_template:${spec.templateId.name}',
      ];
    }

    final textByField = <String, TextBlock>{};
    final textFieldCounts = <String, int>{};
    final photos = <PhotoBlock>[];
    final photoIds = <String>{};
    final photoSlots = <int>{};
    PhotoLayoutBlock? photoLayout;
    StoryHeaderBlock? storyHeader;
    MemorySurfacePolicyBlock? surfacePolicy;
    StepMetaBlock? stepMeta;
    var storyHeaderCount = 0;
    var surfacePolicyCount = 0;
    var stepMetaCount = 0;

    for (final block in spec.blocks) {
      switch (block) {
        case TextBlock():
          textFieldCounts.update(
            block.field,
            (value) => value + 1,
            ifAbsent: () => 1,
          );
          textByField.putIfAbsent(block.field, () => block);
        case PhotoBlock():
          photos.add(block);
        case PhotoGridBlock():
          photos.addAll(block.photos);
        case PhotoLayoutBlock():
          if (photoLayout != null) issues.add('duplicate_photo_layout');
          photoLayout ??= block;
        case StoryHeaderBlock():
          storyHeaderCount += 1;
          storyHeader ??= block;
        case MemorySurfacePolicyBlock():
          surfacePolicyCount += 1;
          surfacePolicy ??= block;
        case StepMetaBlock():
          stepMetaCount += 1;
          stepMeta ??= block;
        default:
          break;
      }
    }

    for (final field in const <String>{
      'title',
      'locationLabel',
      'date',
      'note',
    }) {
      final count = textFieldCounts[field] ?? 0;
      if (count > 1) issues.add('duplicate_text_field:$field:$count');
    }
    if (storyHeaderCount != 1) {
      issues.add('story_header_count:$storyHeaderCount');
    }
    if (storyHeader != null && storyHeader.title.trim().isEmpty) {
      issues.add('empty_story_header_title');
    }
    if (surfacePolicyCount > 1) {
      issues.add('memory_surface_policy_count:$surfacePolicyCount');
    }
    if (stepMetaCount > 1) issues.add('step_meta_count:$stepMetaCount');

    for (final photo in photos) {
      if (!photoIds.add(photo.photoId)) {
        issues.add('duplicate_photo_id:${photo.photoId}');
      }
      if (!photoSlots.add(photo.slot)) {
        issues.add('duplicate_photo_slot:${photo.slot}');
      }
      if (photo.localPath.trim().isEmpty) {
        issues.add('photo_missing_path:${photo.photoId}');
      }
      if (photo.width <= 0 || photo.height <= 0) {
        issues.add('photo_invalid_dimensions:${photo.photoId}');
      }
      if (!photo.aspectRatio.isFinite || photo.aspectRatio <= 0) {
        issues.add('photo_invalid_aspect_ratio:${photo.photoId}');
      }
    }

    final photoCount = photos.length;
    final showMetadata = surfacePolicy?.showMetadata ?? true;
    final visibleTitle = _firstNonEmpty(
      textByField['title']?.displayValue,
      storyHeader?.title,
    );
    if (visibleTitle.isEmpty) {
      // Every adaptive memory page keeps a semantic identity even when its
      // visible metadata is intentionally suppressed on a continuation. This
      // prevents persisted/legacy JSON from silently rendering an anonymous
      // memory surface and falling back to generic UI copy such as "Memory".
      issues.add('missing_memory_semantic_title');
    }
    final metadataScale = surfacePolicy?.metadataScale ?? 1.0;
    if (!metadataScale.isFinite || metadataScale <= 0 || metadataScale > 1.0) {
      issues.add('invalid_metadata_scale:$metadataScale');
    }
    final storyScaleSurface =
        spec.templateId == TravelBookTemplateId.memoryStoryOpener ||
        spec.templateId == TravelBookTemplateId.memoryStoryContinuation;
    if (!storyScaleSurface && (metadataScale - 1.0).abs() > 0.000001) {
      issues.add('metadata_scale_on_non_story_surface');
    }
    if (storyScaleSurface && metadataScale < 0.66 - 0.000001) {
      issues.add('metadata_scale_below_readability_floor:$metadataScale');
    }
    if (!showMetadata) {
      final isNarrativeContinuation =
          spec.templateId == TravelBookTemplateId.memoryStoryContinuation;
      // Hidden visible metadata is valid on two continuation families:
      // photo-led continuations and prose-only story continuations. The latter
      // intentionally preserves semantic identity only in StoryHeaderBlock.
      if (photoCount == 0 && !isNarrativeContinuation) {
        issues.add('hidden_metadata_surface_without_photo');
      }
      if (stepMeta != null) issues.add('hidden_metadata_surface_has_step_meta');
      for (final field in const <String>{'title', 'locationLabel', 'date'}) {
        if (textByField[field]?.displayValue.trim().isNotEmpty == true) {
          issues.add('hidden_metadata_surface_has_text:$field');
        }
      }
    }
    if (photoCount > TravelBookMemoryCompositionPolicy.maxPhotosPerPage) {
      issues.add('too_many_photos:$photoCount');
    }

    final note = textByField['note']?.displayValue.trim() ?? '';
    if (spec.templateId == TravelBookTemplateId.memoryStoryContinuation) {
      if (photoCount != 0) issues.add('continuation_contains_photo');
      if (note.isEmpty) issues.add('empty_story_continuation');
    }
    if (spec.templateId == TravelBookTemplateId.memoryStoryOpener &&
        photoCount > 1) {
      issues.add('story_opener_has_multiple_photos:$photoCount');
    }

    final narrativeSlot = _narrativeSlot(
      spec.templateId,
      photoCount,
      layoutVariant: spec.layoutVariant,
    );
    if (narrativeSlot == null) {
      if (note.isNotEmpty) issues.add('narrative_on_unsupported_template');
    } else {
      final sortedPhotos = List<PhotoBlock>.from(photos)
        ..sort((a, b) => a.slot.compareTo(b.slot));
      final firstPhoto = sortedPhotos.isEmpty ? null : sortedPhotos.first;
      final countryName = storyHeader?.countryName?.trim();
      final context = TravelBookNarrativeContext(
        title: _firstNonEmpty(
          textByField['title']?.displayValue,
          storyHeader?.title,
        ),
        locationLabel: _nullableNonEmpty(
          _firstNonEmpty(
            textByField['locationLabel']?.displayValue,
            storyHeader?.locationLabel,
          ),
        ),
        dateLabel: _nullableNonEmpty(
          _firstNonEmpty(
            textByField['date']?.displayValue,
            stepMeta?.dateLabel,
          ),
        ),
        countryLabel: _nullableNonEmpty(countryName ?? ''),
        hasCountryLabel:
            storyHeader?.countryId?.trim().isNotEmpty == true ||
            countryName?.isNotEmpty == true,
        hasSupplementalMetadata:
            stepMeta?.tripDayLabel?.trim().isNotEmpty == true ||
            stepMeta?.temperatureLabel?.trim().isNotEmpty == true ||
            stepMeta?.rating != null,
        tripDayLabel: stepMeta?.tripDayLabel,
        temperatureLabel: stepMeta?.temperatureLabel,
        weatherIconKey: stepMeta?.weatherIconKey,
        rating: stepMeta?.rating,
        photoAspectRatio:
            narrativeSlot == TravelBookNarrativeSlot.storyWithPhoto
            ? firstPhoto?.aspectRatio
            : null,
      );

      if (showMetadata &&
          !_narrativeLayout.metadataFits(
            slot: narrativeSlot,
            localeTag: localeTag,
            context: context,
            metadataScale: metadataScale,
          )) {
        issues.add('metadata_overflow:${narrativeSlot.name}');
      }
      if (note.isNotEmpty &&
          !TravelBookMemoryCompositionPolicy.canShareNarrativeWithPhotoCount(
            photoCount,
          ) &&
          spec.templateId != TravelBookTemplateId.memoryStoryOpener &&
          spec.templateId != TravelBookTemplateId.memoryStoryContinuation) {
        issues.add('narrative_on_photo_dense_surface');
      } else if (note.isNotEmpty &&
          !_narrativeLayout.fits(
            note,
            slot: narrativeSlot,
            localeTag: localeTag,
            context: context,
            metadataScale: metadataScale,
          )) {
        issues.add('narrative_overflow:${narrativeSlot.name}');
      }
    }

    final requiresResolvedPhotoLayout =
        photoCount > 0 &&
        spec.templateId != TravelBookTemplateId.memoryStoryOpener;
    if (requiresResolvedPhotoLayout) {
      final validation = _photoLayoutValidator.validate(
        layout: photoLayout,
        photos: photos,
      );
      if (photoLayout?.solverVersion !=
          TravelBookMemoryLayoutSolver.currentSolverVersion) {
        issues.add(
          'stale_photo_layout_version:${photoLayout?.solverVersion ?? 0}',
        );
      }
      if (photoLayout?.planId?.trim().isNotEmpty != true) {
        issues.add('missing_photo_layout_plan_id');
      }
      for (final issue in validation.issues) {
        issues.add('photo_layout:${issue.diagnosticKey}');
      }
    } else if (photoLayout != null) {
      // Story-with-photo geometry is intentionally resolved by the shared
      // story geometry service, not by a grid PhotoLayoutBlock.
      issues.add('unexpected_photo_layout');
    }

    return List<String>.unmodifiable(issues);
  }

  TravelBookNarrativeSlot? _narrativeSlot(
    TravelBookTemplateId templateId,
    int photoCount, {
    TravelBookLayoutVariant? layoutVariant,
  }) {
    return switch (templateId) {
      TravelBookTemplateId.memoryStoryOpener =>
        photoCount == 0
            ? TravelBookNarrativeSlot.storyTextOnly
            : TravelBookNarrativeSlot.storyWithPhoto,
      TravelBookTemplateId.memoryStoryContinuation =>
        TravelBookNarrativeSlot.continuation,
      TravelBookTemplateId.memoryHeroCaption =>
        layoutVariant == TravelBookLayoutVariant.heroCaptionStory
            ? TravelBookNarrativeSlot.heroCaptionStory
            : TravelBookNarrativeSlot.heroCaptionCompactMetadata,
      TravelBookTemplateId.memoryDuo => TravelBookNarrativeSlot.duoCaption,
      TravelBookTemplateId.memoryTrio => TravelBookNarrativeSlot.trioCaption,
      TravelBookTemplateId.memoryQuad =>
        photoCount <= 4
            ? TravelBookNarrativeSlot.quadCaption
            : TravelBookNarrativeSlot.denseGridMetadata,
      _ => null,
    };
  }

  String _firstNonEmpty(String? first, String? second) {
    final a = first?.trim();
    if (a != null && a.isNotEmpty) return a;
    return second?.trim() ?? '';
  }

  String? _nullableNonEmpty(String value) {
    final normalized = value.trim();
    return normalized.isEmpty ? null : normalized;
  }
}
