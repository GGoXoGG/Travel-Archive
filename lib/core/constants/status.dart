/// Status priority: default < wishlist < planned < visited
class PlaceStatus {
  static const String defaultStatus = 'default';
  static const String wishlist = 'wishlist';
  static const String planned = 'planned';
  static const String visited = 'visited';

  static const List<String> priorityOrder = [
    defaultStatus,
    wishlist,
    planned,
    visited,
  ];

  static int priority(String status) {
    final index = priorityOrder.indexOf(status);
    return index >= 0 ? index : 0;
  }

  /// Returns the highest priority status from a list
  static String maxStatus(Iterable<String> statuses) {
    if (statuses.isEmpty) return defaultStatus;
    return statuses.reduce((a, b) => priority(a) >= priority(b) ? a : b);
  }

  static bool isVisited(String status) => status == visited;
  static bool isPlanned(String status) => status == planned;
  static bool isWishlist(String status) => status == wishlist;
  static bool isDefault(String status) => status == defaultStatus;
}
