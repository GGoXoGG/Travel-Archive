import '../database/daos/travel_place_dao.dart';
import '../database/app_database.dart';

/// Validates TravelPlace hierarchy constraints before insertion.
/// Rules:
/// 1. Parent must exist (if parentId is set)
/// 2. Parent must belong to same country
/// 3. No circular references
/// 4. Admin level must strictly increase from parent to child
class TravelPlaceHierarchyValidator {
  final TravelPlaceDao _placeDao;

  TravelPlaceHierarchyValidator({required TravelPlaceDao placeDao})
    : _placeDao = placeDao;

  /// Validate a TravelPlace before insertion.
  /// Returns null if valid, error message if invalid.
  Future<String?> validate(TravelPlacesCompanion place) async {
    final parentId = place.parentId.value;
    final countryId = place.countryId.value;
    final adminLevel = place.adminLevel.value;
    final placeId = place.id.value;

    // No parent → valid (top-level place)
    if (parentId == null || parentId.isEmpty) return null;

    // 1. Parent must exist
    final parent = await _placeDao.getPlace(parentId);
    if (parent == null) {
      return 'Parent "$parentId" does not exist';
    }

    // 2. Same country
    if (parent.countryId != countryId) {
      return 'Parent country "${parent.countryId}" != child country "$countryId"';
    }

    // 3. No circular reference
    if (parentId == placeId) {
      return 'Circular reference: place is its own parent';
    }
    // Walk up the chain to detect cycles (max 10 levels)
    var currentId = parentId;
    for (var i = 0; i < 10; i++) {
      final ancestor = await _placeDao.getPlace(currentId);
      if (ancestor == null) break;
      if (ancestor.parentId == null || ancestor.parentId!.isEmpty) break;
      if (ancestor.parentId == placeId) {
        return 'Circular reference detected in hierarchy chain';
      }
      currentId = ancestor.parentId!;
    }

    // 4. Admin level must strictly increase
    if (adminLevel <= parent.adminLevel) {
      return 'Admin level $adminLevel must be > parent level ${parent.adminLevel}';
    }

    return null; // Valid
  }
}
