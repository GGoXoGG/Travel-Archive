import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _editorRootPath =
    'lib/features/travel_book_v2/presentation/travel_book_editor_screen.dart';
const _editorModuleDirectory =
    'lib/features/travel_book_v2/presentation/editor';

const _expectedEditorModules = <String>{
  'travel_book_editor_add_page_flow.dart',
  'travel_book_editor_book_stage.dart',
  'travel_book_editor_closing_page.dart',
  'travel_book_cover_color_picker.dart',
  'travel_book_editor_data.dart',
  'travel_book_editor_overview.dart',
  'travel_book_editor_overview_widgets.dart',
  'travel_book_editor_page_list_tile.dart',
  'travel_book_editor_page_preview.dart',
  'travel_book_editor_polarsteps_body.dart',
  'travel_book_editor_step_media.dart',
  'travel_book_editor_support.dart',
  'travel_book_editor_diagnostics.dart',
  'travel_book_book_settings_panel.dart',
  'travel_book_memory_pages_sheet.dart',
  'travel_book_studio_body.dart',
  'travel_book_studio_edit_sheets.dart',
  'travel_book_storyboard_sheet.dart',
};

String _source(String path) => File(path).readAsStringSync();

List<File> _editorModules() {
  return Directory(_editorModuleDirectory)
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList(growable: false);
}

void _expectNoModuleCycles(List<File> modules) {
  final modulePaths = {for (final file in modules) file.absolute.path};
  final dependencies = <String, Set<String>>{};
  final importPattern = RegExp(r"import '([^']+)';");

  for (final module in modules) {
    final resolvedImports = <String>{};
    for (final match in importPattern.allMatches(module.readAsStringSync())) {
      final importUri = match.group(1)!;
      if (importUri.contains(':')) continue;
      final importedPath = module.absolute.uri.resolve(importUri).toFilePath();
      if (modulePaths.contains(importedPath)) {
        resolvedImports.add(importedPath);
      }
    }
    dependencies[module.absolute.path] = resolvedImports;
  }

  final visiting = <String>{};
  final visited = <String>{};
  void visit(String path) {
    expect(
      visiting,
      isNot(contains(path)),
      reason: 'Provider/editor presentation module cycle includes $path.',
    );
    if (!visited.add(path)) return;
    visiting.add(path);
    for (final dependency in dependencies[path] ?? const <String>{}) {
      visit(dependency);
    }
    visiting.remove(path);
  }

  for (final module in modules) {
    visit(module.absolute.path);
  }
}

void main() {
  group('Travel Book editor presentation architecture', () {
    test('keeps the route-facing editor constructor and a small host', () {
      final root = File(_editorRootPath);
      final source = root.readAsStringSync();
      final router = _source('lib/app/router.dart');

      expect(root.readAsLinesSync(), hasLength(lessThanOrEqualTo(800)));
      expect(
        source,
        contains('class TravelBookEditorScreen extends ConsumerStatefulWidget'),
      );
      expect(
        source,
        contains(
          'const TravelBookEditorScreen({super.key, required this.projectId})',
        ),
      );
      expect(router, contains('TravelBookEditorScreen('));
      expect(router, contains("state.pathParameters['projectId']"));
    });

    test(
      'uses independent presentation libraries without root imports or parts',
      () {
        final modules = _editorModules();
        expect(
          modules.map((file) => file.uri.pathSegments.last).toSet(),
          _expectedEditorModules,
        );
        for (final module in modules) {
          expect(
            module.readAsLinesSync(),
            hasLength(lessThanOrEqualTo(1900)),
            reason:
                '${module.path} should remain a cohesive presentation module.',
          );
        }

        final allSources = [
          _source(_editorRootPath),
          ...modules.map((file) => file.readAsStringSync()),
        ];
        for (final source in allSources) {
          expect(source, isNot(contains('part of ')));
          expect(
            source,
            isNot(matches(RegExp(r'^\s*part\s+', multiLine: true))),
          );
        }
        for (final module in modules) {
          final source = module.readAsStringSync();
          expect(source, isNot(contains('travel_book_editor_screen.dart')));
        }
        _expectNoModuleCycles(modules);
      },
    );

    test('keeps editor projections in a narrow, explicit provider manifest', () {
      final data = _source(
        '$_editorModuleDirectory/travel_book_editor_data.dart',
      );
      final allSources = [
        _source(_editorRootPath),
        ..._editorModules().map((file) => file.readAsStringSync()),
      ];
      const manifest = <({String legacyName, String name, String declaration})>[
        (
          legacyName: '_travelBookProjectProvider',
          name: 'travelBookEditorProjectProvider',
          declaration:
              'StreamProvider.autoDispose\n    .family<TravelBookProject?, String>',
        ),
        (
          legacyName: '_travelBookProjectPagesProvider',
          name: 'travelBookEditorPagesProvider',
          declaration:
              'StreamProvider.autoDispose\n    .family<List<TravelBookPage>, String>',
        ),
        (
          legacyName: '_travelBookEditorSourceProvider',
          name: 'travelBookEditorSourceProvider',
          declaration:
              'StreamProvider.autoDispose\n    .family<TravelBookEditorSourceData, String>',
        ),
        (
          legacyName: '_travelBookPolarstepsEditorStateProvider',
          name: 'travelBookPolarstepsEditorStateProvider',
          declaration:
              'StreamProvider.autoDispose\n    .family<TravelBookEditorState, String>',
        ),
      ];

      for (final item in manifest) {
        expect(data, contains('final ${item.name} = ${item.declaration}'));
        expect(
          allSources.where((source) => source.contains('final ${item.name} =')),
          hasLength(1),
          reason: '${item.name} must have one owner.',
        );
        expect(
          _source(_editorRootPath),
          isNot(contains(item.legacyName)),
          reason: '${item.legacyName} was replaced by the manifest entry.',
        );
      }
    });

    test(
      'keeps data and support modules free of a hidden editor controller',
      () {
        final data = _source(
          '$_editorModuleDirectory/travel_book_editor_data.dart',
        );
        final support = _source(
          '$_editorModuleDirectory/travel_book_editor_support.dart',
        );

        for (final forbidden in const [
          'showTravelBookExportSheet',
          'showTravelBookAddPageFlow',
          'AppFeedback',
          'OperationCancellationToken',
          'Navigator.',
          'context.go(',
          'setState(',
        ]) {
          expect(data, isNot(contains(forbidden)), reason: forbidden);
        }
        for (final forbidden in const [
          'WidgetRef',
          'AppFeedback',
          'Navigator.',
          'context.go(',
          'await ',
        ]) {
          expect(support, isNot(contains(forbidden)), reason: forbidden);
        }
      },
    );

    test('captures projection dependencies before async table updates', () {
      final data = _source(
        '$_editorModuleDirectory/travel_book_editor_data.dart',
      );
      final sourceProjection = data.substring(
        data.indexOf('final travelBookEditorSourceProvider'),
        data.indexOf('final travelBookPolarstepsEditorStateProvider'),
      );
      final stateProjection = data.substring(
        data.indexOf('final travelBookPolarstepsEditorStateProvider'),
      );

      expect(
        sourceProjection,
        contains(
          'final projectService = ref.watch(travelBookProjectServiceProvider);',
        ),
      );
      expect(
        sourceProjection,
        contains(
          'final sourceService = ref.watch(travelBookSourceServiceProvider);',
        ),
      );
      expect(
        sourceProjection,
        contains('final travelBookDao = ref.watch(travelBookDaoProvider);'),
      );
      expect(
        sourceProjection,
        isNot(
          contains(
            'Future<TravelBookEditorSourceData> load() async {\n        final project = await ref',
          ),
        ),
      );
      expect(
        stateProjection,
        contains('Future<TravelBookEditorState?> load() async'),
      );
      expect(
        stateProjection,
        contains('projectService.getProject(projectId) == null'),
      );
      expect(
        stateProjection,
        contains('return await projectService.getEditorState(projectId)'),
      );
      expect(stateProjection, isNot(contains('load: () => ref')));
    });

    test('keeps typed add-page results presentation-only', () {
      final source = _source(
        '$_editorModuleDirectory/travel_book_editor_add_page_flow.dart',
      );
      final resultDeclarations = source.substring(
        source.indexOf('sealed class TravelBookAddPageResult'),
        source.indexOf('enum _TravelBookAddPageAction'),
      );

      expect(resultDeclarations, contains('final String pageId;'));
      expect(resultDeclarations, contains('TravelBookAddPageCancelled'));
      for (final forbidden in const [
        'BuildContext',
        'WidgetRef',
        'Widget',
        'VoidCallback',
        'AppFeedback',
      ]) {
        expect(
          resultDeclarations,
          isNot(contains(forbidden)),
          reason: forbidden,
        );
      }
    });

    test(
      'preserves the add-page operation boundary in the host coordinator',
      () {
        final root = _source(_editorRootPath);
        final start = root.indexOf('Future<String?> _addManualPage(');
        final end = root.indexOf('\n  @override\n  Widget build(', start);
        final action = root.substring(start, end);

        final busyStart = action.indexOf('setState(() => _addingPage = true)');
        final create = action.indexOf('showTravelBookAddPageFlow');
        final resultCheck = action.indexOf(
          'result is! TravelBookAddPageCreated',
        );
        final success = action.indexOf('AppFeedback.showStatus');
        final failure = action.indexOf('} catch (error, stackTrace) {');
        final errorFeedback = action.indexOf('AppFeedback.showStatus', failure);
        final finallyBlock = action.indexOf('} finally {');
        final busyEnd = action.indexOf('setState(() => _addingPage = false)');

        expect(busyStart, greaterThanOrEqualTo(0));
        expect(create, greaterThan(busyStart));
        expect(resultCheck, greaterThan(create));
        expect(success, greaterThan(resultCheck));
        expect(errorFeedback, greaterThan(failure));
        expect(finallyBlock, greaterThan(errorFeedback));
        expect(busyEnd, greaterThan(finallyBlock));
      },
    );

    test('flushes the pending closing draft before leaving the editor', () {
      final root = _source(_editorRootPath);
      final start = root.indexOf('Future<void> _leaveEditor() async {');
      final end = root.indexOf(
        'Future<void> _refreshEditorDraftAfterGenerate(',
        start,
      );
      final leaveEditor = root.substring(start, end);

      expect(leaveEditor, contains('await _flushEditorSession()'));
      expect(
        leaveEditor,
        contains('setState(() => _pendingClosingSettings = null)'),
      );
      expect(
        leaveEditor.indexOf('await _flushEditorSession()'),
        lessThan(leaveEditor.indexOf('context.canPop()')),
      );
    });

    test(
      'studio uses a canvas filmstrip and contextual tools without modes',
      () {
        final studio = _source(
          '$_editorModuleDirectory/travel_book_studio_body.dart',
        );
        expect(studio, contains('class _EditorStage'));
        expect(studio, contains('class _PageFilmstrip'));
        expect(studio, contains('class _ContextTools'));
        expect(studio, contains('Icons.undo_rounded'));
        expect(studio, contains('Icons.redo_rounded'));
        expect(studio, contains('Icons.ios_share_rounded'));
        expect(studio, contains('travelBookExportSharePdf'));
        expect(studio, isNot(contains('TravelBookPreviewScreen')));
        expect(studio, isNot(contains('PopupMenuButton<_StudioHeaderAction>')));
        expect(studio, isNot(contains('_TravelBookStudioTab')));
      },
    );

    test('ordinary memory photo tools never open a cross-memory picker', () {
      final studio = _source(
        '$_editorModuleDirectory/travel_book_studio_body.dart',
      );
      final coverStart = studio.indexOf('Future<void> _chooseCoverPhoto(');
      final coverEnd = studio.indexOf('Future<void> _chooseCoverBackground(');
      final memoryMoves = studio.indexOf('Future<void> _movePhoto(');
      final coverEditor = studio.substring(coverStart, coverEnd);
      final memoryPhotoActions = studio.substring(memoryMoves);

      expect(coverStart, greaterThan(0));
      expect(coverEnd, greaterThan(coverStart));
      expect(memoryMoves, greaterThan(coverEnd));
      expect(coverEditor, contains('source.photosByMemory.values'));
      expect(coverEditor, contains('showTravelBookPhotoPicker('));
      expect(memoryPhotoActions, isNot(contains('showTravelBookPhotoPicker(')));
      expect(memoryPhotoActions, contains('replaceStepPhotoPlan'));
    });

    test(
      'memory content editor leaves location owned by the source memory',
      () {
        final studio = _source(
          '$_editorModuleDirectory/travel_book_studio_body.dart',
        );
        final editSheets = _source(
          '$_editorModuleDirectory/travel_book_studio_edit_sheets.dart',
        );
        final editorStart = editSheets.indexOf(
          'Future<TravelBookMemoryTextResult?> '
          'showTravelBookMemoryTextEditor',
        );
        final editorEnd = editSheets.indexOf(
          'Future<TravelBookCoverConfig?> showTravelBookCoverTextEditor',
        );
        expect(editorStart, greaterThan(0));
        expect(editorEnd, greaterThan(editorStart));
        final memoryEditor = editSheets.substring(editorStart, editorEnd);

        expect(memoryEditor, isNot(contains('travelBookEditLocation')));
        expect(studio, isNot(contains('service.updateMemoryLocationLabel(')));
      },
    );

    test('small page previews use elevation instead of a page frame', () {
      final support = _source(
        '$_editorModuleDirectory/travel_book_editor_support.dart',
      );
      final studio = _source(
        '$_editorModuleDirectory/travel_book_studio_body.dart',
      );
      final organizer = _source(
        '$_editorModuleDirectory/travel_book_storyboard_sheet.dart',
      );

      expect(support, contains('class TravelBookPageThumbnailWell'));
      expect(support, contains('boxShadow:'));
      expect(studio, contains('TravelBookPageThumbnailWell('));
      expect(organizer, contains('TravelBookPageThumbnailWell('));
    });

    test('flushes autosaves when the app leaves the active lifecycle', () {
      final root = _source(_editorRootPath);
      expect(root, contains('with WidgetsBindingObserver'));
      expect(root, contains('AppLifecycleState.paused'));
      expect(root, contains('AppLifecycleState.detached'));
      expect(root, contains('unawaited(_flushEditorSession())'));
      expect(root, contains('.flushPendingAutosaves(scheduleRetry: true)'));
    });

    test('uses one studio for every persisted book format', () {
      final root = _source(_editorRootPath);
      expect(root, contains('return TravelBookStudioBody('));
      expect(root, isNot(contains('return TravelBookEditorOverview(')));
      expect(root, isNot(contains('isPolarstepsLike')));
    });

    test('keeps the closing-page editor keyed at its composition boundary', () {
      final polarsteps = _source(
        '$_editorModuleDirectory/travel_book_editor_polarsteps_body.dart',
      );
      expect(
        polarsteps,
        contains("const ValueKey('travel-book-closing-page-editor')"),
      );
      expect(polarsteps, contains('TravelBookClosingPageEditorCard('));
    });

    test(
      'deletes individual pages directly instead of sending them to Trash',
      () {
        final editor = _source(_editorRootPath);
        final inspector = _source(
          'lib/features/travel_book_v2/presentation/travel_book_page_inspector.dart',
        );

        for (final source in <String>[editor, inspector]) {
          expect(source, contains('travelBookProjectServiceProvider'));
          expect(source, contains('.deletePage('));
          expect(source, isNot(contains('.removePage(')));
          expect(source, isNot(contains('.restorePage(')));
        }
      },
    );
  });
}
