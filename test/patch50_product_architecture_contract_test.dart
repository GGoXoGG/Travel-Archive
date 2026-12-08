import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _source(String path) => File(path).readAsStringSync();

void main() {
  group('Patch 50 product architecture contracts', () {
    test('Archive owns durable content while On This Day stays on Home', () {
      final archive = _source(
        'lib/features/memories/presentation/memories_screen.dart',
      );
      final home = _source('lib/features/home/presentation/home_screen.dart');

      expect(archive, contains("context.push('/feed')"));
      expect(archive, contains("context.push('/gallery')"));
      expect(archive, contains("context.push('/trips')"));
      expect(archive, contains("context.push('/travel-books')"));
      expect(archive, contains("context.push('/stats')"));
      expect(archive, isNot(contains("context.push('/on-this-day')")));
      expect(home, contains('data.onThisDayMemories.isNotEmpty'));
      expect(home, contains("context.push('/on-this-day')"));
    });

    test('public create route replaces quick-memory terminology safely', () {
      final router = _source('lib/app/router.dart');
      final entry = _source(
        'lib/features/memory/application/create_memory_entry_flow.dart',
      );

      expect(router, contains("path: '/create-memory'"));
      expect(router, contains("path: '/quick-memory'"));
      expect(
        router,
        contains("redirect: (context, state) => '/create-memory'"),
      );
      expect(entry, contains("CreateMemoryAction.search => '/create-memory'"));
      expect(entry, isNot(contains("'/search?selectPoi=1&createMemory=1'")));
      expect(entry, contains("'/nearby?createMemory=1'"));
      expect(entry, contains("'/globe?createMemory=1'"));
    });

    test('Travel Book creation uses durable multi-source specifications', () {
      final router = _source('lib/app/router.dart');
      final sourcePicker = _source(
        'lib/features/travel_book_v2/presentation/travel_book_source_picker_screen.dart',
      );
      final studioWizard = _source(
        'lib/features/travel_book_v2/presentation/travel_book_studio_wizard.dart',
      );
      final sourceService = _source(
        'lib/features/travel_book_v2/application/travel_book_source_service.dart',
      );
      final projectService = _source(
        'lib/features/travel_book_v2/application/travel_book_project_service.dart',
      );

      expect(router, contains("path: '/travel-book/new'"));
      expect(router, contains('TravelBookSourcePickerScreen'));
      expect(sourceService, contains('TravelBookSourceKind.dateRange'));
      expect(sourceService, contains('TravelBookSourceKind.place'));
      expect(sourceService, contains('TravelBookSourceKind.selectedMemories'));
      expect(sourceService, isNot(contains('insertTrip(')));
      expect(
        sourcePicker,
        contains('TravelBookCreationProgress(currentIndex: 0)'),
      );
      expect(
        studioWizard,
        contains('TravelBookCreationProgress(currentIndex: _step + 1)'),
      );
      expect(sourcePicker, isNot(contains('_MemorySourceSelectionScreen')));
      expect(projectService, contains('sourceSnapshotJson: Value('));
      expect(
        projectService,
        contains(
          "sourceState: Value(persistedSource.isTrip ? 'linked' : 'snapshot')",
        ),
      );
    });

    test('Editor V3 presents the book before primary and advanced tools', () {
      final overview = _source(
        'lib/features/travel_book_v2/presentation/editor/travel_book_editor_overview.dart',
      );
      final polarsteps = _source(
        'lib/features/travel_book_v2/presentation/editor/travel_book_editor_polarsteps_body.dart',
      );

      expect(
        overview.indexOf('TravelBookBookViewerStage'),
        lessThan(overview.indexOf('TravelBookEditorActionCard')),
      );
      expect(
        overview.indexOf('TravelBookEditorActionCard'),
        lessThan(overview.indexOf('TravelBookEditorHeroCard')),
      );
      expect(
        polarsteps.indexOf('TravelBookGeneratedPreviewStrip'),
        lessThan(polarsteps.indexOf('travelBookEditorPrimaryToolsTitle')),
      );
      expect(
        polarsteps.indexOf('travelBookEditorPrimaryToolsTitle'),
        lessThan(polarsteps.indexOf('travelBookEditorAdvancedEditing')),
      );
    });

    test(
      'Share Map keeps customization inline with anchored export actions',
      () {
        final share = _source(
          'lib/features/share_map/presentation/share_map_screen.dart',
        );

        expect(share, contains('Widget _primaryActions()'));
        expect(share, contains('label: l10n.shareMapSave'));
        expect(share, contains('label: l10n.shareMapShare'));
        expect(share, contains('Widget _inlineControlsPanel()'));
        expect(share, contains('_updateManualCustomization'));
        expect(
          share.indexOf('child: _inlineControlsPanel()'),
          lessThan(share.indexOf('child: _primaryActions()')),
        );
      },
    );

    test('About and cloud-save release surfaces remain explicit', () {
      final router = _source('lib/app/router.dart');
      final about = _source(
        'lib/features/settings/presentation/about_screen.dart',
      );
      final backup = _source(
        'lib/features/home/presentation/backup_screen.dart',
      );
      final handoff = _source(
        'lib/features/home/application/backup_file_handoff.dart',
      );

      expect(router, contains("path: '/about'"));
      expect(about, contains('aboutHeroTitle'));
      expect(about, contains('aboutHeroBody'));
      expect(about, contains('aboutNoTrackingTitle'));
      expect(about, contains('aboutOfflineFirstTitle'));
      expect(about, contains('aboutDataStorageTitle'));
      expect(about, contains('aboutPrivacyPolicy'));
      expect(about, contains('aboutOpenSourceLicenses'));
      expect(about, contains('AppLicensesScreen'));
      expect(
        backup,
        contains('onTap: _loadingEstimate ? null : _createEncryptedBackup'),
      );
      expect(backup, contains('FilePicker.getDirectoryPath'));
      expect(backup, contains('SharePlus.instance.share'));
      expect(backup, isNot(contains('source.readAsBytes()')));
      expect(backup, contains('persistBackupFileAtomically'));
      expect(handoff, contains('source.openRead().pipe'));
      expect(handoff, contains('.part-'));
      expect(handoff, contains('sourceLength != partialLength'));
      expect(backup, contains('FilePicker.pickFile(type: FileType.any)'));
      expect(backup, contains('FilePicker.pickFile'));
    });
  });
}
