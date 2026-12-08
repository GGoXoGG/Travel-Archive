import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Product-level visual evidence for every surface supplied during the UX
/// review. This registry deliberately lives in a test: adding, renaming or
/// silently dropping a reviewed surface must fail CI instead of narrowing the
/// redesign without notice.
void main() {
  test('every reviewed product surface has maintained UX evidence', () {
    final failures = <String>[];
    for (final surface in _reviewedSurfaces) {
      if (surface.evidence.isEmpty) {
        failures.add('${surface.name}: has no UX evidence');
      }

      for (final evidence in surface.evidence) {
        final source = File(evidence.testFile);
        if (!source.existsSync()) {
          failures.add('${surface.name}: missing ${evidence.testFile}');
          continue;
        }
        final sourceText = source.readAsStringSync();
        if (!sourceText.contains(evidence.token)) {
          failures.add(
            '${surface.name}: ${evidence.testFile} no longer contains '
            '`${evidence.token}`',
          );
        }

        final golden = evidence.golden;
        if (golden == null) continue;
        if (!File('test/goldens/$golden').existsSync()) {
          failures.add('${surface.name}: missing golden $golden');
        }
        if (!sourceText.contains('goldens/$golden')) {
          failures.add('${surface.name}: $golden is no longer asserted');
        }
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test('review registry keeps the full approved scope visible', () {
    expect(_reviewedSurfaces.length, greaterThanOrEqualTo(32));
    expect(
      _reviewedSurfaces.map((surface) => surface.name).toSet().length,
      _reviewedSurfaces.length,
      reason: 'Reviewed surface names must be unique',
    );
  });
}

const _reviewedSurfaces = <_ReviewedSurface>[
  _ReviewedSurface('Home — empty', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'Home first-use screen golden',
      'home_empty_360x800.png',
    ),
  ]),
  _ReviewedSurface('Home — populated and recent memories', [
    _Evidence('test/home_editorial_widgets_test.dart', 'HomeHeroMemoryCard'),
    _Evidence(
      'test/home_dashboard_refresh_coordinator_test.dart',
      'HomeDashboardRefreshCoordinator',
    ),
  ]),
  _ReviewedSurface('Archive root', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'Archive root screen golden',
      'archive_root_dark_430x932.png',
    ),
  ]),
  _ReviewedSurface('Memories library', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'Memories list empty screen golden',
      'memories_empty_430x932.png',
    ),
    _Evidence(
      'test/ui_batch1_memories_children_test.dart',
      'memory feed builds sample memories and keeps memory navigation',
    ),
    _Evidence.golden(
      'test/ui_batch1_memories_children_test.dart',
      'memory feed builds sample memories and keeps memory navigation',
      'memory_feed_populated_dark_430x932.png',
    ),
  ]),
  _ReviewedSurface('Memory detail', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'Memory detail content hierarchy golden',
      'memory_detail_430x932.png',
    ),
  ]),
  _ReviewedSurface('Memory create and edit', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'Memory create screen golden',
      'memory_create_430x932.png',
    ),
    _Evidence.golden(
      'test/ui_batch2_create_flow_test.dart',
      'memory edit with media visual baseline',
      'memory_edit_with_photo_dark_430x932.png',
    ),
  ]),
  _ReviewedSurface('Quick memory create', [
    _Evidence.golden(
      'test/ui_batch2_create_flow_test.dart',
      'quick add memory visual baseline',
      'quick_add_memory_dark_430x932.png',
    ),
  ]),
  _ReviewedSurface('Global create sheet', [
    _Evidence.golden(
      'test/ui_batch2_create_flow_test.dart',
      'create memory choice sheet visual baseline',
      'create_memory_sheet_dark_430x932.png',
    ),
  ]),
  _ReviewedSurface('Import — photo selection', [
    _Evidence.golden(
      'test/ui_batch2_create_flow_test.dart',
      'import selection keeps the create header geometry stable',
      'import_selection_430x932.png',
    ),
  ]),
  _ReviewedSurface('Import — location verification', [
    _Evidence(
      'test/import_gps_grouping_test.dart',
      'far-apart photo areas both contribute suggestions',
    ),
  ]),
  _ReviewedSurface('Gallery — empty and populated', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'Gallery empty screen golden',
      'gallery_empty_430x932.png',
    ),
    _Evidence.golden(
      'test/ui_batch1_memories_children_test.dart',
      'gallery preserves mixed photo ratios',
      'gallery_populated_dark_430x932.png',
    ),
  ]),
  _ReviewedSurface('Photo viewer — chrome, paging and info panel', [
    _Evidence.golden(
      'test/ui_batch2_create_flow_test.dart',
      'photo viewer chrome and loading visual baseline',
      'photo_viewer_loading_dark_430x932.png',
    ),
    _Evidence(
      'test/ui_batch1_memories_children_test.dart',
      'system back closes viewer info',
    ),
    _Evidence.golden(
      'test/ui_batch1_memories_children_test.dart',
      'gallery viewer opens selected photo and toggles metadata panel',
      'gallery_viewer_info_dark_430x932.png',
    ),
  ]),
  _ReviewedSurface('Search', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'Search purpose and initial suggestions golden',
      'search_initial_360x800.png',
    ),
  ]),
  _ReviewedSurface('Settings', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'Settings keeps offline maps and reminders legible in dark theme',
      'settings_dark_430x932.png',
    ),
  ]),
  _ReviewedSurface('Statistics root and drilldowns', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'Statistics root empty screen golden',
      'stats_root_empty_dark_430x932.png',
    ),
    _Evidence.golden(
      'test/ui_batch3_nearby_stats_test.dart',
      'countries destinations and places drilldowns',
      'stats_memory_countries_430x932.png',
    ),
  ]),
  _ReviewedSurface('Travel Books library', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'Travel Books library empty screen golden',
      'travel_books_empty_dark_430x932.png',
    ),
  ]),
  _ReviewedSurface('Travel Book editor', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'Travel Book preview-first editor golden',
      'travel_book_editor_430x932.png',
    ),
  ]),
  _ReviewedSurface('Travel Book creation wizard', [
    _Evidence.golden(
      'test/travel_book_creation_continuity_test.dart',
      'continuous three-stage flow',
      'travel_book_source_picker_dark_390x844.png',
    ),
    _Evidence(
      'test/travel_book_creation_continuity_test.dart',
      'source step remains scrollable',
    ),
  ]),
  _ReviewedSurface('Trips library and deletion refresh', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'Trips library empty screen golden',
      'trips_empty_dark_430x932.png',
    ),
    _Evidence(
      'test/backup_restore_service_test.dart',
      'Trip deletion keeps its Book through backup, restore and restart',
    ),
  ]),
  _ReviewedSurface('Nearby map and dock', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'Nearby selected POI list alternative golden',
      'nearby_selected_list_430x932.png',
    ),
    _Evidence(
      'test/ui_batch3_nearby_stats_test.dart',
      'nearby dock grows upward',
    ),
  ]),
  _ReviewedSurface('Nearby bottom navigation label', [
    _Evidence(
      'test/ui_ux_shell_semantics_test.dart',
      'Nearby embeds create while Home retains its projected action',
    ),
  ]),
  _ReviewedSurface('Atlas globe', [
    _Evidence('test/globe_runtime_contract_test.dart', 'globe runtime'),
    _Evidence(
      'test/globe_lifecycle_continuity_test.dart',
      'remains mounted while a tab or child route is inactive',
    ),
  ]),
  _ReviewedSurface('Atlas countries browser and focus policy', [
    _Evidence.golden(
      'test/ui_batch4_atlas_detail_stack_test.dart',
      'Atlas countries browser visual and focus baseline',
      'atlas_countries_dark_430x932.png',
    ),
    _Evidence(
      'test/app_focus_policy_test.dart',
      'embedded country browser does not request keyboard focus',
    ),
  ]),
  _ReviewedSurface('Country detail', [
    _Evidence.golden(
      'test/ui_batch4_atlas_detail_stack_test.dart',
      'country detail content golden',
      'country_detail_430x932.png',
    ),
  ]),
  _ReviewedSurface('Country map', [
    _Evidence(
      'test/atlas_country_map_handoff_test.dart',
      'Country entry exposes the real map without a blank handoff cover',
    ),
  ]),
  _ReviewedSurface('City detail', [
    _Evidence.golden(
      'test/ui_batch4_atlas_detail_stack_test.dart',
      'travel place detail renders modern header',
      'city_detail_430x932.png',
    ),
  ]),
  _ReviewedSurface('City map', [
    _Evidence(
      'test/city_map_handoff_test.dart',
      'keeps the country-to-city request in the existing map tree',
    ),
  ]),
  _ReviewedSurface('POI detail', [
    _Evidence.golden(
      'test/ui_batch4_atlas_detail_stack_test.dart',
      'POI detail renders modern hero',
      'poi_detail_430x932.png',
    ),
  ]),
  _ReviewedSurface('Add POI', [
    _Evidence.golden(
      'test/ui_batch4_atlas_detail_stack_test.dart',
      'add POI form renders modern keyboard-safe sections and validation',
      'add_poi_430x932.png',
    ),
  ]),
  _ReviewedSurface('Add POI category sheet', [
    _Evidence.golden(
      'test/ui_batch4_atlas_detail_stack_test.dart',
      'add POI category sheet visual baseline',
      'add_poi_category_sheet_430x932.png',
    ),
  ]),
  _ReviewedSurface('Atlas map chrome', [
    _Evidence.golden(
      'test/ui_batch4_atlas_detail_stack_test.dart',
      'map chrome helper widgets',
      'atlas_map_chrome_430x932.png',
    ),
  ]),
  _ReviewedSurface('On This Day — conditional populated surface', [
    _Evidence.golden(
      'test/ui_ux_screen_goldens_test.dart',
      'On This Day notification destination',
      'on_this_day_dark_430x932.png',
    ),
    _Evidence(
      'test/home_on_this_day_surface_test.dart',
      'Home hides On This Day when no matching memory exists',
    ),
  ]),
  _ReviewedSurface('Motion and scroll stability', [
    _Evidence(
      'test/app_motion_router_test.dart',
      'press scale owns the Material that paints its Ink surface',
    ),
    _Evidence(
      'test/travel_book_creation_continuity_test.dart',
      'source step remains scrollable',
    ),
  ]),
];

class _ReviewedSurface {
  const _ReviewedSurface(this.name, this.evidence);

  final String name;
  final List<_Evidence> evidence;
}

class _Evidence {
  const _Evidence(this.testFile, this.token) : golden = null;

  const _Evidence.golden(this.testFile, this.token, this.golden);

  final String testFile;
  final String token;
  final String? golden;
}
