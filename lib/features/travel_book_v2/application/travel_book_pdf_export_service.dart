import 'dart:io';

import 'package:drift/drift.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:slugify/slugify.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/travel_book_dao.dart';
import '../../../core/operations/reversible_operation.dart';
import '../domain/travel_book_editor_state.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_pdf_font_loader.dart';
import 'travel_book_color_utils.dart';
import 'travel_book_project_service.dart';
import 'travel_book_render_service.dart';

enum TravelBookExportFailureCode {
  invalidProject,
  missingMedia,
  corruptImage,
  unsupportedMedia,
  layoutFailure,
  renderingFailure,
  pdfFailure,
  filesystemFailure,
  exportAlreadyRunning,
}

class TravelBookExportException implements Exception {
  final TravelBookExportFailureCode code;
  final String safeMessage;

  const TravelBookExportException(this.code, this.safeMessage);

  @override
  String toString() => 'TravelBookExportException(${code.name}): $safeMessage';
}

class TravelBookPdfExportService {
  final TravelBookDao _dao;
  final TravelBookProjectService _projectService;
  final TravelBookPdfFontLoader _fontLoader;
  final Future<Directory> Function() _documentsDirectoryProvider;
  final Future<Directory> Function() _temporaryDirectoryProvider;
  final Set<String> _exportsInFlight = <String>{};

  TravelBookPdfExportService({
    required TravelBookDao dao,
    required TravelBookProjectService projectService,
    required TravelBookPdfFontLoader fontLoader,
    Future<Directory> Function()? documentsDirectoryProvider,
    Future<Directory> Function()? temporaryDirectoryProvider,
  }) : _dao = dao,
       _projectService = projectService,
       _fontLoader = fontLoader,
       _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory,
       _temporaryDirectoryProvider =
           temporaryDirectoryProvider ?? getTemporaryDirectory;

  Future<Uint8List> buildPdfBytes(
    String projectId, {
    OperationCancellationToken? cancellationToken,
    void Function(double progress)? onProgress,
  }) => _runExclusive(
    projectId,
    () => _buildPdfBytesUnlocked(
      projectId,
      cancellationToken: cancellationToken,
      onProgress: onProgress,
    ),
  );

  Future<Uint8List> _buildPdfBytesUnlocked(
    String projectId, {
    OperationCancellationToken? cancellationToken,
    void Function(double progress)? onProgress,
  }) async {
    cancellationToken?.throwIfCancelled();
    final loaded = await _loadProjectForExport(projectId);
    return _withExportStatus(projectId, () async {
      onProgress?.call(0.08);
      cancellationToken?.throwIfCancelled();
      await _logExportImagePreflight(loaded.specs);
      // Map rasters are deliberately built by the renderer one page at a
      // time. Retaining a byte list for every map page used to duplicate the
      // largest export assets before the PDF writer could consume them.
      cancellationToken?.throwIfCancelled();
      onProgress?.call(0.38);
      final fontAssets = await _fontLoader.loadForDocument(
        localeTag: loaded.project.localeTag,
        pages: loaded.specs,
      );

      final payload = <String, Object?>{
        'themeId': loaded.theme.id.name,
        'formatId': loaded.project.formatId,
        'themeColorId': loaded.project.themeColorId,
        'pageBackgroundColorHex': loaded.theme.colors.background,
        'textColorHex': loaded.theme.colors.textPrimary,
        'localeTag': loaded.project.localeTag,
        'pageSpecs': loaded.specs
            .map((spec) => spec.toJsonString())
            .toList(growable: false),
        'baseFont': fontAssets.baseFont,
        'boldFont': fontAssets.boldFont,
        'extraBoldFont': fontAssets.extraBoldFont,
        'displayFont': fontAssets.displayFont,
        'fallbackFonts': fontAssets.fallbackFonts,
      };

      // Some templates rasterize Canvas content and load fonts/assets through
      // Flutter services. Those APIs are bound to the app isolate; moving this
      // step to [compute] makes summary/editorial exports fail at runtime.
      late final Uint8List bytes;
      try {
        bytes = await _buildTravelBookPdf(
          payload,
          cancellationCheckpoint: cancellationToken?.throwIfCancelled,
          onPageProgress: (completed, total) {
            if (total <= 0) return;
            onProgress?.call(0.38 + (completed / total) * 0.57);
          },
        );
      } on OperationCancelledException {
        rethrow;
      } on TravelBookExportException {
        rethrow;
      } catch (_) {
        throw const TravelBookExportException(
          TravelBookExportFailureCode.pdfFailure,
          'The Travel Book PDF could not be assembled.',
        );
      }
      cancellationToken?.throwIfCancelled();
      onProgress?.call(1);
      return bytes;
    }, exportedRevision: loaded.project.generatedRevision);
  }

  Future<void> saveProjectPdf(
    String projectId, {
    OperationCancellationToken? cancellationToken,
    void Function(double progress)? onProgress,
  }) {
    return _runExclusive(projectId, () async {
      final project = await _requireProject(projectId);
      final bytes = await _buildPdfBytesUnlocked(
        projectId,
        cancellationToken: cancellationToken,
        onProgress: onProgress,
      );
      cancellationToken?.throwIfCancelled();
      final fileName = _pdfFileName(project.title);
      final savedUri = await FilePicker.saveFile(
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        mimeType: 'application/pdf',
        bytes: bytes,
      );
      // A null result means the system picker was cancelled. Do not create
      // an alternative file or let the editor report a successful save.
      if (savedUri == null) {
        cancellationToken?.cancel();
        throw const OperationCancelledException();
      }
    });
  }

  Future<File> createTempSharePdf(
    String projectId, {
    OperationCancellationToken? cancellationToken,
    void Function(double progress)? onProgress,
  }) {
    return _runExclusive(projectId, () async {
      final project = await _requireProject(projectId);
      final bytes = await _buildPdfBytesUnlocked(
        projectId,
        cancellationToken: cancellationToken,
        onProgress: onProgress,
      );
      final directory = await _temporaryDirectoryProvider();
      return _writePdf(
        directory: directory,
        projectTitle: project.title,
        bytes: bytes,
        cancellationToken: cancellationToken,
      );
    });
  }

  /// Startup recovery for cancelled/interrupted exports. Only `.partial`
  /// siblings created by this service are removed; completed PDFs and user
  /// chosen destinations are never scanned or changed.
  Future<int> cleanupPartialOutputs() async {
    final directories = <Directory>[
      Directory('${(await _documentsDirectoryProvider()).path}/travel_books'),
      await _temporaryDirectoryProvider(),
    ];
    var deleted = 0;
    for (final directory in directories) {
      if (!await directory.exists()) continue;
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is! File || !entity.path.endsWith('.pdf.partial')) continue;
        try {
          await entity.delete();
          deleted += 1;
        } on FileSystemException {
          // Leave a file that the OS currently owns for a later recovery run.
        }
      }
    }
    return deleted;
  }

  Future<T> _runExclusive<T>(
    String projectId,
    Future<T> Function() action,
  ) async {
    if (!_exportsInFlight.add(projectId)) {
      throw const TravelBookExportException(
        TravelBookExportFailureCode.exportAlreadyRunning,
        'A PDF export is already running for this Travel Book.',
      );
    }
    try {
      return await action();
    } finally {
      _exportsInFlight.remove(projectId);
    }
  }

  Future<T> _withExportStatus<T>(
    String projectId,
    Future<T> Function() action, {
    required int exportedRevision,
  }) async {
    await _dao.updateProject(
      projectId,
      TravelBookProjectsCompanion(
        status: Value(TravelBookStatus.exporting.name),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );

    try {
      final result = await action();
      await _restoreReadyStatus(projectId, exportedRevision: exportedRevision);
      return result;
    } catch (_) {
      await _restoreReadyStatus(projectId);
      rethrow;
    }
  }

  Future<void> _restoreReadyStatus(String projectId, {int? exportedRevision}) {
    return _dao.updateProject(
      projectId,
      TravelBookProjectsCompanion(
        status: Value(TravelBookStatus.ready.name),
        exportedRevision: exportedRevision == null
            ? const Value.absent()
            : Value(exportedRevision),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<_LoadedTravelBookExport> _loadProjectForExport(
    String projectId,
  ) async {
    await _projectService.flushPendingAutosaves();

    final project = await _requireProject(projectId);
    final pageRows = await _dao.getPagesByProject(projectId);
    if (pageRows.isEmpty) {
      throw const TravelBookExportException(
        TravelBookExportFailureCode.invalidProject,
        'The Travel Book has no pages to export.',
      );
    }

    final specs = [
      for (final page in pageRows)
        TravelBookPageSpec.fromJsonString(page.specJson),
    ];

    final baseTheme = resolveTravelBookThemePack(
      baseThemeId: TravelBookThemeId.values.byName(project.themeId),
      formatId: TravelBookFormatId.values.byName(project.formatId),
      themeColorId: TravelBookThemeColorId.values.byName(project.themeColorId),
    );
    final rawEditorState = project.editorStateJson;
    final settings = rawEditorState == null || rawEditorState.trim().isEmpty
        ? const TravelBookBookSettings()
        : TravelBookEditorState.fromJsonString(rawEditorState).settings;
    return _LoadedTravelBookExport(
      project: project,
      theme: withTravelBookPageColors(
        baseTheme,
        pageBackgroundColorHex: settings.pageBackgroundColorHex,
        textColorHex: settings.textColorHex,
        allowLowContrastText: settings.allowLowContrastText,
      ),
      specs: specs,
    );
  }

  Future<TravelBookProject> _requireProject(String projectId) async {
    final project = await _dao.getProject(projectId);
    if (project == null) {
      throw const TravelBookExportException(
        TravelBookExportFailureCode.invalidProject,
        'The Travel Book could not be found.',
      );
    }
    return project;
  }

  Future<File> _writePdf({
    required Directory directory,
    required String projectTitle,
    required Uint8List bytes,
    OperationCancellationToken? cancellationToken,
  }) async {
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    final file = await _nextAvailablePdfFile(
      directory: directory,
      projectTitle: projectTitle,
    );
    cancellationToken?.throwIfCancelled();
    final partial = File('${file.path}.partial');
    try {
      await partial.writeAsBytes(bytes, flush: true);
      cancellationToken?.throwIfCancelled();
      await partial.rename(file.path);
      return file;
    } on OperationCancelledException {
      if (await partial.exists()) await partial.delete();
      rethrow;
    } on FileSystemException {
      if (await partial.exists()) await partial.delete();
      throw const TravelBookExportException(
        TravelBookExportFailureCode.filesystemFailure,
        'The PDF could not be written to storage.',
      );
    } catch (_) {
      if (await partial.exists()) await partial.delete();
      rethrow;
    }
  }

  Future<File> _nextAvailablePdfFile({
    required Directory directory,
    required String projectTitle,
  }) async {
    final baseName = _pdfBaseName(projectTitle);

    var candidate = File('${directory.path}/$baseName.pdf');
    var suffix = 2;
    while (await candidate.exists()) {
      candidate = File('${directory.path}/$baseName-$suffix.pdf');
      suffix += 1;
    }
    return candidate;
  }

  String _pdfFileName(String projectTitle) =>
      '${_pdfBaseName(projectTitle)}.pdf';

  String _pdfBaseName(String projectTitle) {
    final slug = slugify(projectTitle, delimiter: '-').trim();
    final safeTitle = slug.isEmpty ? 'travel-book' : slug;
    final stamp = _exportTimestamp(DateTime.now());
    return 'travel-archive-$safeTitle-$stamp';
  }

  String _exportTimestamp(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');
    return '${value.year}'
        '${two(value.month)}'
        '${two(value.day)}-'
        '${two(value.hour)}'
        '${two(value.minute)}'
        '${two(value.second)}';
  }

  Future<void> _logExportImagePreflight(List<TravelBookPageSpec> specs) async {
    final report = await _TravelBookExportImagePreflight.fromSpecs(specs);
    if (report.isClean) return;

    debugPrint(
      '[TravelBookExport] image preflight: '
      '${report.originalMissing} original files missing, '
      '${report.thumbnailFallbacks} thumbnail fallbacks available, '
      '${report.missingAll} images missing entirely.',
    );
  }
}

class _TravelBookExportImagePreflight {
  final int originalMissing;
  final int thumbnailFallbacks;
  final int missingAll;

  const _TravelBookExportImagePreflight({
    required this.originalMissing,
    required this.thumbnailFallbacks,
    required this.missingAll,
  });

  bool get isClean => originalMissing == 0 && missingAll == 0;

  static Future<_TravelBookExportImagePreflight> fromSpecs(
    List<TravelBookPageSpec> specs,
  ) async {
    var originalMissing = 0;
    var thumbnailFallbacks = 0;
    var missingAll = 0;

    for (final block in specs.expand((spec) => spec.blocks)) {
      for (final photo in _photosFromBlock(block)) {
        final originalPath = photo.localPath.trim();
        final thumbnailPath = photo.thumbnailPath?.trim();
        final hasOriginalPath = originalPath.isNotEmpty;
        final hasThumbnailPath =
            thumbnailPath != null && thumbnailPath.isNotEmpty;
        final originalExists =
            hasOriginalPath && await File(originalPath).exists();
        final thumbnailExists =
            hasThumbnailPath && await File(thumbnailPath).exists();

        if (!originalExists) {
          originalMissing += 1;
          if (thumbnailExists) {
            thumbnailFallbacks += 1;
          } else {
            missingAll += 1;
          }
        }
      }
    }

    return _TravelBookExportImagePreflight(
      originalMissing: originalMissing,
      thumbnailFallbacks: thumbnailFallbacks,
      missingAll: missingAll,
    );
  }

  static Iterable<PhotoBlock> _photosFromBlock(
    TravelBookBlockSpec block,
  ) sync* {
    switch (block) {
      case PhotoBlock():
        yield block;
      case PhotoGridBlock():
        yield* block.photos;
      default:
        break;
    }
  }
}

class _LoadedTravelBookExport {
  final TravelBookProject project;
  final TravelBookThemePack theme;
  final List<TravelBookPageSpec> specs;

  const _LoadedTravelBookExport({
    required this.project,
    required this.theme,
    required this.specs,
  });
}

Future<Uint8List> _buildTravelBookPdf(
  Map<String, Object?> payload, {
  void Function()? cancellationCheckpoint,
  void Function(int completed, int total)? onPageProgress,
}) async {
  cancellationCheckpoint?.call();
  final specs = (payload['pageSpecs'] as List<Object?>)
      .cast<String>()
      .map(TravelBookPageSpec.fromJsonString)
      .toList(growable: false);
  final theme = withTravelBookPageColors(
    resolveTravelBookThemePack(
      baseThemeId: TravelBookThemeId.values.byName(
        payload['themeId'] as String,
      ),
      formatId: TravelBookFormatId.values.byName(payload['formatId'] as String),
      themeColorId: TravelBookThemeColorId.values.byName(
        payload['themeColorId'] as String,
      ),
    ),
    pageBackgroundColorHex: payload['pageBackgroundColorHex'] as String,
    textColorHex: payload['textColorHex'] as String,
    // The payload contains the already-resolved durable author intent. If the
    // author explicitly accepted low contrast, preserve that exact ink in the
    // export isolate instead of applying the legacy safety fallback twice.
    allowLowContrastText: true,
  );
  final rawSnapshots = payload['mapSnapshots'];
  final mapSnapshots = rawSnapshots is List<Object?>
      ? rawSnapshots
            .cast<Uint8List>()
            .map((bytes) => bytes.isEmpty ? null : bytes)
            .toList(growable: false)
      : null;
  final fallbackFonts = (payload['fallbackFonts'] as List<Object?>)
      .cast<Uint8List>()
      .map((bytes) => pw.Font.ttf(ByteData.sublistView(bytes)))
      .toList(growable: false);

  return const TravelBookRenderService().buildPdfBytes(
    pages: specs,
    theme: theme,
    localeTag: payload['localeTag'] as String,
    fonts: TravelBookPdfFontBundle(
      base: pw.Font.ttf(ByteData.sublistView(payload['baseFont'] as Uint8List)),
      bold: pw.Font.ttf(ByteData.sublistView(payload['boldFont'] as Uint8List)),
      extraBold: payload['extraBoldFont'] == null
          ? null
          : pw.Font.ttf(
              ByteData.sublistView(payload['extraBoldFont'] as Uint8List),
            ),
      display: pw.Font.ttf(
        ByteData.sublistView(payload['displayFont'] as Uint8List),
      ),
      fallback: fallbackFonts,
    ),
    pageFormat: travelBookLandscape297x210PageFormat,
    mapSnapshotBytesByPageIndex: mapSnapshots,
    cancellationCheckpoint: cancellationCheckpoint,
    onPageProgress: onPageProgress,
  );
}
