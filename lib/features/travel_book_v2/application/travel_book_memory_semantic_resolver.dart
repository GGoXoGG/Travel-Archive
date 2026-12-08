import 'package:intl/intl.dart';

import '../domain/travel_book_editorial_copy.dart';
import '../domain/travel_book_editor_state.dart';
import 'travel_book_source_service.dart';

/// Canonical semantic labels for one memory page family.
///
/// Layout feasibility, composition and rendering metadata must reason about the
/// exact same strings. Keeping title/location/date/country resolution here
/// prevents the editor from measuring a shorter label than the production
/// composer and advertising a layout that later overflows.
class TravelBookMemorySemanticLabels {
  final String title;
  final String? locationLabel;
  final String? dateLabel;
  final String? countryId;
  final String? countryName;

  const TravelBookMemorySemanticLabels({
    required this.title,
    this.locationLabel,
    this.dateLabel,
    this.countryId,
    this.countryName,
  });
}

class TravelBookMemorySemanticResolver {
  const TravelBookMemorySemanticResolver();

  TravelBookMemorySemanticLabels resolve({
    required TravelBookEditorStepState step,
    required TravelBookEditorialCopySet copy,
    required String localeTag,
    SourceMemory? memory,
  }) {
    final title = _title(step, memory, copy);
    final countryId = _firstNonEmpty(<String?>[
      step.countryId,
      memory?.countryId,
    ]);
    final countryName = _firstNonEmpty(<String?>[
      step.countryName,
      memory?.countryName,
    ]);
    final location = _location(
      step,
      memory,
      title: title,
      countryName: countryName,
    );
    return TravelBookMemorySemanticLabels(
      title: title,
      locationLabel: location.isEmpty ? null : location,
      dateLabel: _dateLabel(step, memory, localeTag: localeTag),
      countryId: countryId,
      countryName: countryName,
    );
  }

  String _title(
    TravelBookEditorStepState step,
    SourceMemory? memory,
    TravelBookEditorialCopySet copy,
  ) {
    final candidates = <String?>[
      step.title,
      memory?.title,
      step.poiName,
      memory?.poiName,
      step.placeName,
      memory?.placeName,
    ];
    for (final candidate in candidates) {
      final value = candidate?.trim();
      if (value != null &&
          value.isNotEmpty &&
          value.toLowerCase() != 'memory') {
        return value;
      }
    }
    return copy.summaryMemorySingular;
  }

  String? _dateLabel(
    TravelBookEditorStepState step,
    SourceMemory? memory, {
    required String localeTag,
  }) {
    final authoredOrSeeded = step.dateLabel.trim();
    if (authoredOrSeeded.isNotEmpty) return authoredOrSeeded;

    // An explicit empty manual value is durable author intent. There is no
    // reason for the composition engine to silently resurrect a date the user
    // deliberately removed. Generated/legacy empty values are different: if
    // the source memory still owns a date, losing it would be semantic data
    // loss and can reproduce the blank-date pages seen in older projects.
    if (step.dateLabelIsManual || memory == null) return null;

    try {
      return DateFormat.yMMMd(localeTag).format(memory.date);
    } catch (_) {
      // Locale data can be unavailable for a malformed/legacy tag. Falling
      // back to the process locale keeps the date visible instead of dropping
      // semantic content or making composition fail for an otherwise valid
      // memory.
      return DateFormat.yMMMd().format(memory.date);
    }
  }

  String _location(
    TravelBookEditorStepState step,
    SourceMemory? memory, {
    required String title,
    required String? countryName,
  }) {
    final poi = _firstNonEmpty(<String?>[step.poiName, memory?.poiName]);
    final place = _firstNonEmpty(<String?>[step.placeName, memory?.placeName]);
    final fallback = step.locationLabel?.trim();

    // An explicitly authored printed location is durable semantic content, not
    // a source-derived hint. The previous resolver treated it only as a last
    // fallback, so a source POI/place could silently overwrite a legacy/editor
    // correction after regeneration even though EditorState correctly carried
    // locationLabelIsManual=true. Preserve the author's exact display string;
    // country remains available independently through StoryHeaderBlock.
    if (step.locationLabelIsManual) {
      // Empty is meaningful author intent too: clearing a printed location in
      // the legacy/editor surface must not resurrect source POI/place text on
      // the next regenerate. Country identity remains available separately in
      // StoryHeaderBlock and can still drive flags/geography without forcing a
      // visible location line back onto the page.
      return fallback ?? '';
    }

    final normalizedTitle = _comparisonKey(title);
    final parts = <String>[];

    void addUnique(String? raw, {bool skipWhenTitle = false}) {
      final value = raw?.trim();
      if (value == null || value.isEmpty) return;
      final key = _comparisonKey(value);
      if (skipWhenTitle && key == normalizedTitle) return;
      if (parts.any((item) => _comparisonKey(item) == key)) return;
      parts.add(value);
    }

    // Specific POI first, then broader place, then country. If neither source
    // exists, preserve a previously authored display location as the fallback.
    addUnique(poi, skipWhenTitle: true);
    addUnique(place, skipWhenTitle: true);
    if (parts.isEmpty) addUnique(fallback, skipWhenTitle: true);
    addUnique(countryName, skipWhenTitle: true);
    return parts.join(' · ');
  }

  String? _firstNonEmpty(Iterable<String?> values) {
    for (final raw in values) {
      final value = raw?.trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  String _comparisonKey(String value) => value.trim().toLowerCase();
}
