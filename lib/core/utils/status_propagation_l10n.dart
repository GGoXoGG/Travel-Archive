import '../../l10n/app_localizations.dart';
import '../services/status_propagation_service.dart';

extension PropagationResultLocalization on PropagationResult {
  String? localizedMessage(AppLocalizations l10n) {
    if (blocked) {
      return _localizedBlockedMessage(l10n);
    }

    if (manualVisitChanged) {
      return manualVisitActive == true
          ? l10n.countryMapMarkedVisited
          : l10n.countryMapUnmarked;
    }

    final parts = <String>[];
    if (poiUpdated && poiName != null) {
      parts.add(
        l10n.statusPropagationChanged(
          poiName!,
          _statusLabel(l10n, poiStatus ?? newStatus),
        ),
      );
    }
    if (placeUpdated && placeName != null) {
      parts.add(
        l10n.statusPropagationChanged(
          placeName!,
          _statusLabel(l10n, placeStatus ?? newStatus),
        ),
      );
    }
    if (countryUpdated && countryName != null) {
      parts.add(
        l10n.statusPropagationChanged(
          countryName!,
          _statusLabel(l10n, countryStatus ?? newStatus),
        ),
      );
    }
    if (parts.isEmpty) return null;

    return parts.join(' · ');
  }

  String? _localizedBlockedMessage(AppLocalizations l10n) {
    switch (blockedKind) {
      case PropagationBlockedKind.statusDowngrade:
        final currentStatus = _statusLabel(l10n, blockedCurrentStatus);
        final targetStatus = _statusLabel(
          l10n,
          blockedTargetStatus ?? newStatus,
        );
        return l10n.statusPropagationBlockedDowngrade(
          currentStatus,
          targetStatus,
        );
      case PropagationBlockedKind.placeHasMemories:
        final name = blockedPlaceName?.trim().isNotEmpty == true
            ? blockedPlaceName!.trim()
            : placeName?.trim().isNotEmpty == true
            ? placeName!.trim()
            : '';
        return l10n.statusPropagationBlockedPlaceHasMemories(name);
      case PropagationBlockedKind.countryHasVisitedChildren:
        return blockedReason;
      case null:
        return blockedReason;
    }
  }
}

String _statusLabel(AppLocalizations l10n, String? status) {
  switch (status) {
    case 'visited':
      return l10n.statsVisited;
    case 'planned':
      return l10n.statsPlanned;
    case 'wishlist':
      return l10n.statsWishlist;
    case 'default':
      return l10n.countryNotVisitedState;
  }
  final trimmed = status?.trim();
  return trimmed == null || trimmed.isEmpty
      ? l10n.countryNotVisitedState
      : trimmed;
}
