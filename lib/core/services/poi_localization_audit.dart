import 'package:flutter/foundation.dart';

const _verbosePoiLocalizationAudit = bool.fromEnvironment(
  'POI_AUDIT_VERBOSE',
  defaultValue: false,
);

const poiLocalizationOutcomeBuckets = <String>{
  'cached_localized_name',
  'wikidata_label_found',
  'wikidata_alias_found',
  'wikipedia_title_found',
  'otm_localized_name_found',
  'canonical_fallback',
  'entity_not_matched',
};

class PoiLocalizationAuditRecord {
  final String locale;
  final String destinationId;
  final String destinationName;
  final String poiId;
  final String canonicalName;
  final String outcome;
  final bool writeSuccess;
  final bool readSuccess;
  final String finalDisplayName;
  final bool finalIsLocalized;
  final String sourcePath;
  final String? localizedDbName;

  const PoiLocalizationAuditRecord({
    required this.locale,
    required this.destinationId,
    required this.destinationName,
    required this.poiId,
    required this.canonicalName,
    required this.outcome,
    required this.writeSuccess,
    required this.readSuccess,
    required this.finalDisplayName,
    required this.finalIsLocalized,
    required this.sourcePath,
    this.localizedDbName,
  });
}

class PoiLocalizationAuditBatch {
  final String destinationId;
  final String destinationName;
  final String locale;
  int totalPoisSeen;
  int totalLocalizedRowsForLocale;
  int rowsWrittenDuringRun;
  int rowsReadDuringRun;
  int duplicateLocaleRows;
  final Map<String, PoiLocalizationAuditRecord> records;

  PoiLocalizationAuditBatch({
    required this.destinationId,
    required this.destinationName,
    required this.locale,
    this.totalPoisSeen = 0,
    this.totalLocalizedRowsForLocale = 0,
    this.rowsWrittenDuringRun = 0,
    this.rowsReadDuringRun = 0,
    this.duplicateLocaleRows = 0,
    Map<String, PoiLocalizationAuditRecord>? records,
  }) : records = records ?? <String, PoiLocalizationAuditRecord>{};

  Iterable<PoiLocalizationAuditRecord> get values => records.values;

  Map<String, int> outcomeCounts() {
    final counts = <String, int>{
      for (final bucket in poiLocalizationOutcomeBuckets) bucket: 0,
    };
    for (final record in values) {
      counts.update(record.outcome, (value) => value + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  int get anyLocalizedNameFoundCount =>
      values.where((record) => record.finalIsLocalized).length;

  int get canonicalShownCount =>
      values.where((record) => !record.finalIsLocalized).length;

  int get writeSuccessCount =>
      values.where((record) => record.writeSuccess).length;

  int get readSuccessCount =>
      values.where((record) => record.readSuccess).length;

  List<PoiLocalizationAuditRecord> sampleBucket(
    String bucket, {
    int limit = 5,
  }) {
    return values
        .where((record) => record.outcome == bucket)
        .take(limit)
        .toList(growable: false);
  }
}

class PoiLocalizationAuditSession {
  final Map<String, PoiLocalizationAuditBatch> _batches =
      <String, PoiLocalizationAuditBatch>{};

  PoiLocalizationAuditBatch batch({
    required String destinationId,
    required String destinationName,
    required String locale,
  }) {
    final key = _batchKey(destinationId, locale);
    return _batches.putIfAbsent(
      key,
      () => PoiLocalizationAuditBatch(
        destinationId: destinationId,
        destinationName: destinationName,
        locale: locale,
      ),
    );
  }

  Iterable<PoiLocalizationAuditBatch> get batches => _batches.values;

  void beginBatch({
    required String destinationId,
    required String destinationName,
    required String locale,
    int? totalPoisSeen,
  }) {
    final batchRef = batch(
      destinationId: destinationId,
      destinationName: destinationName,
      locale: locale,
    );
    if (totalPoisSeen != null) {
      batchRef.totalPoisSeen = totalPoisSeen;
    }
  }

  void markTotalPoisSeen({
    required String destinationId,
    required String destinationName,
    required String locale,
    required int totalPoisSeen,
  }) {
    batch(
      destinationId: destinationId,
      destinationName: destinationName,
      locale: locale,
    ).totalPoisSeen = totalPoisSeen;
  }

  void markDbStats({
    required String destinationId,
    required String destinationName,
    required String locale,
    required int totalLocalizedRowsForLocale,
    required int rowsWrittenDuringRun,
    required int rowsReadDuringRun,
    required int duplicateLocaleRows,
  }) {
    final batchRef = batch(
      destinationId: destinationId,
      destinationName: destinationName,
      locale: locale,
    );
    batchRef.totalLocalizedRowsForLocale = totalLocalizedRowsForLocale;
    batchRef.rowsWrittenDuringRun = rowsWrittenDuringRun;
    batchRef.rowsReadDuringRun = rowsReadDuringRun;
    batchRef.duplicateLocaleRows = duplicateLocaleRows;
  }

  void record(PoiLocalizationAuditRecord record) {
    final batchRef = batch(
      destinationId: record.destinationId,
      destinationName: record.destinationName,
      locale: record.locale,
    );
    batchRef.records[record.poiId] = record;
    if (_verbosePoiLocalizationAudit) {
      debugPrint(
        '[POI LOC] locale=${record.locale} destination=${record.destinationName} '
        'poi=${record.poiId} outcome=${record.outcome} '
        'write=${record.writeSuccess ? 1 : 0} read=${record.readSuccess ? 1 : 0} '
        'final=${record.finalIsLocalized ? 'localized' : 'canonical'} '
        'path=${record.sourcePath}',
      );
    }
  }

  String renderReport() {
    final buffer = StringBuffer();
    for (final batch in batches) {
      final counts = batch.outcomeCounts();
      buffer.writeln(
        '[POI LOC SUMMARY] destination=${batch.destinationName} locale=${batch.locale} total=${batch.totalPoisSeen}',
      );
      for (final bucket in poiLocalizationOutcomeBuckets) {
        buffer.writeln('$bucket=${counts[bucket] ?? 0}');
      }
      buffer.writeln('db_write_success=${batch.writeSuccessCount}');
      buffer.writeln('db_read_success=${batch.readSuccessCount}');
      buffer.writeln(
        'any_localized_name_found=${batch.anyLocalizedNameFoundCount}',
      );
      buffer.writeln('canonical_display_count=${batch.canonicalShownCount}');
      buffer.writeln(
        'total_rows_per_locale=${batch.totalLocalizedRowsForLocale}',
      );
      buffer.writeln('duplicate_locale_rows=${batch.duplicateLocaleRows}');

      for (final bucket in const ['canonical_fallback', 'entity_not_matched']) {
        final samples = batch.sampleBucket(bucket);
        if (samples.isEmpty) continue;
        buffer.writeln(
          '[POI LOC EXAMPLES] destination=${batch.destinationName} locale=${batch.locale} bucket=$bucket',
        );
        for (final sample in samples) {
          buffer.writeln(
            '  poi=${sample.poiId} canonical="${sample.canonicalName}" '
            'localized="${sample.localizedDbName ?? ''}" final="${sample.finalDisplayName}" '
            'path=${sample.sourcePath}',
          );
        }
      }
    }
    return buffer.toString();
  }

  static String _batchKey(String destinationId, String locale) =>
      '$destinationId::$locale';
}

class PoiLocalizationAudit {
  static PoiLocalizationAuditSession? current;

  static void clear() {
    current = null;
  }
}
