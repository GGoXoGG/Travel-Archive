import 'dart:convert';

import 'travel_book_editorial_copy.dart';
import 'travel_book_types.dart';

/// Schema version for durable Travel Book editor intent.
///
/// Kept in the domain model so newly-created states and the migration service
/// cannot drift to different versions.
const int travelBookEditorStateCurrentVersion = 11;

const Object _travelBookUnset = Object();

class TravelBookEditorState {
  final int version;

  /// Whether the author explicitly changed the memory/chapter order.
  ///
  /// When false, source synchronization may follow the canonical source
  /// chronology. Once true, [steps] order itself is durable author intent and
  /// regeneration/source refresh must preserve it while appending newly
  /// discovered memories without reordering the authored sequence.
  final bool memoryOrderIsManual;

  final TravelBookCoverConfig cover;
  final TravelBookTitlePageConfig titlePage;
  final TravelBookBookSettings settings;
  final List<TravelBookEditorStepState> steps;

  /// Generated non-memory templates the author explicitly removed.
  /// Regeneration must not resurrect these fixed pages.
  final Set<TravelBookTemplateId> excludedGeneratedTemplateIds;

  const TravelBookEditorState({
    this.version = travelBookEditorStateCurrentVersion,
    this.memoryOrderIsManual = false,
    required this.cover,
    required this.titlePage,
    required this.settings,
    required this.steps,
    this.excludedGeneratedTemplateIds = const <TravelBookTemplateId>{},
  });

  Map<String, dynamic> toJson() => {
    'version': version,
    if (memoryOrderIsManual) 'memoryOrderIsManual': true,
    'cover': cover.toJson(),
    'titlePage': titlePage.toJson(),
    'settings': settings.toJson(),
    'steps': steps.map((step) => step.toJson()).toList(growable: false),
    if (excludedGeneratedTemplateIds.isNotEmpty)
      'excludedGeneratedTemplateIds': excludedGeneratedTemplateIds
          .map((value) => value.name)
          .toList(growable: false),
  };

  String toJsonString() => jsonEncode(toJson());

  factory TravelBookEditorState.fromJson(Map<String, dynamic> json) {
    return TravelBookEditorState(
      version: json['version'] as int? ?? 1,
      memoryOrderIsManual: json['memoryOrderIsManual'] as bool? ?? false,
      cover: TravelBookCoverConfig.fromJson(
        json['cover'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      titlePage: TravelBookTitlePageConfig.fromJson(
        json['titlePage'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      settings: TravelBookBookSettings.fromJson(
        json['settings'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      steps: (json['steps'] as List<dynamic>? ?? const <dynamic>[])
          .map(
            (step) => TravelBookEditorStepState.fromJson(
              step as Map<String, dynamic>,
            ),
          )
          .toList(growable: false),
      excludedGeneratedTemplateIds: {
        for (final value in TravelBookTemplateId.values)
          if ((json['excludedGeneratedTemplateIds'] as List<dynamic>? ??
                  const <dynamic>[])
              .contains(value.name))
            value,
      },
    );
  }

  factory TravelBookEditorState.fromJsonString(String source) {
    return TravelBookEditorState.fromJson(
      jsonDecode(source) as Map<String, dynamic>,
    );
  }

  TravelBookEditorState copyWith({
    int? version,
    bool? memoryOrderIsManual,
    TravelBookCoverConfig? cover,
    TravelBookTitlePageConfig? titlePage,
    TravelBookBookSettings? settings,
    List<TravelBookEditorStepState>? steps,
    Set<TravelBookTemplateId>? excludedGeneratedTemplateIds,
  }) {
    return TravelBookEditorState(
      version: version ?? this.version,
      memoryOrderIsManual: memoryOrderIsManual ?? this.memoryOrderIsManual,
      cover: cover ?? this.cover,
      titlePage: titlePage ?? this.titlePage,
      settings: settings ?? this.settings,
      steps: steps ?? this.steps,
      excludedGeneratedTemplateIds:
          excludedGeneratedTemplateIds ?? this.excludedGeneratedTemplateIds,
    );
  }
}

class TravelBookCoverConfig {
  final String title;
  final String? subtitle;
  final String? coverPhotoId;
  final String backgroundColorHex;
  final bool backgroundColorIsManual;
  final String yearLabel;

  /// True when the author explicitly selected the printed cover year.
  /// Automatic source synchronization may update [yearLabel] only when false.
  final bool yearLabelIsManual;
  final TravelBookCoverTitlePosition titlePosition;

  const TravelBookCoverConfig({
    required this.title,
    this.subtitle,
    this.coverPhotoId,
    this.backgroundColorHex = '#FFFFFF',
    this.backgroundColorIsManual = false,
    required this.yearLabel,
    this.yearLabelIsManual = false,
    this.titlePosition = TravelBookCoverTitlePosition.centerBottom,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    if (subtitle != null) 'subtitle': subtitle,
    if (coverPhotoId != null) 'coverPhotoId': coverPhotoId,
    'backgroundColorHex': backgroundColorHex,
    // Always persist the mode. When the author returns to the blurred-photo
    // background, the retained last custom hex may still be non-white; omitting
    // false would make legacy inference incorrectly restore solid-color mode.
    'backgroundColorIsManual': backgroundColorIsManual,
    'yearLabel': yearLabel,
    if (yearLabelIsManual) 'yearLabelIsManual': true,
    'titlePosition': titlePosition.name,
  };

  factory TravelBookCoverConfig.fromJson(Map<String, dynamic> json) {
    final backgroundColorHex =
        json['backgroundColorHex'] as String? ?? '#FFFFFF';
    return TravelBookCoverConfig(
      title: json['title'] as String? ?? TravelBookEditorialCopy.brandSecondary,
      subtitle: json['subtitle'] as String?,
      coverPhotoId: json['coverPhotoId'] as String?,
      backgroundColorHex: backgroundColorHex,
      backgroundColorIsManual:
          json['backgroundColorIsManual'] as bool? ??
          !const {
            '#FFFFFF',
            'FFFFFF',
          }.contains(backgroundColorHex.trim().toUpperCase()),
      yearLabel: json['yearLabel'] as String? ?? '',
      yearLabelIsManual: json['yearLabelIsManual'] as bool? ?? false,
      titlePosition: _travelBookEnumByNameOr(
        TravelBookCoverTitlePosition.values,
        json['titlePosition'] as String?,
        TravelBookCoverTitlePosition.centerBottom,
      ),
    );
  }

  TravelBookCoverConfig copyWith({
    String? title,
    Object? subtitle = _travelBookUnset,
    String? coverPhotoId,
    String? backgroundColorHex,
    bool? backgroundColorIsManual,
    String? yearLabel,
    bool? yearLabelIsManual,
    TravelBookCoverTitlePosition? titlePosition,
  }) {
    return TravelBookCoverConfig(
      title: title ?? this.title,
      subtitle: identical(subtitle, _travelBookUnset)
          ? this.subtitle
          : subtitle as String?,
      coverPhotoId: coverPhotoId ?? this.coverPhotoId,
      backgroundColorHex: backgroundColorHex ?? this.backgroundColorHex,
      backgroundColorIsManual:
          backgroundColorIsManual ?? this.backgroundColorIsManual,
      yearLabel: yearLabel ?? this.yearLabel,
      yearLabelIsManual: yearLabelIsManual ?? this.yearLabelIsManual,
      titlePosition: titlePosition ?? this.titlePosition,
    );
  }
}

class TravelBookTitlePageConfig {
  final String title;
  final String? author;
  final String? profilePhotoId;
  final String? subtitle;

  const TravelBookTitlePageConfig({
    required this.title,
    this.author,
    this.profilePhotoId,
    this.subtitle,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    if (author != null) 'author': author,
    if (profilePhotoId != null) 'profilePhotoId': profilePhotoId,
    if (subtitle != null) 'subtitle': subtitle,
  };

  factory TravelBookTitlePageConfig.fromJson(Map<String, dynamic> json) {
    return TravelBookTitlePageConfig(
      title: json['title'] as String? ?? TravelBookEditorialCopy.brandSecondary,
      author: json['author'] as String?,
      profilePhotoId: json['profilePhotoId'] as String?,
      subtitle: json['subtitle'] as String?,
    );
  }

  TravelBookTitlePageConfig copyWith({
    String? title,
    String? author,
    String? profilePhotoId,
    String? subtitle,
  }) {
    return TravelBookTitlePageConfig(
      title: title ?? this.title,
      author: author ?? this.author,
      profilePhotoId: profilePhotoId ?? this.profilePhotoId,
      subtitle: subtitle ?? this.subtitle,
    );
  }
}

class TravelBookBookSettings {
  final TravelBookFormatId formatId;

  /// Legacy persisted accent choice. It is retained for backward-compatible
  /// decoding but is no longer exposed as an author-facing setting.
  final TravelBookThemeColorId themeColorId;
  final String pageBackgroundColorHex;
  final String textColorHex;
  final bool allowLowContrastText;
  final bool showStepText;
  final bool showWeather;
  final bool showClosingPage;
  final String closingPageTitle;
  final String closingReflectionText;

  static const defaultClosingPageTitle =
      TravelBookEditorialCopy.defaultClosingPageTitle;

  static const defaultClosingReflectionText =
      TravelBookEditorialCopy.defaultClosingReflectionText;

  /// The closing composition has a deliberately compact editorial text area.
  /// These limits keep authored copy readable and make PDF layout bounded.
  static const closingPageTitleMaxLength = 60;
  static const closingReflectionTextMaxLength = 360;

  const TravelBookBookSettings({
    this.formatId = TravelBookFormatId.polarstepsLandscape297x210,
    this.themeColorId = TravelBookThemeColorId.oceanBlue,
    this.pageBackgroundColorHex = '#FFFFFF',
    this.textColorHex = '#111827',
    this.allowLowContrastText = false,
    this.showStepText = true,
    this.showWeather = false,
    this.showClosingPage = true,
    this.closingPageTitle = defaultClosingPageTitle,
    this.closingReflectionText = defaultClosingReflectionText,
  });

  Map<String, dynamic> toJson() => {
    'formatId': formatId.name,
    'themeColorId': themeColorId.name,
    'pageBackgroundColorHex': pageBackgroundColorHex,
    'textColorHex': textColorHex,
    if (allowLowContrastText) 'allowLowContrastText': true,
    'showStepText': showStepText,
    'showWeather': showWeather,
    'showClosingPage': showClosingPage,
    'closingPageTitle': closingPageTitle,
    'closingReflectionText': closingReflectionText,
  };

  factory TravelBookBookSettings.fromJson(Map<String, dynamic> json) {
    return TravelBookBookSettings(
      formatId: _travelBookEnumByNameOr(
        TravelBookFormatId.values,
        json['formatId'] as String?,
        TravelBookFormatId.polarstepsLandscape297x210,
      ),
      themeColorId: _travelBookEnumByNameOr(
        TravelBookThemeColorId.values,
        json['themeColorId'] as String?,
        TravelBookThemeColorId.oceanBlue,
      ),
      pageBackgroundColorHex: _normalizeBookColorHex(
        json['pageBackgroundColorHex'] as String?,
        fallback: '#FFFFFF',
      ),
      textColorHex: _normalizeBookColorHex(
        json['textColorHex'] as String?,
        fallback: '#111827',
      ),
      allowLowContrastText: json['allowLowContrastText'] as bool? ?? false,
      showStepText: json['showStepText'] as bool? ?? true,
      showWeather: json['showWeather'] as bool? ?? false,
      showClosingPage: json['showClosingPage'] as bool? ?? true,
      closingPageTitle: json.containsKey('closingPageTitle')
          ? _normalizeClosingPageTitle(json['closingPageTitle'] as String?)
          : defaultClosingPageTitle,
      closingReflectionText: json.containsKey('closingReflectionText')
          ? _normalizeClosingReflectionText(
              json['closingReflectionText'] as String?,
            )
          : defaultClosingReflectionText,
    );
  }

  TravelBookBookSettings copyWith({
    TravelBookFormatId? formatId,
    TravelBookThemeColorId? themeColorId,
    String? pageBackgroundColorHex,
    String? textColorHex,
    bool? allowLowContrastText,
    bool? showStepText,
    bool? showWeather,
    bool? showClosingPage,
    String? closingPageTitle,
    String? closingReflectionText,
  }) {
    return TravelBookBookSettings(
      formatId: formatId ?? this.formatId,
      themeColorId: themeColorId ?? this.themeColorId,
      pageBackgroundColorHex: _normalizeBookColorHex(
        pageBackgroundColorHex,
        fallback: this.pageBackgroundColorHex,
      ),
      textColorHex: _normalizeBookColorHex(
        textColorHex,
        fallback: this.textColorHex,
      ),
      allowLowContrastText: allowLowContrastText ?? this.allowLowContrastText,
      showStepText: showStepText ?? this.showStepText,
      showWeather: showWeather ?? this.showWeather,
      showClosingPage: showClosingPage ?? this.showClosingPage,
      closingPageTitle: closingPageTitle == null
          ? this.closingPageTitle
          : _normalizeClosingPageTitle(closingPageTitle),
      closingReflectionText: closingReflectionText == null
          ? this.closingReflectionText
          : _normalizeClosingReflectionText(closingReflectionText),
    );
  }
}

String _normalizeBookColorHex(String? value, {required String fallback}) {
  final normalized = value?.trim().replaceFirst('#', '').toUpperCase();
  return normalized != null && RegExp(r'^[0-9A-F]{6}$').hasMatch(normalized)
      ? '#$normalized'
      : fallback;
}

String _normalizeClosingPageTitle(String? value) {
  final normalized = value?.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (normalized == null || normalized.isEmpty) {
    return '';
  }
  return normalized;
}

String _normalizeClosingReflectionText(String? value) {
  final normalized = value
      ?.split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .join('\n')
      .trim();
  if (normalized == null || normalized.isEmpty) {
    return '';
  }
  return normalized;
}

enum TravelBookNarrativePlacement {
  /// Let the adaptive engine choose whether prose shares the first photo page.
  automatic,

  /// Author intent: prose must share the first compatible photo page.
  /// If source changes make that impossible, composition fails closed to a
  /// separate text page and reports a diagnostic instead of clipping prose.
  shareWithFirstPhotoPage,

  /// Author intent: prose must remain on a dedicated text-first story page.
  separateTextPage,
}

class TravelBookEditorStepState {
  final String memoryId;
  final bool included;
  final String title;

  /// True when [title] is an explicit book/editor override rather than a
  /// source-memory snapshot. This lets source refresh update generated titles
  /// without erasing a title the author deliberately wrote for the book.
  final bool titleIsManual;

  final String? countryId;
  final String? countryName;
  final String? placeName;
  final String? poiName;
  final String? locationLabel;

  /// True when [locationLabel] is durable author text rather than a value
  /// mirrored from the source memory. Source refresh must never overwrite an
  /// explicit page/editor correction after Adaptive V4 has assimilated it.
  final bool locationLabelIsManual;

  final String? note;

  /// True when [note] is durable author prose. An explicitly authored empty
  /// note means "hide/remove this memory narrative" and must not be silently
  /// resurrected from a later source refresh.
  final bool noteIsManual;

  final int? rating;
  final String dateLabel;

  /// True when [dateLabel] was explicitly authored. Locale/source refresh may
  /// reformat generated dates, but it must preserve an authored printed label.
  final bool dateLabelIsManual;

  final int? tripDayNumber;
  final TravelBookStepMetaSnapshot? stepMeta;
  final List<String> allPhotoIds;
  final List<TravelBookPhotoPageGroup> pageGroups;
  final List<String> excludedPhotoIds;

  /// True once the author has intentionally changed the generated page plan.
  /// In that mode pagination must not silently consume or regroup photos for
  /// a narrative opener: the visible groups are the output contract.
  final bool photoGroupingIsManual;

  /// Durable author intent for where step prose belongs relative to photos.
  /// This closes the old editor/engine gap where a user could regroup photos
  /// but could not express "keep the text on its own page" versus "put the
  /// text with these first photos".
  final TravelBookNarrativePlacement narrativePlacement;

  const TravelBookEditorStepState({
    required this.memoryId,
    this.included = true,
    required this.title,
    this.titleIsManual = false,
    this.countryId,
    this.countryName,
    this.placeName,
    this.poiName,
    this.locationLabel,
    this.locationLabelIsManual = false,
    this.note,
    this.noteIsManual = false,
    this.rating,
    required this.dateLabel,
    this.dateLabelIsManual = false,
    this.tripDayNumber,
    this.stepMeta,
    required this.allPhotoIds,
    required this.pageGroups,
    this.excludedPhotoIds = const <String>[],
    this.photoGroupingIsManual = false,
    this.narrativePlacement = TravelBookNarrativePlacement.automatic,
  });

  List<String> get includedPhotoIds => [
    for (final group in pageGroups) ...group.photoIds,
  ];

  Map<String, dynamic> toJson() => {
    'memoryId': memoryId,
    'included': included,
    'title': title,
    if (titleIsManual) 'titleIsManual': true,
    if (countryId != null) 'countryId': countryId,
    if (countryName != null) 'countryName': countryName,
    if (placeName != null) 'placeName': placeName,
    if (poiName != null) 'poiName': poiName,
    if (locationLabel != null) 'locationLabel': locationLabel,
    if (locationLabelIsManual) 'locationLabelIsManual': true,
    if (note != null) 'note': note,
    if (noteIsManual) 'noteIsManual': true,
    if (rating != null) 'rating': rating,
    'dateLabel': dateLabel,
    if (dateLabelIsManual) 'dateLabelIsManual': true,
    if (tripDayNumber != null) 'tripDayNumber': tripDayNumber,
    if (stepMeta != null) 'stepMeta': stepMeta!.toJson(),
    'allPhotoIds': allPhotoIds,
    'pageGroups': pageGroups.map((group) => group.toJson()).toList(),
    if (excludedPhotoIds.isNotEmpty) 'excludedPhotoIds': excludedPhotoIds,
    if (photoGroupingIsManual) 'photoGroupingIsManual': true,
    if (narrativePlacement != TravelBookNarrativePlacement.automatic)
      'narrativePlacement': narrativePlacement.name,
  };

  factory TravelBookEditorStepState.fromJson(Map<String, dynamic> json) {
    return TravelBookEditorStepState(
      memoryId: json['memoryId'] as String,
      included: json['included'] as bool? ?? true,
      title: json['title'] as String? ?? '',
      titleIsManual: json['titleIsManual'] as bool? ?? false,
      countryId: json['countryId'] as String?,
      countryName: json['countryName'] as String?,
      placeName: json['placeName'] as String?,
      poiName: json['poiName'] as String?,
      locationLabel: json['locationLabel'] as String?,
      locationLabelIsManual: json['locationLabelIsManual'] as bool? ?? false,
      note: json['note'] as String?,
      noteIsManual: json['noteIsManual'] as bool? ?? false,
      rating: _normalizeTravelBookRating(json['rating'] as int?),
      dateLabel: json['dateLabel'] as String? ?? '',
      dateLabelIsManual: json['dateLabelIsManual'] as bool? ?? false,
      tripDayNumber: json['tripDayNumber'] as int?,
      stepMeta: (json['stepMeta'] as Map<String, dynamic>?) == null
          ? null
          : TravelBookStepMetaSnapshot.fromJson(
              json['stepMeta'] as Map<String, dynamic>,
            ),
      allPhotoIds: (json['allPhotoIds'] as List<dynamic>? ?? const <dynamic>[])
          .cast<String>()
          .toList(growable: false),
      pageGroups: (json['pageGroups'] as List<dynamic>? ?? const <dynamic>[])
          .map(
            (group) => TravelBookPhotoPageGroup.fromJson(
              group as Map<String, dynamic>,
            ),
          )
          .toList(growable: false),
      excludedPhotoIds:
          (json['excludedPhotoIds'] as List<dynamic>? ?? const <dynamic>[])
              .cast<String>()
              .toList(growable: false),
      photoGroupingIsManual: json['photoGroupingIsManual'] as bool? ?? false,
      narrativePlacement: _parseNarrativePlacement(
        json['narrativePlacement'] as String?,
      ),
    );
  }

  TravelBookEditorStepState copyWith({
    bool? included,
    String? title,
    bool? titleIsManual,
    String? countryId,
    String? countryName,
    String? placeName,
    String? poiName,
    String? locationLabel,
    bool? locationLabelIsManual,
    Object? note = _travelBookUnset,
    bool? noteIsManual,
    Object? rating = _travelBookUnset,
    String? dateLabel,
    bool? dateLabelIsManual,
    int? tripDayNumber,
    TravelBookStepMetaSnapshot? stepMeta,
    List<String>? allPhotoIds,
    List<TravelBookPhotoPageGroup>? pageGroups,
    List<String>? excludedPhotoIds,
    bool? photoGroupingIsManual,
    TravelBookNarrativePlacement? narrativePlacement,
  }) {
    return TravelBookEditorStepState(
      memoryId: memoryId,
      included: included ?? this.included,
      title: title ?? this.title,
      titleIsManual: titleIsManual ?? this.titleIsManual,
      countryId: countryId ?? this.countryId,
      countryName: countryName ?? this.countryName,
      placeName: placeName ?? this.placeName,
      poiName: poiName ?? this.poiName,
      locationLabel: locationLabel ?? this.locationLabel,
      locationLabelIsManual:
          locationLabelIsManual ?? this.locationLabelIsManual,
      note: identical(note, _travelBookUnset) ? this.note : note as String?,
      noteIsManual: noteIsManual ?? this.noteIsManual,
      rating: identical(rating, _travelBookUnset)
          ? this.rating
          : _normalizeTravelBookRating(rating as int?),
      dateLabel: dateLabel ?? this.dateLabel,
      dateLabelIsManual: dateLabelIsManual ?? this.dateLabelIsManual,
      tripDayNumber: tripDayNumber ?? this.tripDayNumber,
      stepMeta: stepMeta ?? this.stepMeta,
      allPhotoIds: allPhotoIds ?? this.allPhotoIds,
      pageGroups: pageGroups ?? this.pageGroups,
      excludedPhotoIds: excludedPhotoIds ?? this.excludedPhotoIds,
      photoGroupingIsManual:
          photoGroupingIsManual ?? this.photoGroupingIsManual,
      narrativePlacement: narrativePlacement ?? this.narrativePlacement,
    );
  }
}

TravelBookNarrativePlacement _parseNarrativePlacement(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return TravelBookNarrativePlacement.automatic;
  }
  for (final value in TravelBookNarrativePlacement.values) {
    if (value.name == raw) return value;
  }
  // Forward/legacy compatibility: an unknown value must never make an older
  // book impossible to open. Automatic is the safest recoverable behavior.
  return TravelBookNarrativePlacement.automatic;
}

enum TravelBookPhotoGroupingPreset {
  automatic,
  singlePage,
  leadOne,
  splitEven,
  leadThree,
}

enum TravelBookStepEnrichmentStatus {
  notAttempted,
  complete,
  partial,
  unavailable,
  failed,
}

class TravelBookStepMetaSnapshot {
  final int? weatherCode;
  final String? weatherLabel;
  final double? temperatureC;
  final double? altitudeM;
  final TravelBookStepEnrichmentStatus enrichmentStatus;
  final DateTime? enrichedAt;

  const TravelBookStepMetaSnapshot({
    this.weatherCode,
    this.weatherLabel,
    this.temperatureC,
    this.altitudeM,
    this.enrichmentStatus = TravelBookStepEnrichmentStatus.notAttempted,
    this.enrichedAt,
  });

  bool get hasWeather =>
      weatherCode != null ||
      (weatherLabel != null && weatherLabel!.trim().isNotEmpty) ||
      temperatureC != null;

  String? get weatherIconKey => travelBookWeatherIconKeyForCode(weatherCode);

  bool get hasAltitude => altitudeM != null;

  bool get hasAnyData => hasWeather || hasAltitude;

  Map<String, dynamic> toJson() => {
    if (weatherCode != null) 'weatherCode': weatherCode,
    if (weatherLabel != null) 'weatherLabel': weatherLabel,
    if (temperatureC != null) 'temperatureC': temperatureC,
    if (altitudeM != null) 'altitudeM': altitudeM,
    'enrichmentStatus': enrichmentStatus.name,
    if (enrichedAt != null) 'enrichedAt': enrichedAt!.toIso8601String(),
  };

  factory TravelBookStepMetaSnapshot.fromJson(Map<String, dynamic> json) {
    return TravelBookStepMetaSnapshot(
      weatherCode: json['weatherCode'] as int?,
      weatherLabel: json['weatherLabel'] as String?,
      temperatureC: (json['temperatureC'] as num?)?.toDouble(),
      altitudeM: (json['altitudeM'] as num?)?.toDouble(),
      enrichmentStatus: _travelBookEnumByNameOr(
        TravelBookStepEnrichmentStatus.values,
        json['enrichmentStatus'] as String?,
        TravelBookStepEnrichmentStatus.notAttempted,
      ),
      enrichedAt: (json['enrichedAt'] as String?) == null
          ? null
          : DateTime.tryParse(json['enrichedAt'] as String),
    );
  }

  TravelBookStepMetaSnapshot copyWith({
    int? weatherCode,
    String? weatherLabel,
    double? temperatureC,
    double? altitudeM,
    TravelBookStepEnrichmentStatus? enrichmentStatus,
    DateTime? enrichedAt,
  }) {
    return TravelBookStepMetaSnapshot(
      weatherCode: weatherCode ?? this.weatherCode,
      weatherLabel: weatherLabel ?? this.weatherLabel,
      temperatureC: temperatureC ?? this.temperatureC,
      altitudeM: altitudeM ?? this.altitudeM,
      enrichmentStatus: enrichmentStatus ?? this.enrichmentStatus,
      enrichedAt: enrichedAt ?? this.enrichedAt,
    );
  }
}

String? travelBookWeatherIconKeyForCode(int? weatherCode) {
  if (weatherCode == null) return null;
  return switch (weatherCode) {
    0 || 1 => 'clear',
    2 => 'partlyCloudy',
    3 => 'cloudy',
    45 || 48 => 'fog',
    51 || 53 || 55 || 56 || 57 => 'drizzle',
    61 || 63 || 65 || 66 || 67 || 80 || 81 || 82 => 'rain',
    71 || 73 || 75 || 77 || 85 || 86 => 'snow',
    95 || 96 || 99 => 'storm',
    _ => 'cloudy',
  };
}

int? _normalizeTravelBookRating(int? value) {
  if (value == null || value <= 0) return null;
  if (value > 5) return 5;
  return value;
}

String? travelBookRatingLabel(int? rating) {
  final normalized = _normalizeTravelBookRating(rating);
  if (normalized == null) return null;
  return '${List.filled(normalized, '★').join()}${List.filled(5 - normalized, '☆').join()}';
}

class TravelBookPhotoPageGroup {
  /// Every generated gallery template has at most six visual slots.
  ///
  /// Keeping this constraint in the durable editor model prevents a group
  /// from looking valid in the editor while silently losing photos in preview
  /// or PDF output.
  static const int maxPhotosPerPage = travelBookMaxPhotosPerMemoryPage;

  final String id;
  final List<String> photoIds;

  /// Explicit author layout intent for this photo page.
  ///
  /// A null value means the adaptive engine owns the decision. A non-null
  /// value is durable user intent and must be honored whenever that variant is
  /// still geometrically compatible with the current photo set. This keeps
  /// the editor from storing a UI-only choice that regeneration silently
  /// forgets.
  final TravelBookLayoutVariant? layoutVariantOverride;

  /// Exact persisted solver-plan identifier chosen by the author.
  ///
  /// A public enum variant can intentionally map to multiple physical
  /// arrangements (for example several five-photo partitions). Persisting the
  /// exact plan id prevents regeneration from silently choosing a different
  /// geometry that happens to share the same enum value. Older projects omit
  /// this field and continue to use [layoutVariantOverride] only.
  final String? layoutPlanIdOverride;

  /// Explicit author-selected hero/dominant photo for this page.
  ///
  /// The underlying [photoIds] order remains the authored sequence. The
  /// adaptive layout decision may promote this photo into the dominant slot
  /// while preserving the relative order of every other photo. If media
  /// changes remove this id the override is cleared fail-closed.
  final String? heroPhotoIdOverride;

  const TravelBookPhotoPageGroup({
    required this.id,
    required this.photoIds,
    this.layoutVariantOverride,
    this.layoutPlanIdOverride,
    this.heroPhotoIdOverride,
  });

  bool get isEmpty => photoIds.isEmpty;

  bool get isFull => photoIds.length >= maxPhotosPerPage;

  bool get exceedsPageCapacity => photoIds.length > maxPhotosPerPage;

  bool get hasLayoutOverride =>
      layoutPlanIdOverride != null || layoutVariantOverride != null;

  Map<String, dynamic> toJson() => {
    'id': id,
    'photoIds': photoIds,
    if (layoutVariantOverride != null)
      'layoutVariantOverride': layoutVariantOverride!.name,
    if (layoutPlanIdOverride != null)
      'layoutPlanIdOverride': layoutPlanIdOverride,
    if (heroPhotoIdOverride != null) 'heroPhotoIdOverride': heroPhotoIdOverride,
  };

  factory TravelBookPhotoPageGroup.fromJson(Map<String, dynamic> json) {
    final rawVariant = json['layoutVariantOverride'] as String?;
    TravelBookLayoutVariant? variant;
    if (rawVariant != null) {
      for (final value in TravelBookLayoutVariant.values) {
        if (value.name == rawVariant) {
          variant = value;
          break;
        }
      }
    }
    return TravelBookPhotoPageGroup(
      id: json['id'] as String,
      photoIds: (json['photoIds'] as List<dynamic>? ?? const <dynamic>[])
          .cast<String>()
          .toList(growable: false),
      layoutVariantOverride: variant,
      layoutPlanIdOverride:
          (json['layoutPlanIdOverride'] as String?)?.trim().isEmpty == true
          ? null
          : json['layoutPlanIdOverride'] as String?,
      heroPhotoIdOverride:
          (json['heroPhotoIdOverride'] as String?)?.trim().isEmpty == true
          ? null
          : json['heroPhotoIdOverride'] as String?,
    );
  }

  TravelBookPhotoPageGroup copyWith({
    String? id,
    List<String>? photoIds,
    Object? layoutVariantOverride = _travelBookUnset,
    Object? layoutPlanIdOverride = _travelBookUnset,
    Object? heroPhotoIdOverride = _travelBookUnset,
  }) {
    return TravelBookPhotoPageGroup(
      id: id ?? this.id,
      photoIds: photoIds ?? this.photoIds,
      layoutVariantOverride: identical(layoutVariantOverride, _travelBookUnset)
          ? this.layoutVariantOverride
          : layoutVariantOverride as TravelBookLayoutVariant?,
      layoutPlanIdOverride: identical(layoutPlanIdOverride, _travelBookUnset)
          ? this.layoutPlanIdOverride
          : layoutPlanIdOverride as String?,
      heroPhotoIdOverride: identical(heroPhotoIdOverride, _travelBookUnset)
          ? this.heroPhotoIdOverride
          : heroPhotoIdOverride as String?,
    );
  }

  /// Replaces page membership while invalidating a now-stale layout lock.
  /// The lock survives only when the ordered photo set is byte-for-byte the
  /// same, because order participates in hero placement and geometry.
  TravelBookPhotoPageGroup withPhotoIds(List<String> value) {
    final immutable = List<String>.unmodifiable(value);
    final unchanged = _travelBookStringListEquals(photoIds, immutable);
    return TravelBookPhotoPageGroup(
      id: id,
      photoIds: immutable,
      layoutVariantOverride: unchanged ? layoutVariantOverride : null,
      layoutPlanIdOverride: unchanged ? layoutPlanIdOverride : null,
      heroPhotoIdOverride:
          heroPhotoIdOverride != null && immutable.contains(heroPhotoIdOverride)
          ? heroPhotoIdOverride
          : null,
    );
  }

  TravelBookPhotoPageGroup withLayoutVariantOverride(
    TravelBookLayoutVariant? value,
  ) {
    return TravelBookPhotoPageGroup(
      id: id,
      photoIds: photoIds,
      layoutVariantOverride: value,
      // A variant-only change cannot safely retain a more specific plan lock.
      layoutPlanIdOverride: null,
      heroPhotoIdOverride: heroPhotoIdOverride,
    );
  }

  TravelBookPhotoPageGroup withLayoutPlanOverride({
    required TravelBookLayoutVariant? variant,
    required String? planId,
  }) {
    final normalizedPlanId = planId?.trim();
    return TravelBookPhotoPageGroup(
      id: id,
      photoIds: photoIds,
      layoutVariantOverride: variant,
      layoutPlanIdOverride: normalizedPlanId == null || normalizedPlanId.isEmpty
          ? null
          : normalizedPlanId,
      heroPhotoIdOverride: heroPhotoIdOverride,
    );
  }

  TravelBookPhotoPageGroup withHeroPhotoOverride(String? value) {
    final normalized = value?.trim();
    final nextHero =
        normalized == null ||
            normalized.isEmpty ||
            !photoIds.contains(normalized)
        ? null
        : normalized;
    if (nextHero == heroPhotoIdOverride) return this;
    return TravelBookPhotoPageGroup(
      id: id,
      photoIds: photoIds,
      layoutVariantOverride: layoutVariantOverride,
      // Hero identity participates in slot assignment. An exact plan lock may
      // still describe valid rectangles, but it no longer describes the exact
      // author-selected photo-to-slot mapping, so clear only the exact lock and
      // keep the broader compatible variant.
      layoutPlanIdOverride: null,
      heroPhotoIdOverride: nextHero,
    );
  }
}

T _travelBookEnumByNameOr<T extends Enum>(
  Iterable<T> values,
  String? raw,
  T fallback,
) {
  final normalized = raw?.trim();
  if (normalized == null || normalized.isEmpty) return fallback;
  for (final value in values) {
    if (value.name == normalized) return value;
  }
  // Persisted books must remain openable when an enum value disappears or a
  // newer build writes an unknown value. Version migration owns the policy;
  // deserialization itself is deliberately loss-averse and non-throwing.
  return fallback;
}

bool _travelBookStringListEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var index = 0; index < a.length; index++) {
    if (a[index] != b[index]) return false;
  }
  return true;
}
