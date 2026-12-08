import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_pdf_export_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_pdf_font_loader.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_photo_metrics_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_project_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'support/vnext_geo_package_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('TravelBookPdfExportService reliability', () {
    late AppDatabase db;
    late Directory root;
    late TravelBookProjectService projects;
    late TravelBookPdfExportService service;
    late VNextTestGeoHarness geo;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      root = await Directory.systemTemp.createTemp('travel_book_pdf_patch5_');
      geo = await openVNextTestGeoHarness(db);
      projects = TravelBookProjectService(
        dao: db.travelBookDao,
        sourceService: TravelBookSourceService(
          db,
          db.tripDao,
          geoRepositoryLoader: () async => geo.repository,
        ),
        photoMetricsService: TravelBookPhotoMetricsService(db.travelBookDao),
      );
      service = TravelBookPdfExportService(
        dao: db.travelBookDao,
        projectService: projects,
        fontLoader: const TravelBookPdfFontLoader(),
        documentsDirectoryProvider: () async => root,
        temporaryDirectoryProvider: () async => root,
      );
    });

    tearDown(() async {
      await projects.dispose();
      await geo.close();
      await db.close();
      await root.delete(recursive: true);
    });

    test(
      'cancelled PDF stops before project/font/render work begins',
      () async {
        final cancellation = OperationCancellationToken()..cancel();
        await expectLater(
          service.buildPdfBytes(
            'missing-project',
            cancellationToken: cancellation,
          ),
          throwsA(isA<OperationCancelledException>()),
        );
        cancellation.dispose();
      },
    );

    test('startup recovery removes only PDF staging files', () async {
      final books = Directory('${root.path}/travel_books');
      await books.create(recursive: true);
      final partial = File('${books.path}/book.pdf.partial');
      final complete = File('${books.path}/book.pdf');
      final temporaryPartial = File('${root.path}/share.pdf.partial');
      await partial.writeAsString('partial');
      await complete.writeAsString('complete');
      await temporaryPartial.writeAsString('partial');

      expect(await service.cleanupPartialOutputs(), 2);
      expect(await partial.exists(), isFalse);
      expect(await temporaryPartial.exists(), isFalse);
      expect(await complete.readAsString(), 'complete');
    });

    test(
      'system save cancellation creates no fallback PDF and permits retry',
      () async {
        await _seedExportableProject(db);
        final originalPicker = FilePickerPlatform.instance;
        final picker = _SavePicker();
        FilePickerPlatform.instance = picker;
        final cancellation = OperationCancellationToken();
        try {
          await expectLater(
            service.saveProjectPdf('pdf-book', cancellationToken: cancellation),
            throwsA(isA<OperationCancelledException>()),
          );
          expect(cancellation.isCancelled, isTrue);
          expect(
            await Directory('${root.path}/travel_books').exists(),
            isFalse,
          );
          picker.destination = Uri.parse('file:///chosen/book.pdf');
          await service.saveProjectPdf('pdf-book');
          expect(picker.calls, 2);
          expect(
            await Directory('${root.path}/travel_books').exists(),
            isFalse,
          );
        } finally {
          FilePickerPlatform.instance = originalPicker;
          await cancellation.dispose();
        }
      },
    );

    test('direct builds are single-flight per project', () async {
      await _seedExportableProject(db);
      final first = service.buildPdfBytes('pdf-book');
      await expectLater(
        service.buildPdfBytes('pdf-book'),
        throwsA(
          isA<TravelBookExportException>().having(
            (error) => error.code,
            'code',
            TravelBookExportFailureCode.exportAlreadyRunning,
          ),
        ),
      );
      expect((await first).take(4), [37, 80, 68, 70]);
    });

    test(
      'page-boundary cancellation releases ownership and retry succeeds',
      () async {
        await _seedExportableProject(db);
        final cancellation = OperationCancellationToken();
        await expectLater(
          service.buildPdfBytes(
            'pdf-book',
            cancellationToken: cancellation,
            onProgress: (progress) {
              if (progress > 0.38 && progress < 1) cancellation.cancel();
            },
          ),
          throwsA(isA<OperationCancelledException>()),
        );
        expect(
          (await db.travelBookDao.getProject('pdf-book'))?.status,
          'ready',
        );
        expect((await service.buildPdfBytes('pdf-book')).take(4), [
          37,
          80,
          68,
          70,
        ]);
        await cancellation.dispose();
      },
    );

    test(
      'real PDF build writes an atomic final file with monotonic progress',
      () async {
        await _seedExportableProject(db);
        final progress = <double>[];
        final bytes = await service.buildPdfBytes(
          'pdf-book',
          onProgress: progress.add,
        );
        expect(bytes.take(4), [37, 80, 68, 70]); // %PDF
        expect(progress, isNotEmpty);
        expect(progress, orderedEquals([...progress]..sort()));

        final samples = <int>[];
        for (var iteration = 0; iteration < 5; iteration += 1) {
          final watch = Stopwatch()..start();
          final benchmarkBytes = await service.buildPdfBytes('pdf-book');
          watch.stop();
          expect(benchmarkBytes.take(4), [37, 80, 68, 70]);
          samples.add(watch.elapsedMilliseconds);
        }
        final sortedSamples = [...samples]..sort();
        // This is intentionally emitted as raw evidence. CI records it without
        // turning variable host timing into a flaky pass/fail threshold.
        debugPrint(
          'PATCH5_PDF_BENCHMARK_MS runs=$samples '
          'median=${sortedSamples[2]} min=${sortedSamples.first} '
          'max=${sortedSamples.last}',
        );

        final file = await service.createTempSharePdf('pdf-book');
        expect(await file.exists(), isTrue);
        expect(
          file.uri.pathSegments.last,
          matches(
            RegExp(r'^travel-archive-reliability-book-\d{8}-\d{6}\.pdf$'),
          ),
        );
        expect(await File('${file.path}.partial').exists(), isFalse);
      },
    );
  });
}

class _SavePicker extends FilePickerPlatform {
  Uri? destination;
  int calls = 0;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    Function(FilePickerStatus)? onFileSaving,
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    calls++;
    expect(bytes.take(4), [37, 80, 68, 70]);
    return destination;
  }
}

Future<void> _seedExportableProject(AppDatabase db) async {
  const spec = TravelBookPageSpec(
    pageKind: TravelBookPageKind.cover,
    templateId: TravelBookTemplateId.coverHero,
    blocks: [TextBlock(field: 'title', generatedValue: 'Reliability Book')],
  );
  final summarySpec = TravelBookPageSpec(
    pageKind: TravelBookPageKind.summary,
    templateId: TravelBookTemplateId.summaryEditorial,
    blocks: [SummaryEditorialBlock.fromJson(const <String, dynamic>{})],
  );
  await db
      .into(db.travelBookProjects)
      .insert(
        TravelBookProjectsCompanion.insert(
          id: 'pdf-book',
          sourceTripId: const Value(null),
          title: 'Reliability Book',
          themeId: TravelBookThemeId.minimal.name,
          formatId: Value(TravelBookFormatId.polarstepsLandscape297x210.name),
          themeColorId: Value(TravelBookThemeColorId.oceanBlue.name),
          localeTag: 'en',
          status: Value(TravelBookStatus.ready.name),
          createdAt: 1,
          updatedAt: 1,
        ),
      );
  await db
      .into(db.travelBookPages)
      .insert(
        TravelBookPagesCompanion.insert(
          id: 'pdf-cover',
          projectId: 'pdf-book',
          pageNumber: 0,
          pageKind: spec.pageKind.name,
          templateId: spec.templateId.name,
          specJson: spec.toJsonString(),
          createdAt: 1,
          updatedAt: 1,
        ),
      );
  await db
      .into(db.travelBookPages)
      .insert(
        TravelBookPagesCompanion.insert(
          id: 'pdf-summary',
          projectId: 'pdf-book',
          pageNumber: 1,
          pageKind: summarySpec.pageKind.name,
          templateId: summarySpec.templateId.name,
          specJson: summarySpec.toJsonString(),
          createdAt: 1,
          updatedAt: 1,
        ),
      );
}
