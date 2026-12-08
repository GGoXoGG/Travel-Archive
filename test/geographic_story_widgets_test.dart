import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('guide hero keeps media clean and delegates details to the viewer', () {
    final widgets = File(
      'lib/core/widgets/geographic_story_widgets.dart',
    ).readAsStringSync();

    expect(widgets, isNot(contains('Icons.open_in_full_rounded')));
    expect(widgets, isNot(contains("'Commons'")));
    expect(widgets, isNot(contains('onAttribution')));
    expect(widgets, contains('InkWell(onTap: widget.onTap)'));
  });

  test(
    'guide presents one progress model instead of duplicate metric cards',
    () {
      final guide = File(
        'lib/features/geographic_info/presentation/'
        'geographic_information_screen.dart',
      ).readAsStringSync();
      final widgets = File(
        'lib/core/widgets/geographic_story_widgets.dart',
      ).readAsStringSync();

      expect(guide, contains('GeographicProgressCard('));
      expect(guide, isNot(contains('GeographicMetricStrip(')));
      expect(
        widgets,
        contains(r"'$title: $safeVisited / $safeTotal $unitLabel'"),
      );
      expect(widgets, contains('LinearProgressIndicator('));
      expect(widgets, isNot(contains('Icons.route_rounded')));
    },
  );

  test(
    'guide story is readable with fixed chrome and adaptive support pane',
    () {
      final guide = File(
        'lib/features/geographic_info/presentation/'
        'geographic_information_screen.dart',
      ).readAsStringSync();
      final widgets = File(
        'lib/core/widgets/geographic_story_widgets.dart',
      ).readAsStringSync();

      expect(widgets, contains('_ReadableStoryBody(body: body)'));
      expect(widgets, isNot(contains('maxLines: 5')));
      expect(widgets, isNot(contains('readMoreLabel')));
      expect(widgets, isNot(contains('Icons.auto_stories_outlined')));
      expect(guide, contains('geographicInfoEntityGuideTitle(title)'));
      expect(guide, contains('geographicInfoCountryDestinationsAction(title)'));
      expect(guide, contains('geographicInfoDestinationPlacesAction(title)'));
      expect(guide, contains('final twoPane ='));
      expect(guide, contains('class _GuideScrollRegion'));
      expect(guide, contains('class _GuideActions'));
      expect(guide, contains('class _GuideStickyExplore'));
      expect(guide, contains('Icons.map_outlined'));
      expect(guide, isNot(contains('AnimatedSlide(')));
      expect(guide, contains('PositionedDirectional('));
    },
  );
}
