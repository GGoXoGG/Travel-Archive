import 'dart:convert';
import 'dart:io';

const locales = <String>['en', 'tr', 'de', 'es', 'fr', 'pt', 'ja', 'ko', 'zh'];

const importKeys = <String>{
  'importPromiseTitle',
  'importPromiseBody',
  'importTrustReview',
  'importTrustDuplicates',
  'importTrustExistingSafe',
  'importChooseSource',
  'importSourceSystemTitle',
  'importSourceSystemSubtitle',
  'importSourceLibraryTitle',
  'importSourceLibrarySubtitle',
  'importSourceFilesTitle',
  'importSourceFilesSubtitle',
  'importPrivateProcessingNote',
  'importHistoryAction',
  'importHistoryTitle',
  'importHistoryEmpty',
  'importHistorySummary',
  'importHistoryUndone',
  'importLibraryAccessTitle',
  'importLibraryAccessBody',
  'importDateRangeAction',
  'importSelectAlbumAction',
  'importPhotoSelectionSemantic',
  'importAnalysisTitle',
  'importAnalysisBody',
  'importAnalysisProgress',
  'importPreviewTitle',
  'importPreviewBody',
  'importSummaryMemories',
  'importSummaryNewPhotos',
  'importSummaryDuplicates',
  'importSummaryStorage',
  'importGroupingTitle',
  'importGroupingHelp',
  'importGroupingEvents',
  'importGroupingDays',
  'importGroupingIndividual',
  'importDestinationTitle',
  'importNoTrip',
  'importNeedsAttention',
  'importLowConfidenceDates',
  'importMissingLocations',
  'importUnsupportedItems',
  'importPlannedMemories',
  'importExistingSafeBody',
  'importGroupPhotoCount',
  'importEditMemoryTitle',
  'importMemoryTitleLabel',
  'importMemoryDateLabel',
  'importUseSuggestedPlace',
  'importActionCount',
  'importProgressTitle',
  'importCommitProgress',
  'importCancelMeaning',
  'importCompleteTitle',
  'importPartialTitle',
  'importCompleteSummary',
  'importDuplicatesSkipped',
  'importFailedItems',
  'importViewMemories',
  'importUndoAction',
  'importUndoing',
  'importUndoComplete',
  'importUndoProtected',
  'importMoreAction',
  'importErrorTooMany',
  'importErrorTotalTooLarge',
  'importErrorBusy',
  'importErrorGeneric',
  'importErrorStorageUnknown',
  'importErrorStorageInsufficient',
};

Set<String> placeholders(String message) => RegExp(
  r'\{([A-Za-z][A-Za-z0-9_]*)(?=[},])',
).allMatches(message).map((match) => match.group(1)!).toSet();

String placeholderType(String name) => name == 'selected' ? 'bool' : 'int';

void main() {
  final sourceFile = File('lib/l10n/app_en.arb');
  final source = Map<String, dynamic>.from(
    jsonDecode(sourceFile.readAsStringSync()) as Map,
  );
  for (final locale in locales) {
    final file = File('lib/l10n/app_$locale.arb');
    final arb = Map<String, dynamic>.from(
      jsonDecode(file.readAsStringSync()) as Map,
    );
    final sourceKeys = source.keys
        .where((key) => !key.startsWith('@') && key != '@@locale')
        .toSet();
    for (final key in sourceKeys) {
      arb.putIfAbsent(key, () => source[key]);
      final message = source[key] as String;
      final names = placeholders(message);
      arb.putIfAbsent('@$key', () {
        final sourceMetadata = source['@$key'];
        if (sourceMetadata is Map) {
          return Map<String, dynamic>.from(sourceMetadata);
        }
        final metadata = <String, dynamic>{
          'description': importKeys.contains(key)
              ? 'Memory Map Import Memories message: $key.'
              : 'Memory Map UI message: $key.',
        };
        if (names.isNotEmpty) {
          metadata['placeholders'] = <String, dynamic>{
            for (final name in names)
              name: <String, dynamic>{
                'type': placeholderType(name),
                'description': 'Value for $key.$name.',
                'example': name == 'selected' ? 'true' : '2',
              },
          };
        }
        return metadata;
      });
      final metadata = Map<String, dynamic>.from(arb['@$key'] as Map);
      metadata['description'] =
          (metadata['description'] as String?)?.trim().isNotEmpty == true
          ? metadata['description']
          : (importKeys.contains(key)
                ? 'Memory Map Import Memories message: $key.'
                : 'Memory Map UI message: $key.');
      if (names.isNotEmpty) {
        final sourceMetadata = source['@$key'];
        final sourcePlaceholders = sourceMetadata is Map
            ? sourceMetadata['placeholders']
            : null;
        final current = metadata['placeholders'] is Map
            ? Map<String, dynamic>.from(metadata['placeholders'] as Map)
            : <String, dynamic>{};
        metadata['placeholders'] = <String, dynamic>{
          for (final name in names)
            name: () {
              final sourceField = sourcePlaceholders is Map
                  ? sourcePlaceholders[name]
                  : null;
              final currentField = current[name];
              final field = <String, dynamic>{
                if (sourceField is Map)
                  ...Map<String, dynamic>.from(sourceField),
                if (currentField is Map)
                  ...Map<String, dynamic>.from(currentField),
              };
              field['type'] =
                  (field['type'] as String?)?.trim().isNotEmpty == true
                  ? field['type']
                  : placeholderType(name);
              field['description'] =
                  (field['description'] as String?)?.trim().isNotEmpty == true
                  ? field['description']
                  : 'Value for $key.$name.';
              field['example'] =
                  (field['example'] as String?)?.trim().isNotEmpty == true
                  ? field['example']
                  : (name == 'selected' ? 'true' : '2');
              return field;
            }(),
        };
      }
      arb['@$key'] = metadata;
    }
    file.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(arb)}\n',
    );
  }
}
