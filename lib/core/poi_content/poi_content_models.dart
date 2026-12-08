import 'dart:collection';

/// The stable provider identity used by POI content.  It intentionally stays
/// separate from the display name: names can be localized or corrected while
/// the Wikidata entity remains the evidence for prose and Commons media.
class CanonicalPoi {
  final String poiId;
  final String canonicalKey;
  final String? wikidataId;
  final String? commonsCategory;
  final String resolutionSource;
  final int resolvedAt;

  const CanonicalPoi({
    required this.poiId,
    required this.canonicalKey,
    this.wikidataId,
    this.commonsCategory,
    required this.resolutionSource,
    required this.resolvedAt,
  });

  bool get hasVerifiedWikidata =>
      wikidataId != null && wikidataId!.trim().isNotEmpty;
}

enum PoiContentStatus { ready, empty, retryableError }

enum PoiContentLanguageOrigin { exact, englishFallback, legacy }

class PoiContent {
  final String canonicalKey;
  final String requestedLanguage;
  final String resolvedLanguage;
  final PoiContentLanguageOrigin languageOrigin;
  final String? title;
  final String? body;
  final String source;
  final String? sourceUrl;
  final String? licenseName;
  final String? licenseUrl;
  final int fetchedAt;
  final int expiresAt;

  const PoiContent({
    required this.canonicalKey,
    required this.requestedLanguage,
    required this.resolvedLanguage,
    required this.languageOrigin,
    this.title,
    this.body,
    required this.source,
    this.sourceUrl,
    this.licenseName,
    this.licenseUrl,
    required this.fetchedAt,
    required this.expiresAt,
  });

  bool get hasBody => body != null && body!.trim().isNotEmpty;

  bool get isEnglishFallback =>
      languageOrigin == PoiContentLanguageOrigin.englishFallback;
}

class PoiMediaAsset {
  final String canonicalKey;
  final String assetKey;
  final int position;
  final String origin;
  final String fileTitle;
  final String thumbnailUrl;
  final String originalUrl;
  final String sourcePageUrl;
  final String mimeType;
  final int width;
  final int height;
  final String? sha1;
  final String? author;
  final String? credit;
  final String? description;
  final String licenseName;
  final String? licenseUrl;
  final bool attributionRequired;
  final String? thumbnailCachePath;
  final int? thumbnailCacheBytes;
  final int fetchedAt;
  final int expiresAt;

  const PoiMediaAsset({
    required this.canonicalKey,
    required this.assetKey,
    required this.position,
    required this.origin,
    required this.fileTitle,
    required this.thumbnailUrl,
    required this.originalUrl,
    required this.sourcePageUrl,
    required this.mimeType,
    required this.width,
    required this.height,
    this.sha1,
    this.author,
    this.credit,
    this.description,
    required this.licenseName,
    this.licenseUrl,
    required this.attributionRequired,
    this.thumbnailCachePath,
    this.thumbnailCacheBytes,
    required this.fetchedAt,
    required this.expiresAt,
  });

  bool get hasCachedThumbnail =>
      thumbnailCachePath != null && thumbnailCachePath!.trim().isNotEmpty;

  PoiMediaAsset copyWith({
    String? thumbnailCachePath,
    int? thumbnailCacheBytes,
  }) {
    return PoiMediaAsset(
      canonicalKey: canonicalKey,
      assetKey: assetKey,
      position: position,
      origin: origin,
      fileTitle: fileTitle,
      thumbnailUrl: thumbnailUrl,
      originalUrl: originalUrl,
      sourcePageUrl: sourcePageUrl,
      mimeType: mimeType,
      width: width,
      height: height,
      sha1: sha1,
      author: author,
      credit: credit,
      description: description,
      licenseName: licenseName,
      licenseUrl: licenseUrl,
      attributionRequired: attributionRequired,
      thumbnailCachePath: thumbnailCachePath ?? this.thumbnailCachePath,
      thumbnailCacheBytes: thumbnailCacheBytes ?? this.thumbnailCacheBytes,
      fetchedAt: fetchedAt,
      expiresAt: expiresAt,
    );
  }
}

class PoiContentBundle {
  final CanonicalPoi canonicalPoi;
  final PoiContentStatus status;
  final PoiContent? content;
  final UnmodifiableListView<PoiMediaAsset> media;
  final int? retryAt;
  final String? failureCode;

  PoiContentBundle({
    required this.canonicalPoi,
    required this.status,
    this.content,
    Iterable<PoiMediaAsset> media = const <PoiMediaAsset>[],
    this.retryAt,
    this.failureCode,
  }) : media = UnmodifiableListView<PoiMediaAsset>(
         List<PoiMediaAsset>.unmodifiable(media),
       );

  bool get hasContent => content?.hasBody == true;
  bool get hasMedia => media.isNotEmpty;
  bool get hasUsableContent => hasContent || hasMedia;
  bool get isRetryable => status == PoiContentStatus.retryableError;
}

class WikidataCommonsMediaClaim {
  final String fileName;
  final String rank;

  const WikidataCommonsMediaClaim({required this.fileName, required this.rank});

  int get rankPriority => switch (rank) {
    'preferred' => 0,
    'normal' => 1,
    _ => 2,
  };
}

class WikidataPoiEntity {
  final String id;
  final String requestedLanguage;
  final String? requestedLabel;
  final String? requestedDescription;
  final String? englishDescription;
  final String? requestedWikipediaTitle;
  final String? englishWikipediaTitle;
  final List<WikidataCommonsMediaClaim> imageClaims;
  final String? commonsCategory;
  final double? latitude;
  final double? longitude;

  const WikidataPoiEntity({
    required this.id,
    required this.requestedLanguage,
    this.requestedLabel,
    this.requestedDescription,
    this.englishDescription,
    this.requestedWikipediaTitle,
    this.englishWikipediaTitle,
    this.imageClaims = const <WikidataCommonsMediaClaim>[],
    this.commonsCategory,
    this.latitude,
    this.longitude,
  });

  String? wikipediaTitleFor(String languageCode) {
    final normalized = languageCode.trim().toLowerCase();
    if (normalized == requestedLanguage &&
        requestedWikipediaTitle != null &&
        requestedWikipediaTitle!.trim().isNotEmpty) {
      return requestedWikipediaTitle!.trim();
    }
    final english = englishWikipediaTitle?.trim();
    return english == null || english.isEmpty ? null : english;
  }
}
