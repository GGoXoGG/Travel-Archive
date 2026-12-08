import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/status_propagation_service.dart';
import 'package:travel_archive/core/utils/status_propagation_l10n.dart';
import 'package:travel_archive/l10n/memory_map_localizations_en.dart';
import 'package:travel_archive/l10n/memory_map_localizations_tr.dart';

void main() {
  group('PropagationResultLocalization', () {
    test('localizes successful status propagation messages', () {
      final result = PropagationResult()
        ..poiUpdated = true
        ..poiName = 'Galata Tower'
        ..newStatus = 'visited';

      expect(
        result.localizedMessage(MemoryMapLocalizationsTr()),
        'Galata Tower → Gezilen',
      );
    });

    test(
      'localizes manual visit evidence independently of effective status',
      () {
        final marked = PropagationResult()
          ..manualVisitChanged = true
          ..manualVisitActive = true
          ..countryStatus = 'visited';
        final unmarkedButStillVisited = PropagationResult()
          ..manualVisitChanged = true
          ..manualVisitActive = false
          ..effectiveStatusPreserved = true
          ..countryStatus = 'visited';

        expect(
          marked.localizedMessage(MemoryMapLocalizationsTr()),
          'Gezildi olarak işaretlendi',
        );
        expect(
          unmarkedButStillVisited.localizedMessage(MemoryMapLocalizationsTr()),
          'Gezildi işareti kaldırıldı',
        );
      },
    );

    test('localizes blocked downgrade messages', () {
      final result = PropagationResult()
        ..blocked = true
        ..blockedKind = PropagationBlockedKind.statusDowngrade
        ..blockedCurrentStatus = 'visited'
        ..blockedTargetStatus = 'wishlist';

      expect(
        result.localizedMessage(MemoryMapLocalizationsEn()),
        "You can't change Visited to Wishlist.",
      );
    });

    test('localizes blocked manual city uncheck messages', () {
      final result = PropagationResult()
        ..blocked = true
        ..blockedKind = PropagationBlockedKind.placeHasMemories
        ..blockedPlaceName = 'Ankara';

      expect(
        result.localizedMessage(MemoryMapLocalizationsTr()),
        'Ankara anılar içerdiği için durumu kaldırılamaz.',
      );
    });
  });
}
