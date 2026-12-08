import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/import/presentation/import_memories_screen.dart';

void main() {
  final imageBytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9Y9J2aQAAAAASUVORK5CYII=',
  );

  Widget host({
    required String assetId,
    required ImportAssetPreviewLoader loader,
  }) => MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: 80,
        height: 80,
        child: ImportAssetPreviewById(assetId: assetId, loader: loader),
      ),
    ),
  );

  testWidgets('late asset A thumbnail cannot paint a reused asset B tile', (
    tester,
  ) async {
    final pending = <String, Completer<Uint8List?>>{
      'a': Completer<Uint8List?>(),
      'b': Completer<Uint8List?>(),
    };
    Future<Uint8List?> loader(String assetId) => pending[assetId]!.future;

    await tester.pumpWidget(host(assetId: 'a', loader: loader));
    await tester.pumpWidget(host(assetId: 'b', loader: loader));
    pending['a']!.complete(imageBytes);
    await tester.pump();

    expect(find.byKey(const ValueKey('import-preview-image:a')), findsNothing);
    expect(
      find.byKey(const ValueKey('import-preview-loading:b')),
      findsOneWidget,
    );

    pending['b']!.complete(imageBytes);
    await tester.pump();
    await tester.pump();
    expect(
      find.byKey(const ValueKey('import-preview-image:b')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('import-preview-image:a')), findsNothing);
  });

  testWidgets(
    'a failed/empty A result does not survive a successful B update',
    (tester) async {
      final pending = <String, Completer<Uint8List?>>{
        'a': Completer<Uint8List?>(),
        'b': Completer<Uint8List?>(),
      };
      Future<Uint8List?> loader(String assetId) => pending[assetId]!.future;

      await tester.pumpWidget(host(assetId: 'a', loader: loader));
      await tester.pumpWidget(host(assetId: 'b', loader: loader));
      pending['a']!.complete(null);
      pending['b']!.complete(imageBytes);
      await tester.pump();
      await tester.pump();

      expect(
        find.byKey(const ValueKey('import-preview-image:b')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('import-preview-image:a')),
        findsNothing,
      );
    },
  );

  testWidgets('rapid A to B to C only accepts C and ignores disposed state', (
    tester,
  ) async {
    final pending = <String, Completer<Uint8List?>>{
      'a': Completer<Uint8List?>(),
      'b': Completer<Uint8List?>(),
      'c': Completer<Uint8List?>(),
    };
    Future<Uint8List?> loader(String assetId) => pending[assetId]!.future;

    await tester.pumpWidget(host(assetId: 'a', loader: loader));
    await tester.pumpWidget(host(assetId: 'b', loader: loader));
    await tester.pumpWidget(host(assetId: 'c', loader: loader));
    pending['a']!.complete(imageBytes);
    pending['b']!.complete(imageBytes);
    pending['c']!.complete(imageBytes);
    await tester.pump();
    await tester.pump();
    expect(
      find.byKey(const ValueKey('import-preview-image:c')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('import-preview-image:a')), findsNothing);
    expect(find.byKey(const ValueKey('import-preview-image:b')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
    'rebuilding the same asset does not start another thumbnail load',
    (tester) async {
      var loads = 0;
      Future<Uint8List?> loader(String _) async {
        loads += 1;
        return imageBytes;
      }

      await tester.pumpWidget(host(assetId: 'a', loader: loader));
      await tester.pump();
      await tester.pumpWidget(host(assetId: 'a', loader: loader));
      await tester.pump();
      expect(loads, 1);
      expect(
        find.byKey(const ValueKey('import-preview-image:a')),
        findsOneWidget,
      );
    },
  );
}
