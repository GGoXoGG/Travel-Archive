import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/dashboard_providers.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/operations/reversible_operation.dart';
import 'package:travel_archive/core/services/backup_service.dart';
import 'package:travel_archive/features/home/presentation/backup_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

void main() {
  for (final fail in [false, true]) {
    testWidgets(
      'restore picker ${fail ? 'failure' : 'cancellation'} allows retry without starting restore',
      (tester) async {
        final previous = FilePickerPlatform.instance;
        final picker = _RestorePickerFake(fail: fail);
        FilePickerPlatform.instance = picker;
        addTearDown(() => FilePickerPlatform.instance = previous);
        final l10n = await MemoryMapLocalizations.delegate.load(
          const Locale('en'),
        );
        await tester.pumpWidget(_testApp());
        await tester.pumpAndSettle();
        final restore = find.text(l10n.backupRestoreButton);
        await tester.scrollUntilVisible(
          restore,
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        for (var attempt = 1; attempt <= 2; attempt++) {
          await tester.tap(restore);
          await tester.pumpAndSettle();
          expect(picker.calls, attempt);
          expect(picker.type, FileType.any);
          expect(picker.extensions, isNull);
          expect(find.byType(AlertDialog), findsNothing);
          expect(find.text(l10n.backupRestoreStarting), findsNothing);
          expect(tester.takeException(), isNull);
          // Let the transient error notice disappear before retrying the
          // button underneath it; pumpAndSettle does not advance timers.
          await tester.pump(const Duration(seconds: 10));
          await tester.pumpAndSettle();
        }
      },
    );
  }

  for (final locale in MemoryMapLocalizations.supportedLocales) {
    testWidgets('backup passes selected app language ${locale.languageCode}', (
      tester,
    ) async {
      final service = _BackupServiceFake();
      final l10n = await MemoryMapLocalizations.delegate.load(locale);
      await tester.pumpWidget(_testApp(locale: locale, backupService: service));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(l10n.backupPlainZipTitle));
      await tester.tap(find.text(l10n.backupPlainZipTitle));
      await tester.pumpAndSettle();
      expect(service.receivedFileNameLabel, l10n.backupFileNameLabel);
    });
  }

  testWidgets(
    'backup screen presents local creation before destructive restore',
    (tester) async {
      await tester.pumpWidget(_testApp());
      await tester.pumpAndSettle();

      expect(find.text('Backup'), findsOneWidget);
      expect(tester.widget<Text>(find.text('Backup')).style?.fontSize, 22);
      expect(find.text('Backup contents'), findsOneWidget);
      expect(
        find.text(
          'Your memories, photos, trips, and Travel Books are included in one backup.',
        ),
        findsOneWidget,
      );
      expect(find.text('18.4 MB'), findsOneWidget);
      expect(find.text('3 Travel Books'), findsOneWidget);
      expect(find.text('Save to your cloud or files'), findsNothing);
      expect(find.text('Create encrypted backup'), findsOneWidget);
      expect(find.text('Create an unencrypted ZIP'), findsOneWidget);
      expect(find.text('Database'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Create an unencrypted ZIP')).dy,
        lessThan(tester.getTopLeft(find.text('Create encrypted backup')).dy),
      );

      await tester.scrollUntilVisible(
        find.text('Restore from backup'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Restore from backup'), findsOneWidget);
      expect(find.text('Restore from backup'), findsOneWidget);
    },
  );

  testWidgets('completed backup offers a persistent save before sharing', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Create encrypted backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create encrypted backup'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), 'correct horse battery staple');
    await tester.enterText(fields.at(1), 'correct horse battery staple');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Backup created'), findsOneWidget);
    expect(find.text('memory_map_backup_20260724.mmbak'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Save to Files'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Save to Files'), findsOneWidget);
    expect(find.text('Share backup'), findsOneWidget);
    expect(find.text('Create a new backup'), findsNothing);
  });

  testWidgets('backup screen survives 200 percent text', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: _testApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Backup contents'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Create an unencrypted ZIP'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Create an unencrypted ZIP'), findsOneWidget);
  });

  testWidgets('password dialog remains usable above the keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create encrypted backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create encrypted backup'));
    await tester.pumpAndSettle();

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Continue'), findsOneWidget);
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    expect(
      tester.getRect(fields.at(1)).top,
      greaterThan(tester.getRect(fields.at(0)).bottom + 4),
    );
  });

  testWidgets('Turkish backup options use the requested privacy copy', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp(locale: const Locale('tr')));
    await tester.pumpAndSettle();

    expect(find.text('42 fotoğraf'), findsOneWidget);
    expect(find.text('3 seyahat kitabı'), findsOneWidget);
    expect(find.text('42 dosya'), findsNothing);
    expect(
      find.text(
        'Tüm anıların, fotoğrafların, gezilerin ve seyahat kitapların yedekte yer alır.',
      ),
      findsOneWidget,
    );
    expect(find.text('Veritabanı'), findsNothing);
    expect(
      find.text('Dosyaya erişen herkes yedeğin içeriğini okuyabilir.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Parolayı unutursan yedeğe erişemezsin. Dosyayı saklayan hizmetler ve parolayı bilmeyen hiç kimse içeriğini göremez.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'Turkish backup failure never renders the English service error',
    (tester) async {
      const rawError = 'The backup could not be completed safely.';
      await tester.pumpWidget(
        _testApp(
          locale: const Locale('tr'),
          backupService: _FailingBackupService(rawError),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Şifresiz ZIP oluştur'));
      await tester.pumpAndSettle();

      expect(find.text(rawError), findsNothing);
      expect(find.text('Yedek oluşturulamadı. Tekrar dene.'), findsOneWidget);
    },
  );
}

Widget _testApp({
  Locale locale = const Locale('en'),
  BackupService? backupService,
}) => ProviderScope(
  overrides: [
    backupServiceProvider.overrideWithValue(
      backupService ?? _BackupServiceFake(),
    ),
  ],
  child: MaterialApp(
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    locale: locale,
    localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
    supportedLocales: MemoryMapLocalizations.supportedLocales,
    home: const BackupScreen(),
  ),
);

class _BackupServiceFake extends BackupService {
  String? receivedFileNameLabel;
  @override
  Future<BackupSizeEstimate> estimateBackupSize() async {
    return const BackupSizeEstimate(
      rawBytes: 24000000,
      estimatedBytes: 18400000,
      photoCount: 42,
      travelBookCount: 3,
      sizeFormatted: '18.4 MB',
    );
  }

  @override
  Future<BackupResult> exportBackup({
    String fileNameLabel = 'my_backup',
    void Function(String status, double progress)? onProgress,
    OperationCancellationToken? cancellationToken,
  }) async {
    receivedFileNameLabel = fileNameLabel;
    onProgress?.call('Adding database...', 0.4);
    onProgress?.call('Backup complete!', 1);
    return const BackupResult(
      success: true,
      outcome: BackupOutcome.completed,
      filePath: '/tmp/memory_map_backup_20260724.zip',
      fileName: 'memory_map_backup_20260724.zip',
      sizeFormatted: '18.4 MB',
      photoCount: 42,
    );
  }

  @override
  Future<BackupResult> exportEncryptedBackup({
    String fileNameLabel = 'my_backup',
    required String password,
    void Function(String status, double progress)? onProgress,
    OperationCancellationToken? cancellationToken,
  }) async {
    onProgress?.call('Adding database...', 0.4);
    onProgress?.call('Backup complete!', 1);
    return const BackupResult(
      success: true,
      outcome: BackupOutcome.completed,
      filePath: '/tmp/memory_map_backup_20260724.mmbak',
      fileName: 'memory_map_backup_20260724.mmbak',
      sizeFormatted: '18.4 MB',
      photoCount: 42,
    );
  }

  @override
  Future<void> cleanupOldBackups({int keepCount = 3}) async {}
}

class _RestorePickerFake extends FilePickerPlatform {
  _RestorePickerFake({required this.fail});

  final bool fail;
  int calls = 0;
  FileType? type;
  List<String>? extensions;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    calls++;
    this.type = type;
    extensions = allowedExtensions;
    if (fail) throw PlatformException(code: 'picker_failed');
    return null;
  }
}

class _FailingBackupService extends _BackupServiceFake {
  _FailingBackupService(this.rawError);

  final String rawError;

  @override
  Future<BackupResult> exportBackup({
    String fileNameLabel = 'my_backup',
    void Function(String status, double progress)? onProgress,
    OperationCancellationToken? cancellationToken,
  }) async => BackupResult(success: false, error: rawError);
}
