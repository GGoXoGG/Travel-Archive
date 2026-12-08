import 'travel_book_render_presentation_service.dart';

class TravelBookImageTreatment {
  final PhotoBackdropMode backdropMode;
  final MainPhotoFitMode fitMode;
  final double dominantColorOpacity;
  final double dominantColorSaturation;

  const TravelBookImageTreatment({
    required this.backdropMode,
    required this.fitMode,
    required this.dominantColorOpacity,
    required this.dominantColorSaturation,
  });
}

class TravelBookRenderImageTreatmentService {
  const TravelBookRenderImageTreatmentService();

  TravelBookImageTreatment resolveMainPhoto({
    required PageTonePresentation tonePresentation,
    required double photoAspectRatio,
    required double slotAspectRatio,
  }) {
    // User memory photos are archival content, not decorative backgrounds.
    // Always show the full image. When the photo/slot aspect ratios diverge,
    // soften the inevitable contain gutters with the photo's muted dominant
    // tone instead of exposing a harsh white placeholder-like strip.
    final safePhotoAspect = photoAspectRatio <= 0 ? 1.0 : photoAspectRatio;
    final safeSlotAspect = slotAspectRatio <= 0 ? 1.0 : slotAspectRatio;
    final larger = safePhotoAspect > safeSlotAspect
        ? safePhotoAspect
        : safeSlotAspect;
    final smaller = safePhotoAspect < safeSlotAspect
        ? safePhotoAspect
        : safeSlotAspect;
    final mismatch = larger / smaller;
    if (mismatch <= 1.18) {
      return const TravelBookImageTreatment(
        backdropMode: PhotoBackdropMode.neutralPaper,
        fitMode: MainPhotoFitMode.containNeutral,
        dominantColorOpacity: 0,
        dominantColorSaturation: 0,
      );
    }
    return TravelBookImageTreatment(
      backdropMode: PhotoBackdropMode.mutedDominant,
      fitMode: MainPhotoFitMode.containNeutral,
      dominantColorOpacity: mismatch >= 1.75 ? 0.13 : 0.085,
      dominantColorSaturation: mismatch >= 1.75 ? 0.52 : 0.6,
    );
  }

  TravelBookImageTreatment resolveSecondaryPhoto({
    required PresentationTone tone,
    bool preferCover = false,
  }) {
    // Ignore preferCover for normal gallery/support photos. The layout may
    // choose a prominent slot, but the image itself must remain uncropped.
    return const TravelBookImageTreatment(
      backdropMode: PhotoBackdropMode.mutedDominant,
      fitMode: MainPhotoFitMode.containNeutral,
      dominantColorOpacity: 0.08,
      dominantColorSaturation: 0.65,
    );
  }

  TravelBookImageTreatment resolveBackgroundPhoto({
    required PageTonePresentation tonePresentation,
  }) {
    return TravelBookImageTreatment(
      backdropMode: PhotoBackdropMode.neutralPaper,
      fitMode: tonePresentation.tone == PresentationTone.photoLed
          ? MainPhotoFitMode.coverNeutral
          : MainPhotoFitMode.coverSoft,
      dominantColorOpacity: 0,
      dominantColorSaturation: 0,
    );
  }
}
