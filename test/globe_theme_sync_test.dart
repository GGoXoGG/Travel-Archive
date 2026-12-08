import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/globe/presentation/globe3d_screen.dart';

void main() {
  test('maps the active app brightness to the Globe WebView theme', () {
    expect(globeThemeForBrightness(Brightness.light), 'day');
    expect(globeThemeForBrightness(Brightness.dark), 'night');
  });
}
