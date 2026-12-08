import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('country_surface_truth.tsv', () {
    test('covers the locked 10-country benchmark set', () async {
      final rows = await _loadRows();
      final countries = rows.map((row) => row.countryCode).toSet();

      expect(
        countries,
        containsAll(<String>[
          'TR',
          'US',
          'CA',
          'FR',
          'ES',
          'DE',
          'GB',
          'PL',
          'RU',
          'CN',
        ]),
      );
    });

    test('contains all 81 Turkish admin1 region rows', () async {
      final rows = await _loadRows();
      final trRegionRows = rows
          .where(
            (row) =>
                row.countryCode == 'TR' &&
                row.kind == 'region' &&
                row.expectedAction == 'show',
          )
          .toList(growable: false);

      expect(trRegionRows, hasLength(81));
      expect(trRegionRows.any((row) => row.label == 'Hatay'), isTrue);
      expect(trRegionRows.any((row) => row.label == 'Kocaeli'), isTrue);
      expect(trRegionRows.any((row) => row.label == 'Sakarya'), isTrue);
    });

    test('contains Turkish hide rows for leaked anchor-city labels', () async {
      final rows = await _loadRows();
      final trHideLabels = rows
          .where(
            (row) =>
                row.countryCode == 'TR' &&
                row.kind == 'city' &&
                row.expectedAction == 'hide',
          )
          .map((row) => row.label.toLowerCase())
          .toList(growable: false);

      expect(trHideLabels.length, greaterThanOrEqualTo(5));
      expect(trHideLabels.any((label) => label.contains('antakya')), isTrue);
      expect(trHideLabels.any((label) => label.contains('zmit')), isTrue);
      expect(trHideLabels.any((label) => label.contains('adapaz')), isTrue);
    });
  });
}

Future<List<_TruthRow>> _loadRows() async {
  final raw = await File('tool/data/country_surface_truth.tsv').readAsString();
  return const LineSplitter()
      .convert(raw)
      .skip(1)
      .where((line) => line.trim().isNotEmpty)
      .map((line) {
        final columns = line.split('\t');
        return _TruthRow(
          countryCode: columns[0].trim().toUpperCase(),
          label: columns[1].trim(),
          kind: columns[2].trim(),
          expectedAction: columns.length >= 7
              ? columns[4].trim()
              : columns[3].trim(),
        );
      })
      .toList(growable: false);
}

class _TruthRow {
  final String countryCode;
  final String label;
  final String kind;
  final String expectedAction;

  const _TruthRow({
    required this.countryCode,
    required this.label,
    required this.kind,
    required this.expectedAction,
  });
}
