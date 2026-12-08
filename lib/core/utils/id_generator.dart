import 'package:slugify/slugify.dart';
import 'package:uuid/uuid.dart';

class IdGenerator {
  static const _uuid = Uuid();

  /// Country ID = ISO code (e.g., 'TR')
  static String countryId(String isoCode) => isoCode.toUpperCase();

  /// Legacy helper retained only for non-catalog custom identity generation.
  static String admin1Id(String countryIso, String admin1Code) {
    return 'ADM1:${countryIso.toUpperCase()}:${admin1Code.trim().toUpperCase()}';
  }

  static String destinationId(
    String countryIso,
    String destinationName,
    double lat,
    double lon,
    String? geonameId,
  ) {
    final slug = slugify(destinationName, delimiter: '-');
    final normalizedGeonameId = geonameId?.trim();
    if (normalizedGeonameId != null && normalizedGeonameId.isNotEmpty) {
      return '${countryIso.toUpperCase()}:$slug:$normalizedGeonameId';
    }
    final latR = lat.toStringAsFixed(4);
    final lonR = lon.toStringAsFixed(4);
    return '${countryIso.toUpperCase()}:$slug:$latR:$lonR';
  }

  /// POI ID = 'TR:istanbul:41.0082:28.9784:kiz-kulesi:41.0211:29.0041'
  static String poiId(
    String destinationId,
    String poiName,
    double lat,
    double lon,
  ) {
    final slug = slugify(poiName, delimiter: '-');
    final latR = lat.toStringAsFixed(4);
    final lonR = lon.toStringAsFixed(4);
    return '$destinationId:$slug:$latR:$lonR';
  }

  /// UUID for user-created data (memory entries, photos)
  static String uuid() => _uuid.v4();
}
