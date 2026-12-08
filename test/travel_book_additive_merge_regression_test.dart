import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/services/backup_service.dart';
import 'package:travel_archive/core/services/restore_service.dart';
import 'package:travel_archive/core/utils/id_generator.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_page_spec.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final mode in [
    'regenerated',
    'manual',
    'manualBoundary',
    'empty',
    'unchanged',
    'shorter',
  ]) {
    final manual = mode == 'manual' || mode == 'manualBoundary';
    test('Travel Book $mode backup round trip and repeated import', () async {
      final dir = await Directory.systemTemp.createTemp('book_merge_');
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(() async {
        await db.close();
        await dir.delete(recursive: true);
      });
      final project = IdGenerator.uuid();
      final oldId = IdGenerator.uuid();
      final newId = IdGenerator.uuid();
      await db.travelBookDao.insertProject(
        TravelBookProjectsCompanion.insert(
          id: project,
          title: 'Book',
          themeId: 'modernMagazine',
          localeTag: 'en',
          createdAt: 100,
          updatedAt: 100,
        ),
      );
      Future<void> page(String id, int number, bool isManual) =>
          db.travelBookDao.insertPages([
            TravelBookPagesCompanion.insert(
              id: id,
              projectId: project,
              pageNumber: number,
              pageKind: 'memory',
              templateId: 'memoryStoryOpener',
              isManual: Value(isManual),
              specJson: TravelBookPageSpec(
                pageKind: TravelBookPageKind.memory,
                templateId: TravelBookTemplateId.memoryStoryOpener,
                blocks: [TextBlock(field: 'title', generatedValue: id)],
              ).toJsonString(),
              createdAt: 100,
              updatedAt: 100,
            ),
          ]);
      await page(oldId, 3, manual);
      final laterId = IdGenerator.uuid();
      await page(laterId, 4, false);
      final archive = await BackupService(
        database: db,
        documentsDirectoryProvider: () async => dir,
        temporaryDirectoryProvider: () async => dir,
        appVersionProvider: () async => 'test',
      ).exportBackup();
      expect(archive.success, isTrue, reason: archive.error);
      if (mode == 'empty') {
        await db.customStatement('DELETE FROM travel_book_pages');
      } else if (mode != 'unchanged') {
        await db.customStatement('DELETE FROM travel_book_pages WHERE id = ?', [
          oldId,
        ]);
        await page(newId, 3, manual);
        if (mode == 'manualBoundary') {
          await db.customStatement(
            "UPDATE travel_book_pages SET page_kind = 'back', template_id = 'closingReflection', spec_json = ?, page_number = 2 WHERE id = ?",
            [
              TravelBookPageSpec(
                pageKind: TravelBookPageKind.back,
                templateId: TravelBookTemplateId.closingReflection,
                blocks: [TextBlock(field: 'title', generatedValue: laterId)],
              ).toJsonString(),
              laterId,
            ],
          );
        }
        if (mode == 'shorter') {
          await db.customStatement(
            'DELETE FROM travel_book_pages WHERE id = ?',
            [laterId],
          );
        }
      }
      final expectedIds = mode == 'empty' || mode == 'unchanged'
          ? [oldId, laterId]
          : manual
          ? [newId, oldId, laterId]
          : mode == 'shorter'
          ? [newId]
          : [newId, laterId];
      final restore = RestoreService(
        documentsDirectoryProvider: () async => dir,
        temporaryDirectoryProvider: () async => dir,
      );
      for (var i = 0; i < 2; i++) {
        final prepared = await restore.prepareBackup(archive.filePath!);
        try {
          final result = await restore.mergePreparedBackup(
            prepared,
            database: db,
          );
          expect(result.success, isTrue, reason: result.error);
        } finally {
          await prepared.dispose();
        }
        final pages = await db.travelBookDao.getPagesByProject(project);
        expect(pages.length, expectedIds.length);
        expect(pages.map((p) => p.pageNumber).toSet().length, pages.length);
        expect(pages.map((p) => p.id).toList(), expectedIds);
        expect(
          pages.map((p) => p.pageNumber).toList(),
          List.generate(expectedIds.length, (i) => i + 3),
        );
        for (final page in pages) {
          final spec = TravelBookPageSpec.fromJsonString(page.specJson);
          expect(spec.pageKind.name, page.pageKind);
          expect(spec.templateId.name, page.templateId);
        }
        final titles = pages
            .map((p) => TravelBookPageSpec.fromJsonString(p.specJson))
            .map((s) => (s.blocks.single as TextBlock).generatedValue)
            .toList();
        expect(titles, expectedIds);
      }
    });
  }
}
