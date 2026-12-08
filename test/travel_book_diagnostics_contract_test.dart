import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Travel Book generation emits actionable warning and failure logs', () {
    final service = File(
      'lib/features/travel_book_v2/application/'
      'travel_book_project_service.dart',
    ).readAsStringSync();

    expect(service, contains('[TravelBook][generation.start]'));
    expect(service, contains('[TravelBook][generation.completed]'));
    expect(service, contains('[TravelBook][generation.warning]'));
    expect(service, contains('[TravelBook][generation.failed]'));
    expect(service, contains(r'code=${warning.code}'));
    expect(service, contains(r'detail=${ProviderLogSanitizer.redact'));
    expect(service, contains("'travel_book_generation_failed'"));
  });

  test(
    'editor mutation logging cannot report success after failed generation',
    () {
      final studio = File(
        'lib/features/travel_book_v2/presentation/editor/'
        'travel_book_studio_body.dart',
      ).readAsStringSync();
      final diagnostics = File(
        'lib/features/travel_book_v2/presentation/editor/'
        'travel_book_editor_diagnostics.dart',
      ).readAsStringSync();
      final start = studio.indexOf(
        "logTravelBookEditorMutation(\n      'start'",
      );
      final draft = studio.indexOf(
        "logTravelBookEditorMutation(\n        'draft_saved'",
      );
      final generate = studio.indexOf(
        'final generated = await widget.onGenerate()',
      );
      final failureGate = studio.indexOf('if (!generated)');
      final completed = studio.indexOf(
        "logTravelBookEditorMutation(\n        'completed'",
      );

      expect(start, greaterThanOrEqualTo(0));
      expect(draft, greaterThan(start));
      expect(generate, greaterThan(draft));
      expect(failureGate, greaterThan(generate));
      expect(completed, greaterThan(failureGate));
      expect(diagnostics, contains(r'[TravelBook][editor.mutation.$phase]'));
      expect(studio, contains("'travel_book_editor_mutation_failed'"));
    },
  );

  test('organizer reorder logs queue, completion, failure, and indices', () {
    final organizer = File(
      'lib/features/travel_book_v2/presentation/editor/'
      'travel_book_storyboard_sheet.dart',
    ).readAsStringSync();

    expect(organizer, contains('[TravelBook][organizer.reorder.start]'));
    expect(organizer, contains('[TravelBook][organizer.drag.start]'));
    expect(organizer, contains('[TravelBook][organizer.drag.end]'));
    expect(organizer, contains('[TravelBook][organizer.reorder.callback]'));
    expect(organizer, contains('[TravelBook][organizer.reorder.noop]'));
    expect(organizer, contains('[TravelBook][organizer.reorder.queued]'));
    expect(organizer, contains('[TravelBook][organizer.reorder.completed]'));
    expect(organizer, contains('[TravelBook][organizer.reorder.failed]'));
    expect(organizer, contains(r'oldIndex=$oldIndex newIndex=$newIndex'));
    expect(organizer, contains("'travel_book_organizer_reorder_failed'"));
  });

  test(
    'technical generation warnings stay in logs instead of user feedback',
    () {
      final screen = File(
        'lib/features/travel_book_v2/presentation/'
        'travel_book_editor_screen.dart',
      ).readAsStringSync();

      expect(screen, contains('Future<bool> _regenerate()'));
      expect(screen, contains('travelBookEditorBookUpdated'));
      expect(screen, contains('_regenerationNotice ='));
      final regenerateBody = screen.substring(
        screen.indexOf('Future<bool> _regenerate()'),
        screen.indexOf('Future<void> _reorderPages'),
      );
      expect(regenerateBody, isNot(contains('travelBookRegeneratedResult(')));
      expect(regenerateBody, isNot(contains('kind: AppFeedbackKind.saved')));
      expect(screen, contains('[TravelBook][editor.regenerate.failed]'));
      expect(screen, contains("'travel_book_editor_regenerate_failed'"));
    },
  );
}
