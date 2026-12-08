import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/performance/performance_diagnostics.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    PerformanceDiagnostics.resetForTesting(enabled: true, displayHz: 120);
  });

  test('dynamic route values and query values never enter the report', () {
    PerformanceDiagnostics.routeChanged(
      '/country/TR/destination/secret-destination-id/info?token=secret&mode=full',
      navigation: 'push',
    );

    final session = PerformanceDiagnostics.snapshot()['session']! as Map;
    expect(
      session['currentRoute'],
      '/country/:id/destination/:id/info?mode&token',
    );
    final encoded = jsonEncode(PerformanceDiagnostics.snapshot());
    expect(encoded, isNot(contains('secret-place-id')));
    expect(encoded, isNot(contains('token=secret')));
  });

  test('sensitive fields are redacted while bounded dimensions survive', () {
    PerformanceDiagnostics.instant(
      'test',
      'privacy',
      fields: const <String, Object?>{
        'poiId': 'private-id',
        'latitude': 41.0,
        'url': 'https://private.example',
        'rowCount': 7,
        'candidateCount': 11,
        'outcome': 'ready',
      },
    );

    final events = PerformanceDiagnostics.snapshot()['events']! as List;
    final fields = (events.last as Map)['fields'] as Map;
    expect(fields['poiId'], '<REDACTED>');
    expect(fields['latitude'], '<REDACTED>');
    expect(fields['url'], '<REDACTED>');
    expect(fields['rowCount'], 7);
    expect(fields['candidateCount'], 11);
    expect(fields['outcome'], 'ready');
  });

  test('spans aggregate and frame percentiles honor the physical budget', () {
    final first = PerformanceDiagnostics.begin('database', 'select');
    first.finish(fields: const <String, Object?>{'rowCount': 3});
    final second = PerformanceDiagnostics.begin('database', 'select');
    second.finish(error: StateError('synthetic'));

    PerformanceDiagnostics.recordFrameForTesting(
      uiUs: 4000,
      rasterUs: 5000,
      totalUs: 7000,
    );
    PerformanceDiagnostics.recordFrameForTesting(
      uiUs: 9000,
      rasterUs: 6000,
      totalUs: 10000,
    );

    final report = PerformanceDiagnostics.snapshot();
    final aggregates = report['aggregates']! as Map;
    final select = aggregates['database.select'] as Map;
    expect(select['count'], 2);
    expect(select['failureCount'], 1);

    final frames = report['frames']! as Map;
    expect(frames['sampleCount'], 2);
    expect(frames['slowFrameCount'], 1);
    expect((frames['totalUs'] as Map)['worst'], 10000);
    expect((report['session']! as Map)['frameBudgetUs'], 8333);
  });

  test('flush atomically emits valid JSON', () async {
    final directory = await Directory.systemTemp.createTemp('mm-perf-test-');
    addTearDown(() => directory.delete(recursive: true));
    final report = File('${directory.path}/diagnostics/report.json');
    PerformanceDiagnostics.configureReportPath(report.path);
    PerformanceDiagnostics.instant('test', 'before_flush');

    await PerformanceDiagnostics.flush(reason: 'test');

    expect(await report.exists(), isTrue);
    expect(await File('${report.path}.tmp').exists(), isFalse);
    final decoded = jsonDecode(await report.readAsString()) as Map;
    expect(decoded['schema'], 1);
    expect(decoded['events'], isNotEmpty);
  });

  test('disabled collector is a no-op', () {
    PerformanceDiagnostics.resetForTesting(enabled: false);
    PerformanceDiagnostics.instant('test', 'ignored');
    PerformanceDiagnostics.begin('test', 'ignored').finish();
    expect((PerformanceDiagnostics.snapshot()['events']! as List), isEmpty);
  });
}
