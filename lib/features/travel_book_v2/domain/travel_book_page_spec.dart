import 'dart:convert';

import 'travel_book_editorial_copy.dart';
import 'travel_book_types.dart';

/// Canonical page specification — the single source of truth consumed by both
/// the Flutter preview adapter and the PDF adapter.
///
/// Stored as JSON in the `spec_json` column of `travel_book_pages`.
class TravelBookPageSpec {
  final TravelBookPageKind pageKind;
  final TravelBookTemplateId templateId;
  final TravelBookLayoutVariant? layoutVariant;
  final List<TravelBookBlockSpec> blocks;

  const TravelBookPageSpec({
    required this.pageKind,
    required this.templateId,
    this.layoutVariant,
    required this.blocks,
  });

  // ---------------------------------------------------------------------------
  // JSON serialization
  // ---------------------------------------------------------------------------

  Map<String, dynamic> toJson() => {
    'pageKind': pageKind.name,
    'templateId': templateId.name,
    if (layoutVariant != null) 'layoutVariant': layoutVariant!.name,
    'blocks': blocks.map((b) => b.toJson()).toList(),
  };

  factory TravelBookPageSpec.fromJson(Map<String, dynamic> json) {
    return TravelBookPageSpec(
      pageKind: TravelBookPageKind.values.byName(json['pageKind'] as String),
      templateId: TravelBookTemplateId.values.byName(
        json['templateId'] as String,
      ),
      layoutVariant: (json['layoutVariant'] as String?) == null
          ? null
          : TravelBookLayoutVariant.values.byName(
              json['layoutVariant'] as String,
            ),
      blocks: (json['blocks'] as List<dynamic>)
          .map((b) => TravelBookBlockSpec.fromJson(b as Map<String, dynamic>))
          .toList(),
    );
  }

  String toJsonString() => jsonEncode(toJson());

  factory TravelBookPageSpec.fromJsonString(String source) {
    return TravelBookPageSpec.fromJson(
      jsonDecode(source) as Map<String, dynamic>,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TravelBookPageSpec) return false;
    return pageKind == other.pageKind &&
        templateId == other.templateId &&
        layoutVariant == other.layoutVariant &&
        _listEquals(blocks, other.blocks);
  }

  @override
  int get hashCode =>
      Object.hash(pageKind, templateId, layoutVariant, Object.hashAll(blocks));
}

// =============================================================================
// Block specs — semantic building blocks of a page
// =============================================================================

/// Base type for all page blocks. Uses a sealed class for exhaustive matching.
sealed class TravelBookBlockSpec {
  const TravelBookBlockSpec();

  Map<String, dynamic> toJson();

  factory TravelBookBlockSpec.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String;
    return switch (type) {
      'photo' => PhotoBlock.fromJson(json),
      'photoGrid' => PhotoGridBlock.fromJson(json),
      'photoLayout' => PhotoLayoutBlock.fromJson(json),
      'text' => TextBlock.fromJson(json),
      'badge' => BadgeBlock.fromJson(json),
      'statRow' => StatRowBlock.fromJson(json),
      'countryList' => CountryListBlock.fromJson(json),
      'summaryMetric' => SummaryMetricBlock.fromJson(json),
      'journeyArc' => JourneyArcBlock.fromJson(json),
      'summaryEditorial' => SummaryEditorialBlock.fromJson(json),
      'storyHeader' => StoryHeaderBlock.fromJson(json),
      'memorySurfacePolicy' => MemorySurfacePolicyBlock.fromJson(json),
      'stepMeta' => StepMetaBlock.fromJson(json),
      'map' => MapBlock.fromJson(json),
      'divider' => DividerBlock.fromJson(json),
      'background' => BackgroundBlock.fromJson(json),
      _ => throw FormatException('Unknown block type: $type'),
    };
  }
}

/// A single photo slot.
class PhotoBlock extends TravelBookBlockSpec {
  final int slot;
  final String photoId;
  final String localPath;
  final String? thumbnailPath;
  final int width;
  final int height;
  final double aspectRatio;
  final String source; // "generated" | "user"
  final String? dominantColorHex;

  const PhotoBlock({
    required this.slot,
    required this.photoId,
    required this.localPath,
    this.thumbnailPath,
    required this.width,
    required this.height,
    required this.aspectRatio,
    this.source = 'generated',
    this.dominantColorHex,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'photo',
    'slot': slot,
    'photoId': photoId,
    'localPath': localPath,
    if (thumbnailPath != null) 'thumbnailPath': thumbnailPath,
    'width': width,
    'height': height,
    'aspectRatio': aspectRatio,
    'source': source,
    if (dominantColorHex != null) 'dominantColorHex': dominantColorHex,
  };

  factory PhotoBlock.fromJson(Map<String, dynamic> json) {
    return PhotoBlock(
      slot: json['slot'] as int,
      photoId: json['photoId'] as String,
      localPath: json['localPath'] as String,
      thumbnailPath: json['thumbnailPath'] as String?,
      width: json['width'] as int,
      height: json['height'] as int,
      aspectRatio: (json['aspectRatio'] as num?)?.toDouble() ?? 1.0,
      source: json['source'] as String? ?? 'generated',
      dominantColorHex: json['dominantColorHex'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PhotoBlock &&
          slot == other.slot &&
          photoId == other.photoId &&
          source == other.source;

  @override
  int get hashCode => Object.hash(slot, photoId, source);
}

/// A grid of multiple photos (used in quad layouts etc).
class PhotoGridBlock extends TravelBookBlockSpec {
  final List<PhotoBlock> photos;

  const PhotoGridBlock({required this.photos});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'photoGrid',
    'photos': photos.map((p) => p.toJson()).toList(),
  };

  factory PhotoGridBlock.fromJson(Map<String, dynamic> json) {
    return PhotoGridBlock(
      photos: (json['photos'] as List<dynamic>)
          .map((p) => PhotoBlock.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PhotoGridBlock && _listEquals(photos, other.photos);

  @override
  int get hashCode => Object.hashAll(photos);
}

/// Canonical no-crop geometry for the photo stage of an adaptive memory page.
///
/// The important distinction is that this block stores the *resolved* layout,
/// not just a preferred template name. Preview and PDF therefore consume the
/// same normalized rectangles instead of independently running the solver and
/// risking different results because their text/font measurements leave a
/// slightly different amount of free space.
///
/// [stageAspectRatio] is the physical width / height ratio used by the solver.
/// Render adapters fit a stage with this exact ratio inside their available
/// hero surface before applying the normalized rectangles below. As a result,
/// each photo rectangle preserves the source aspect ratio without crop or
/// letterboxing inside a fake fixed cell.
class PhotoLayoutBlock extends TravelBookBlockSpec {
  final int solverVersion;

  /// Durable exact solver plan id (for example `v4:duo_side_by_side:<geometry>`).
  /// Geometry remains authoritative, but persisting this id makes diagnostics,
  /// editor locks and regeneration compare the same arrangement directly.
  final String? planId;
  final double stageAspectRatio;
  final String debugLabel;
  final double? totalCost;

  /// True when the author explicitly selected this compatible arrangement.
  /// Sequence/rhythm optimizers must never silently replace a locked plan.
  final bool userLocked;

  final List<PhotoLayoutRectSpec> rects;

  const PhotoLayoutBlock({
    this.solverVersion = 1,
    this.planId,
    required this.stageAspectRatio,
    required this.debugLabel,
    this.totalCost,
    this.userLocked = false,
    required this.rects,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'photoLayout',
    'solverVersion': solverVersion,
    if (planId != null) 'planId': planId,
    'stageAspectRatio': stageAspectRatio,
    'debugLabel': debugLabel,
    if (totalCost != null) 'totalCost': totalCost,
    if (userLocked) 'userLocked': true,
    'rects': rects.map((rect) => rect.toJson()).toList(growable: false),
  };

  factory PhotoLayoutBlock.fromJson(Map<String, dynamic> json) {
    return PhotoLayoutBlock(
      solverVersion: json['solverVersion'] as int? ?? 1,
      planId: (json['planId'] as String?)?.trim().isEmpty == true
          ? null
          : json['planId'] as String?,
      stageAspectRatio: (json['stageAspectRatio'] as num?)?.toDouble() ?? 1.46,
      debugLabel: json['debugLabel'] as String? ?? 'legacy_resolved',
      totalCost: (json['totalCost'] as num?)?.toDouble(),
      userLocked: json['userLocked'] as bool? ?? false,
      rects: (json['rects'] as List<dynamic>? ?? const <dynamic>[])
          .map(
            (value) =>
                PhotoLayoutRectSpec.fromJson(value as Map<String, dynamic>),
          )
          .toList(growable: false),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PhotoLayoutBlock &&
          solverVersion == other.solverVersion &&
          planId == other.planId &&
          stageAspectRatio == other.stageAspectRatio &&
          debugLabel == other.debugLabel &&
          totalCost == other.totalCost &&
          userLocked == other.userLocked &&
          _listEquals(rects, other.rects);

  @override
  int get hashCode => Object.hash(
    solverVersion,
    planId,
    stageAspectRatio,
    debugLabel,
    totalCost,
    userLocked,
    Object.hashAll(rects),
  );
}

class PhotoLayoutRectSpec {
  final int slot;
  final double left;
  final double top;
  final double width;
  final double height;

  const PhotoLayoutRectSpec({
    required this.slot,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  double get right => left + width;
  double get bottom => top + height;

  bool get isValid =>
      slot >= 0 &&
      left.isFinite &&
      top.isFinite &&
      width.isFinite &&
      height.isFinite &&
      left >= -1e-9 &&
      top >= -1e-9 &&
      width > 0 &&
      height > 0 &&
      right <= 1.0000001 &&
      bottom <= 1.0000001;

  Map<String, dynamic> toJson() => {
    'slot': slot,
    'left': left,
    'top': top,
    'width': width,
    'height': height,
  };

  factory PhotoLayoutRectSpec.fromJson(Map<String, dynamic> json) {
    return PhotoLayoutRectSpec(
      slot: json['slot'] as int? ?? 0,
      left: (json['left'] as num?)?.toDouble() ?? 0,
      top: (json['top'] as num?)?.toDouble() ?? 0,
      width: (json['width'] as num?)?.toDouble() ?? 0,
      height: (json['height'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PhotoLayoutRectSpec &&
          slot == other.slot &&
          left == other.left &&
          top == other.top &&
          width == other.width &&
          height == other.height;

  @override
  int get hashCode => Object.hash(slot, left, top, width, height);
}

/// An editable text field with override support.
class TextBlock extends TravelBookBlockSpec {
  final String
  field; // e.g. "title", "subtitle", "note", "locationLabel", "date"
  final String generatedValue;
  final String? userOverride;
  final String source; // "generated" | "user"

  const TextBlock({
    required this.field,
    required this.generatedValue,
    this.userOverride,
    this.source = 'generated',
  });

  /// Returns the display value: user override wins.
  String get displayValue => userOverride ?? generatedValue;

  /// Creates a copy with a user override applied.
  TextBlock withUserOverride(String value) => TextBlock(
    field: field,
    generatedValue: generatedValue,
    userOverride: value,
    source: 'user',
  );

  /// Clears user override, reverting to generated value.
  TextBlock resetToGenerated() => TextBlock(
    field: field,
    generatedValue: generatedValue,
    userOverride: null,
    source: 'generated',
  );

  @override
  Map<String, dynamic> toJson() => {
    'type': 'text',
    'field': field,
    'generatedValue': generatedValue,
    if (userOverride != null) 'userOverride': userOverride,
    'source': source,
  };

  factory TextBlock.fromJson(Map<String, dynamic> json) {
    return TextBlock(
      field: json['field'] as String,
      generatedValue: json['generatedValue'] as String,
      userOverride: json['userOverride'] as String?,
      source: json['source'] as String? ?? 'generated',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TextBlock &&
          field == other.field &&
          generatedValue == other.generatedValue &&
          userOverride == other.userOverride &&
          source == other.source;

  @override
  int get hashCode => Object.hash(field, generatedValue, userOverride, source);
}

/// A small label/badge (e.g., location pin icon + text).
class BadgeBlock extends TravelBookBlockSpec {
  final String icon; // icon name or asset ref
  final String label;

  const BadgeBlock({required this.icon, required this.label});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'badge',
    'icon': icon,
    'label': label,
  };

  factory BadgeBlock.fromJson(Map<String, dynamic> json) {
    return BadgeBlock(
      icon: json['icon'] as String,
      label: json['label'] as String,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BadgeBlock && icon == other.icon && label == other.label;

  @override
  int get hashCode => Object.hash(icon, label);
}

/// A single statistic row (label + value) used on summary pages.
class StatRowBlock extends TravelBookBlockSpec {
  final String label;
  final String value;

  const StatRowBlock({required this.label, required this.value});

  @override
  Map<String, dynamic> toJson() => {
    'type': 'statRow',
    'label': label,
    'value': value,
  };

  factory StatRowBlock.fromJson(Map<String, dynamic> json) {
    return StatRowBlock(
      label: json['label'] as String,
      value: json['value'] as String,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatRowBlock && label == other.label && value == other.value;

  @override
  int get hashCode => Object.hash(label, value);
}

/// Ordered country list shown on the summary spread sidebar.
class CountryListBlock extends TravelBookBlockSpec {
  final String heading;
  final List<String> countries;
  final List<String?> countryIds;
  final int overflowCount;

  const CountryListBlock({
    required this.heading,
    required this.countries,
    this.countryIds = const <String?>[],
    this.overflowCount = 0,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'countryList',
    'heading': heading,
    'countries': countries,
    if (countryIds.isNotEmpty) 'countryIds': countryIds,
    'overflowCount': overflowCount,
  };

  factory CountryListBlock.fromJson(Map<String, dynamic> json) {
    return CountryListBlock(
      heading: json['heading'] as String,
      countries: (json['countries'] as List<dynamic>)
          .map((item) => item as String)
          .toList(growable: false),
      countryIds:
          (json['countryIds'] as List<dynamic>?)
              ?.map((item) => item as String?)
              .toList(growable: false) ??
          const <String?>[],
      overflowCount: json['overflowCount'] as int? ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CountryListBlock &&
          heading == other.heading &&
          overflowCount == other.overflowCount &&
          _listEquals(countryIds, other.countryIds) &&
          _listEquals(countries, other.countries);

  @override
  int get hashCode => Object.hash(
    heading,
    overflowCount,
    Object.hashAll(countries),
    Object.hashAll(countryIds),
  );
}

/// A summary metric card rendered as editorial icon + label + value.
class SummaryMetricBlock extends TravelBookBlockSpec {
  final String icon;
  final String label;
  final String value;

  const SummaryMetricBlock({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'summaryMetric',
    'icon': icon,
    'label': label,
    'value': value,
  };

  factory SummaryMetricBlock.fromJson(Map<String, dynamic> json) {
    return SummaryMetricBlock(
      icon: json['icon'] as String,
      label: json['label'] as String,
      value: json['value'] as String,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SummaryMetricBlock &&
          icon == other.icon &&
          label == other.label &&
          value == other.value;

  @override
  int get hashCode => Object.hash(icon, label, value);
}

/// Bottom route summary module on the countries/stats spread.
class JourneyArcBlock extends TravelBookBlockSpec {
  final String startLabel;
  final String endLabel;
  final String distanceLabel;

  const JourneyArcBlock({
    required this.startLabel,
    required this.endLabel,
    required this.distanceLabel,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'journeyArc',
    'startLabel': startLabel,
    'endLabel': endLabel,
    'distanceLabel': distanceLabel,
  };

  factory JourneyArcBlock.fromJson(Map<String, dynamic> json) {
    return JourneyArcBlock(
      startLabel: json['startLabel'] as String,
      endLabel: json['endLabel'] as String,
      distanceLabel: json['distanceLabel'] as String,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is JourneyArcBlock &&
          startLabel == other.startLabel &&
          endLabel == other.endLabel &&
          distanceLabel == other.distanceLabel;

  @override
  int get hashCode => Object.hash(startLabel, endLabel, distanceLabel);
}

enum SummaryCountryDensity { full, compact, capped }

enum SummaryEditorialViewport { regionFit, fullWorld }

/// Reference-locked editorial summary spread for the polarsteps-like book.
class SummaryEditorialBlock extends TravelBookBlockSpec {
  final String brandPrimary;
  final String brandSecondary;
  final SummaryEditorialHero hero;
  final List<SummaryEditorialMetric> metrics;
  final SummaryEditorialCountries countries;
  final SummaryEditorialRoutePreview? routePreview;
  final List<SummaryEditorialBottomStat> bottomStats;
  final String backgroundHex;
  final String accentHex;
  final String textPrimaryHex;
  final String textSecondaryHex;

  const SummaryEditorialBlock({
    required this.brandPrimary,
    required this.brandSecondary,
    required this.hero,
    required this.metrics,
    required this.countries,
    this.routePreview,
    this.bottomStats = const <SummaryEditorialBottomStat>[],
    required this.backgroundHex,
    required this.accentHex,
    required this.textPrimaryHex,
    required this.textSecondaryHex,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'summaryEditorial',
    'brandPrimary': brandPrimary,
    'brandSecondary': brandSecondary,
    'hero': hero.toJson(),
    'metrics': metrics.map((metric) => metric.toJson()).toList(),
    'countries': countries.toJson(),
    if (routePreview != null) 'routePreview': routePreview!.toJson(),
    'bottomStats': bottomStats.map((stat) => stat.toJson()).toList(),
    'backgroundHex': backgroundHex,
    'accentHex': accentHex,
    'textPrimaryHex': textPrimaryHex,
    'textSecondaryHex': textSecondaryHex,
  };

  factory SummaryEditorialBlock.fromJson(Map<String, dynamic> json) {
    return SummaryEditorialBlock(
      brandPrimary:
          json['brandPrimary'] as String? ??
          TravelBookEditorialCopy.brandPrimary,
      brandSecondary:
          json['brandSecondary'] as String? ??
          TravelBookEditorialCopy.brandSecondary,
      hero: SummaryEditorialHero.fromJson(
        json['hero'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      metrics: (json['metrics'] as List<dynamic>? ?? const <dynamic>[])
          .map(
            (metric) =>
                SummaryEditorialMetric.fromJson(metric as Map<String, dynamic>),
          )
          .toList(growable: false),
      countries: SummaryEditorialCountries.fromJson(
        json['countries'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      routePreview: (json['routePreview'] as Map<String, dynamic>?) == null
          ? null
          : SummaryEditorialRoutePreview.fromJson(
              json['routePreview'] as Map<String, dynamic>,
            ),
      bottomStats: (json['bottomStats'] as List<dynamic>? ?? const <dynamic>[])
          .map(
            (stat) => SummaryEditorialBottomStat.fromJson(
              stat as Map<String, dynamic>,
            ),
          )
          .toList(growable: false),
      backgroundHex: json['backgroundHex'] as String? ?? '#FCF8F3',
      accentHex: json['accentHex'] as String? ?? '#64283A',
      textPrimaryHex: json['textPrimaryHex'] as String? ?? '#181012',
      textSecondaryHex: json['textSecondaryHex'] as String? ?? '#6F6662',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SummaryEditorialBlock &&
          brandPrimary == other.brandPrimary &&
          brandSecondary == other.brandSecondary &&
          hero == other.hero &&
          countries == other.countries &&
          routePreview == other.routePreview &&
          backgroundHex == other.backgroundHex &&
          accentHex == other.accentHex &&
          textPrimaryHex == other.textPrimaryHex &&
          textSecondaryHex == other.textSecondaryHex &&
          _listEquals(metrics, other.metrics) &&
          _listEquals(bottomStats, other.bottomStats);

  @override
  int get hashCode => Object.hash(
    brandPrimary,
    brandSecondary,
    hero,
    Object.hashAll(metrics),
    countries,
    routePreview,
    Object.hashAll(bottomStats),
    backgroundHex,
    accentHex,
    textPrimaryHex,
    textSecondaryHex,
  );
}

class SummaryEditorialHero {
  final String headlineLine1;
  final String headlineLine2Prefix;
  final String headlineLine2Accent;
  final String? subline;

  const SummaryEditorialHero({
    required this.headlineLine1,
    required this.headlineLine2Prefix,
    required this.headlineLine2Accent,
    this.subline,
  });

  Map<String, dynamic> toJson() => {
    'headlineLine1': headlineLine1,
    'headlineLine2Prefix': headlineLine2Prefix,
    'headlineLine2Accent': headlineLine2Accent,
    if (subline != null) 'subline': subline,
  };

  factory SummaryEditorialHero.fromJson(Map<String, dynamic> json) {
    return SummaryEditorialHero(
      headlineLine1:
          json['headlineLine1'] as String? ??
          TravelBookEditorialCopy.brandSecondary,
      headlineLine2Prefix: json['headlineLine2Prefix'] as String? ?? '',
      headlineLine2Accent: json['headlineLine2Accent'] as String? ?? '',
      subline: json['subline'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SummaryEditorialHero &&
          headlineLine1 == other.headlineLine1 &&
          headlineLine2Prefix == other.headlineLine2Prefix &&
          headlineLine2Accent == other.headlineLine2Accent &&
          subline == other.subline;

  @override
  int get hashCode => Object.hash(
    headlineLine1,
    headlineLine2Prefix,
    headlineLine2Accent,
    subline,
  );
}

class SummaryEditorialMetric {
  final String key;
  final String label;
  final String value;
  final String icon;
  final String? secondaryValue;

  const SummaryEditorialMetric({
    required this.key,
    required this.label,
    required this.value,
    required this.icon,
    this.secondaryValue,
  });

  Map<String, dynamic> toJson() => {
    'key': key,
    'label': label,
    'value': value,
    'icon': icon,
    if (secondaryValue != null) 'secondaryValue': secondaryValue,
  };

  factory SummaryEditorialMetric.fromJson(Map<String, dynamic> json) {
    return SummaryEditorialMetric(
      key: json['key'] as String? ?? '',
      label: json['label'] as String? ?? '',
      value: json['value'] as String? ?? '',
      icon: json['icon'] as String? ?? 'pin',
      secondaryValue: json['secondaryValue'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SummaryEditorialMetric &&
          key == other.key &&
          label == other.label &&
          value == other.value &&
          icon == other.icon &&
          secondaryValue == other.secondaryValue;

  @override
  int get hashCode => Object.hash(key, label, value, icon, secondaryValue);
}

class SummaryEditorialCountries {
  final String label;
  final List<SummaryEditorialCountry> items;
  final int overflowCount;
  final SummaryCountryDensity density;

  const SummaryEditorialCountries({
    required this.label,
    required this.items,
    this.overflowCount = 0,
    this.density = SummaryCountryDensity.full,
  });

  Map<String, dynamic> toJson() => {
    'label': label,
    'items': items.map((item) => item.toJson()).toList(),
    'overflowCount': overflowCount,
    'density': density.name,
  };

  factory SummaryEditorialCountries.fromJson(Map<String, dynamic> json) {
    return SummaryEditorialCountries(
      label:
          json['label'] as String? ??
          TravelBookEditorialCopy.summaryCountriesVisitedLabel,
      items: (json['items'] as List<dynamic>? ?? const <dynamic>[])
          .map(
            (item) =>
                SummaryEditorialCountry.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false),
      overflowCount: json['overflowCount'] as int? ?? 0,
      density: SummaryCountryDensity.values.firstWhere(
        (density) => density.name == json['density'],
        orElse: () => SummaryCountryDensity.full,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SummaryEditorialCountries &&
          label == other.label &&
          overflowCount == other.overflowCount &&
          density == other.density &&
          _listEquals(items, other.items);

  @override
  int get hashCode =>
      Object.hash(label, Object.hashAll(items), overflowCount, density);
}

class SummaryEditorialCountry {
  final String name;
  final String? countryId;

  const SummaryEditorialCountry({required this.name, this.countryId});

  Map<String, dynamic> toJson() => {
    'name': name,
    if (countryId != null) 'countryId': countryId,
  };

  factory SummaryEditorialCountry.fromJson(Map<String, dynamic> json) {
    return SummaryEditorialCountry(
      name: json['name'] as String? ?? '',
      countryId: json['countryId'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SummaryEditorialCountry &&
          name == other.name &&
          countryId == other.countryId;

  @override
  int get hashCode => Object.hash(name, countryId);
}

class SummaryEditorialRoutePreview {
  final String label;
  final List<SummaryEditorialRoutePoint> routePoints;
  final List<SummaryEditorialStopPreview> previewStops;
  final SummaryEditorialViewport viewport;

  const SummaryEditorialRoutePreview({
    required this.label,
    required this.routePoints,
    required this.previewStops,
    this.viewport = SummaryEditorialViewport.regionFit,
  });

  Map<String, dynamic> toJson() => {
    'label': label,
    'routePoints': routePoints.map((point) => point.toJson()).toList(),
    'previewStops': previewStops.map((stop) => stop.toJson()).toList(),
    'viewport': viewport.name,
  };

  factory SummaryEditorialRoutePreview.fromJson(Map<String, dynamic> json) {
    return SummaryEditorialRoutePreview(
      label:
          json['label'] as String? ?? TravelBookEditorialCopy.summaryRouteLabel,
      routePoints: (json['routePoints'] as List<dynamic>? ?? const <dynamic>[])
          .map(
            (point) => SummaryEditorialRoutePoint.fromJson(
              point as Map<String, dynamic>,
            ),
          )
          .toList(growable: false),
      previewStops:
          (json['previewStops'] as List<dynamic>? ?? const <dynamic>[])
              .map(
                (stop) => SummaryEditorialStopPreview.fromJson(
                  stop as Map<String, dynamic>,
                ),
              )
              .toList(growable: false),
      viewport: SummaryEditorialViewport.values.firstWhere(
        (viewport) => viewport.name == json['viewport'],
        orElse: () => SummaryEditorialViewport.regionFit,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SummaryEditorialRoutePreview &&
          label == other.label &&
          viewport == other.viewport &&
          _listEquals(routePoints, other.routePoints) &&
          _listEquals(previewStops, other.previewStops);

  @override
  int get hashCode => Object.hash(
    label,
    Object.hashAll(routePoints),
    Object.hashAll(previewStops),
    viewport,
  );
}

class SummaryEditorialRoutePoint {
  final double lat;
  final double lon;
  final String label;
  final int order;
  final String? dateLabel;
  final int visitCount;

  const SummaryEditorialRoutePoint({
    required this.lat,
    required this.lon,
    required this.label,
    required this.order,
    this.dateLabel,
    this.visitCount = 1,
  });

  Map<String, dynamic> toJson() => {
    'lat': lat,
    'lon': lon,
    'label': label,
    'order': order,
    if (dateLabel != null) 'dateLabel': dateLabel,
    if (visitCount > 1) 'visitCount': visitCount,
  };

  factory SummaryEditorialRoutePoint.fromJson(Map<String, dynamic> json) {
    return SummaryEditorialRoutePoint(
      lat: (json['lat'] as num).toDouble(),
      lon: (json['lon'] as num).toDouble(),
      label: json['label'] as String? ?? '',
      order: json['order'] as int? ?? 0,
      dateLabel: json['dateLabel'] as String?,
      visitCount: ((json['visitCount'] as int?) ?? 1).clamp(1, 999).toInt(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SummaryEditorialRoutePoint &&
          lat == other.lat &&
          lon == other.lon &&
          label == other.label &&
          order == other.order &&
          dateLabel == other.dateLabel &&
          visitCount == other.visitCount;

  @override
  int get hashCode =>
      Object.hash(lat, lon, label, order, dateLabel, visitCount);
}

class SummaryEditorialStopPreview {
  final String memoryId;
  final String label;
  final String? countryName;
  final String? countryId;
  final double lat;
  final double lon;
  final int routeOrder;
  final bool isStart;
  final bool isEnd;
  final int visitCount;
  final SummaryEditorialPreviewImage? image;

  const SummaryEditorialStopPreview({
    required this.memoryId,
    required this.label,
    this.countryName,
    this.countryId,
    required this.lat,
    required this.lon,
    required this.routeOrder,
    this.isStart = false,
    this.isEnd = false,
    this.visitCount = 1,
    this.image,
  });

  Map<String, dynamic> toJson() => {
    'memoryId': memoryId,
    'label': label,
    if (countryName != null) 'countryName': countryName,
    if (countryId != null) 'countryId': countryId,
    'lat': lat,
    'lon': lon,
    'routeOrder': routeOrder,
    'isStart': isStart,
    'isEnd': isEnd,
    if (visitCount > 1) 'visitCount': visitCount,
    if (image != null) 'image': image!.toJson(),
  };

  factory SummaryEditorialStopPreview.fromJson(Map<String, dynamic> json) {
    return SummaryEditorialStopPreview(
      memoryId: json['memoryId'] as String? ?? '',
      label: json['label'] as String? ?? '',
      countryName: json['countryName'] as String?,
      countryId: json['countryId'] as String?,
      lat: (json['lat'] as num).toDouble(),
      lon: (json['lon'] as num).toDouble(),
      routeOrder: json['routeOrder'] as int? ?? 0,
      isStart: json['isStart'] as bool? ?? false,
      isEnd: json['isEnd'] as bool? ?? false,
      visitCount: ((json['visitCount'] as int?) ?? 1).clamp(1, 999).toInt(),
      image: (json['image'] as Map<String, dynamic>?) == null
          ? null
          : SummaryEditorialPreviewImage.fromJson(
              json['image'] as Map<String, dynamic>,
            ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SummaryEditorialStopPreview &&
          memoryId == other.memoryId &&
          label == other.label &&
          countryName == other.countryName &&
          countryId == other.countryId &&
          lat == other.lat &&
          lon == other.lon &&
          routeOrder == other.routeOrder &&
          isStart == other.isStart &&
          isEnd == other.isEnd &&
          visitCount == other.visitCount &&
          image == other.image;

  @override
  int get hashCode => Object.hash(
    memoryId,
    label,
    countryName,
    countryId,
    lat,
    lon,
    routeOrder,
    isStart,
    isEnd,
    visitCount,
    image,
  );
}

class SummaryEditorialPreviewImage {
  final String photoId;
  final String localPath;
  final String? thumbnailPath;

  const SummaryEditorialPreviewImage({
    required this.photoId,
    required this.localPath,
    this.thumbnailPath,
  });

  Map<String, dynamic> toJson() => {
    'photoId': photoId,
    'localPath': localPath,
    if (thumbnailPath != null) 'thumbnailPath': thumbnailPath,
  };

  factory SummaryEditorialPreviewImage.fromJson(Map<String, dynamic> json) {
    return SummaryEditorialPreviewImage(
      photoId: json['photoId'] as String? ?? '',
      localPath: json['localPath'] as String? ?? '',
      thumbnailPath: json['thumbnailPath'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SummaryEditorialPreviewImage &&
          photoId == other.photoId &&
          localPath == other.localPath &&
          thumbnailPath == other.thumbnailPath;

  @override
  int get hashCode => Object.hash(photoId, localPath, thumbnailPath);
}

class SummaryEditorialBottomStat {
  final String key;
  final String label;
  final String value;
  final String? compactValue;
  final String? detail;
  final String icon;

  const SummaryEditorialBottomStat({
    required this.key,
    required this.label,
    required this.value,
    this.compactValue,
    this.detail,
    required this.icon,
  });

  Map<String, dynamic> toJson() => {
    'key': key,
    'label': label,
    'value': value,
    if (compactValue != null) 'compactValue': compactValue,
    if (detail != null) 'detail': detail,
    'icon': icon,
  };

  factory SummaryEditorialBottomStat.fromJson(Map<String, dynamic> json) {
    return SummaryEditorialBottomStat(
      key: json['key'] as String? ?? '',
      label: json['label'] as String? ?? '',
      value: json['value'] as String? ?? '',
      compactValue: json['compactValue'] as String?,
      detail: json['detail'] as String?,
      icon: json['icon'] as String? ?? 'pin',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SummaryEditorialBottomStat &&
          key == other.key &&
          label == other.label &&
          value == other.value &&
          compactValue == other.compactValue &&
          detail == other.detail &&
          icon == other.icon;

  @override
  int get hashCode =>
      Object.hash(key, label, value, compactValue, detail, icon);
}

/// Story opener header metadata rendered above the main note.
class StoryHeaderBlock extends TravelBookBlockSpec {
  final String? countryId;
  final String? countryName;
  final String title;
  final String? locationLabel;

  const StoryHeaderBlock({
    this.countryId,
    this.countryName,
    required this.title,
    this.locationLabel,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'storyHeader',
    if (countryId != null) 'countryId': countryId,
    if (countryName != null) 'countryName': countryName,
    'title': title,
    if (locationLabel != null) 'locationLabel': locationLabel,
  };

  factory StoryHeaderBlock.fromJson(Map<String, dynamic> json) {
    return StoryHeaderBlock(
      countryId: json['countryId'] as String?,
      countryName: json['countryName'] as String?,
      title: json['title'] as String? ?? '',
      locationLabel: json['locationLabel'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StoryHeaderBlock &&
          countryId == other.countryId &&
          countryName == other.countryName &&
          title == other.title &&
          locationLabel == other.locationLabel;

  @override
  int get hashCode => Object.hash(countryId, countryName, title, locationLabel);
}

/// Rendering policy for an adaptive Memory surface.
///
/// Semantic identity stays available through [StoryHeaderBlock] even when a
/// continuation deliberately suppresses the visible title/caption/footer.
/// This is used after the full localized metadata was already presented on a
/// preceding story surface, and for photo geometry where repeating that
/// metadata would overflow. Renderers must respect [showMetadata] rather than
/// independently deciding to repeat, squeeze, or truncate semantic fields.
class MemorySurfacePolicyBlock extends TravelBookBlockSpec {
  final bool showMetadata;

  /// Canonical scale for semantic metadata on this physical page.
  ///
  /// Adaptive composition normally keeps this at 1.0. Exceptionally long
  /// localized/user-authored title/location/footer metadata can make every
  /// normal photo caption invalid; the engine then reflows the metadata to a
  /// text-led story surface and may choose a bounded smaller scale rather than
  /// truncating or dropping semantic fields. Preview and PDF consume this exact
  /// persisted value, so typography remains WYSIWYG and renderers never invent
  /// their own emergency shrink-to-fit behavior.
  final double metadataScale;

  const MemorySurfacePolicyBlock({
    this.showMetadata = true,
    this.metadataScale = 1.0,
  });

  bool get hasCustomMetadataScale => (metadataScale - 1.0).abs() > 0.000001;

  @override
  Map<String, dynamic> toJson() => {
    'type': 'memorySurfacePolicy',
    'showMetadata': showMetadata,
    if (hasCustomMetadataScale) 'metadataScale': metadataScale,
  };

  factory MemorySurfacePolicyBlock.fromJson(Map<String, dynamic> json) {
    final rawScale = (json['metadataScale'] as num?)?.toDouble() ?? 1.0;
    return MemorySurfacePolicyBlock(
      showMetadata: json['showMetadata'] as bool? ?? true,
      metadataScale: rawScale.isFinite && rawScale > 0 ? rawScale : 1.0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MemorySurfacePolicyBlock &&
          showMetadata == other.showMetadata &&
          metadataScale == other.metadataScale;

  @override
  int get hashCode => Object.hash(showMetadata, metadataScale);
}

/// Footer metadata block for story opener pages.

int? _normalizeStepRating(int? value) {
  if (value == null || value <= 0) return null;
  if (value > 5) return 5;
  return value;
}

class StepMetaBlock extends TravelBookBlockSpec {
  final String? dateLabel;
  final String? tripDayLabel;

  /// Legacy human-readable label kept for old persisted specs/debugging.
  /// Renderers should prefer [weatherIconKey] + [temperatureLabel] so the book
  /// shows a compact visual weather badge instead of verbose text.
  final String? weatherLabel;
  final int? weatherCode;
  final String? weatherIconKey;
  final String? temperatureLabel;
  final int? rating;

  /// Legacy field kept for backward compatibility with older saved specs.
  /// Travel Book renderers intentionally do not show altitude anymore.
  final String? altitudeLabel;

  const StepMetaBlock({
    this.dateLabel,
    this.tripDayLabel,
    this.weatherLabel,
    this.weatherCode,
    this.weatherIconKey,
    this.temperatureLabel,
    this.rating,
    this.altitudeLabel,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'stepMeta',
    if (dateLabel != null) 'dateLabel': dateLabel,
    if (tripDayLabel != null) 'tripDayLabel': tripDayLabel,
    if (weatherLabel != null) 'weatherLabel': weatherLabel,
    if (weatherCode != null) 'weatherCode': weatherCode,
    if (weatherIconKey != null) 'weatherIconKey': weatherIconKey,
    if (temperatureLabel != null) 'temperatureLabel': temperatureLabel,
    if (rating != null) 'rating': rating,
    if (altitudeLabel != null) 'altitudeLabel': altitudeLabel,
  };

  factory StepMetaBlock.fromJson(Map<String, dynamic> json) {
    return StepMetaBlock(
      dateLabel: json['dateLabel'] as String?,
      tripDayLabel: json['tripDayLabel'] as String?,
      weatherLabel: json['weatherLabel'] as String?,
      weatherCode: json['weatherCode'] as int?,
      weatherIconKey: json['weatherIconKey'] as String?,
      temperatureLabel: json['temperatureLabel'] as String?,
      rating: _normalizeStepRating(json['rating'] as int?),
      altitudeLabel: json['altitudeLabel'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StepMetaBlock &&
          dateLabel == other.dateLabel &&
          tripDayLabel == other.tripDayLabel &&
          weatherLabel == other.weatherLabel &&
          weatherCode == other.weatherCode &&
          weatherIconKey == other.weatherIconKey &&
          temperatureLabel == other.temperatureLabel &&
          rating == other.rating &&
          altitudeLabel == other.altitudeLabel;

  @override
  int get hashCode => Object.hash(
    dateLabel,
    tripDayLabel,
    weatherLabel,
    weatherCode,
    weatherIconKey,
    temperatureLabel,
    rating,
    altitudeLabel,
  );
}

/// A map block with ordered location pins.
class MapBlock extends TravelBookBlockSpec {
  final List<MapPin> pins;
  final TravelBookMapViewportMode viewportMode;
  final TravelBookMapVisualStyle visualStyle;
  final bool showLabels;

  const MapBlock({
    required this.pins,
    this.viewportMode = TravelBookMapViewportMode.fitRoute,
    this.visualStyle = TravelBookMapVisualStyle.lightAtlas,
    this.showLabels = true,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'map',
    'pins': pins.map((p) => p.toJson()).toList(),
    'viewportMode': viewportMode.name,
    'visualStyle': visualStyle.name,
    'showLabels': showLabels,
  };

  factory MapBlock.fromJson(Map<String, dynamic> json) {
    return MapBlock(
      pins: (json['pins'] as List<dynamic>)
          .map((p) => MapPin.fromJson(p as Map<String, dynamic>))
          .toList(),
      viewportMode: (json['viewportMode'] as String?) == null
          ? TravelBookMapViewportMode.fitRoute
          : TravelBookMapViewportMode.values.byName(
              json['viewportMode'] as String,
            ),
      visualStyle: (json['visualStyle'] as String?) == null
          ? TravelBookMapVisualStyle.lightAtlas
          : TravelBookMapVisualStyle.values.byName(
              json['visualStyle'] as String,
            ),
      showLabels: json['showLabels'] as bool? ?? true,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MapBlock &&
          viewportMode == other.viewportMode &&
          visualStyle == other.visualStyle &&
          showLabels == other.showLabels &&
          _listEquals(pins, other.pins);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(pins), viewportMode, visualStyle, showLabels);
}

/// A single pin on a map block.
class MapPin {
  final double lat;
  final double lon;
  final String label;
  final int order;
  final String? date;
  final int visitCount;

  const MapPin({
    required this.lat,
    required this.lon,
    required this.label,
    required this.order,
    this.date,
    this.visitCount = 1,
  });

  Map<String, dynamic> toJson() => {
    'lat': lat,
    'lon': lon,
    'label': label,
    'order': order,
    if (date != null) 'date': date,
    if (visitCount > 1) 'visitCount': visitCount,
  };

  factory MapPin.fromJson(Map<String, dynamic> json) {
    return MapPin(
      lat: (json['lat'] as num).toDouble(),
      lon: (json['lon'] as num).toDouble(),
      label: json['label'] as String,
      order: json['order'] as int,
      date: json['date'] as String?,
      visitCount: ((json['visitCount'] as int?) ?? 1).clamp(1, 999).toInt(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MapPin &&
          lat == other.lat &&
          lon == other.lon &&
          label == other.label &&
          order == other.order &&
          date == other.date &&
          visitCount == other.visitCount;

  @override
  int get hashCode => Object.hash(lat, lon, label, order, date, visitCount);
}

/// A visual divider between sections.
class DividerBlock extends TravelBookBlockSpec {
  final String style; // "line", "dots", "ornamental"

  const DividerBlock({this.style = 'line'});

  @override
  Map<String, dynamic> toJson() => {'type': 'divider', 'style': style};

  factory DividerBlock.fromJson(Map<String, dynamic> json) {
    return DividerBlock(style: json['style'] as String? ?? 'line');
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is DividerBlock && style == other.style;

  @override
  int get hashCode => style.hashCode;
}

/// Page background treatment.
class BackgroundBlock extends TravelBookBlockSpec {
  final String colorHex;
  final String? gradientEndHex;
  final String? textureAsset; // e.g., "paper_texture"
  final bool useSolidColor;

  const BackgroundBlock({
    required this.colorHex,
    this.gradientEndHex,
    this.textureAsset,
    this.useSolidColor = false,
  });

  @override
  Map<String, dynamic> toJson() => {
    'type': 'background',
    'colorHex': colorHex,
    if (gradientEndHex != null) 'gradientEndHex': gradientEndHex,
    if (textureAsset != null) 'textureAsset': textureAsset,
    if (useSolidColor) 'useSolidColor': true,
  };

  factory BackgroundBlock.fromJson(Map<String, dynamic> json) {
    return BackgroundBlock(
      colorHex: json['colorHex'] as String,
      gradientEndHex: json['gradientEndHex'] as String?,
      textureAsset: json['textureAsset'] as String?,
      useSolidColor: json['useSolidColor'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BackgroundBlock &&
          colorHex == other.colorHex &&
          gradientEndHex == other.gradientEndHex &&
          textureAsset == other.textureAsset &&
          useSolidColor == other.useSolidColor;

  @override
  int get hashCode =>
      Object.hash(colorHex, gradientEndHex, textureAsset, useSolidColor);
}

// =============================================================================
// Helpers
// =============================================================================

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
