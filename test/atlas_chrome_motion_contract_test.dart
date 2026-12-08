import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Atlas chrome uses bounded compositor-friendly motion', () {
    final html = File('assets/globe/index.html').readAsStringSync();
    final dart = File(
      'lib/features/globe/presentation/globe3d_screen.dart',
    ).readAsStringSync();

    expect(html, contains('@keyframes stats-dock-enter'));
    expect(html, contains('@keyframes stat-item-enter'));
    expect(html, contains("classList.toggle('atlas-active', _isActive)"));
    expect(html, isNot(contains('id="atlas-topbar"')));
    expect(html, isNot(contains('id="atlas-browse-btn"')));
    expect(html, isNot(contains('id="atlas-search-btn"')));
    expect(html, isNot(contains('class="atlas-action"')));
    expect(html, isNot(contains('card-handle')));
    expect(html, isNot(contains('card-copy')));
    expect(html, contains('card-metrics'));
    expect(html, isNot(contains('placeCount')));
    expect(html, contains('background: #1f1e1a;'));
    expect(html, contains('translate3d('));
    expect(
      html,
      contains(
        'animation-delay: calc(var(--stat-index, 0) * var(--motion-stagger-step))',
      ),
    );
    expect(html, contains("setMotionTime('--motion-stagger-step'"));
    expect(html, contains('}, _spatialStandardDurationMs);'));
    expect(html, isNot(contains('}, 230);')));
    expect(dart, contains('scheme.toBridgePayload()'));
    expect(html, contains('html.reduce-motion *'));
    expect(html, isNot(contains('animation-iteration-count: infinite')));

    expect(dart, contains('Widget _atlasCornerAction'));
    expect(dart, contains('const SizedBox(width: 10)'));
    expect(dart, contains('Icons.format_list_bulleted_rounded'));
    expect(dart, contains('Icons.search_rounded'));
    expect(dart, isNot(contains('const Offset(0, 0.095238)')));
  });
}
