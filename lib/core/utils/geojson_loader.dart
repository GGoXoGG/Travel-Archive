import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

/// Parsed country polygon data
class CountryPolygon {
  final String iso2;
  final String name;
  final List<List<LatLng>> polygons; // MultiPolygon support

  const CountryPolygon({
    required this.iso2,
    required this.name,
    required this.polygons,
  });
}

/// Loads and parses country boundary GeoJSON from assets.
/// Caches the result after first load.
class GeoJsonLoader {
  static List<CountryPolygon>? _cache;

  /// Load and parse all country polygons from the bundled GeoJSON asset.
  static Future<List<CountryPolygon>> load() async {
    if (_cache != null) return _cache!;

    final raw = await rootBundle.loadString('assets/countries.geo.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final features = json['features'] as List;

    final result = <CountryPolygon>[];

    for (final feature in features) {
      final id3 = feature['id'] as String?;
      if (id3 == null) continue;

      final iso2 = _iso3to2[id3];
      if (iso2 == null) continue; // skip unmapped territories

      final name =
          (feature['properties'] as Map<String, dynamic>?)?['name']
              as String? ??
          id3;

      final geometry = feature['geometry'] as Map<String, dynamic>;
      final type = geometry['type'] as String;
      final coordinates = geometry['coordinates'];

      final polygons = <List<LatLng>>[];

      if (type == 'Polygon') {
        // Single polygon — first ring is outer boundary
        final ring = (coordinates as List)[0] as List;
        polygons.add(_parseRing(ring));
      } else if (type == 'MultiPolygon') {
        // Multiple polygons (islands, exclaves)
        for (final polygon in (coordinates as List)) {
          final ring = (polygon as List)[0] as List;
          polygons.add(_parseRing(ring));
        }
      }

      if (polygons.isNotEmpty) {
        result.add(CountryPolygon(iso2: iso2, name: name, polygons: polygons));
      }
    }

    _cache = result;
    return result;
  }

  static List<LatLng> _parseRing(List ring) {
    return ring.map((coord) {
      final c = coord as List;
      return LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble());
    }).toList();
  }

  /// ISO Alpha-3 → Alpha-2 mapping
  static const _iso3to2 = <String, String>{
    'AFG': 'AF', 'ALB': 'AL', 'DZA': 'DZ', 'AND': 'AD', 'AGO': 'AO',
    'ATG': 'AG', 'ARG': 'AR', 'ARM': 'AM', 'AUS': 'AU', 'AUT': 'AT',
    'AZE': 'AZ', 'BHS': 'BS', 'BHR': 'BH', 'BGD': 'BD', 'BRB': 'BB',
    'BLR': 'BY', 'BEL': 'BE', 'BLZ': 'BZ', 'BEN': 'BJ', 'BTN': 'BT',
    'BOL': 'BO', 'BIH': 'BA', 'BWA': 'BW', 'BRA': 'BR', 'BRN': 'BN',
    'BGR': 'BG', 'BFA': 'BF', 'BDI': 'BI', 'CPV': 'CV', 'KHM': 'KH',
    'CMR': 'CM', 'CAN': 'CA', 'CAF': 'CF', 'TCD': 'TD', 'CHL': 'CL',
    'CHN': 'CN', 'COL': 'CO', 'COM': 'KM', 'COD': 'CD', 'COG': 'CG',
    'CRI': 'CR', 'CIV': 'CI', 'HRV': 'HR', 'CUB': 'CU', 'CYP': 'CY',
    'CZE': 'CZ', 'DNK': 'DK', 'DJI': 'DJ', 'DMA': 'DM', 'DOM': 'DO',
    'ECU': 'EC', 'EGY': 'EG', 'SLV': 'SV', 'GNQ': 'GQ', 'ERI': 'ER',
    'EST': 'EE', 'SWZ': 'SZ', 'ETH': 'ET', 'FJI': 'FJ', 'FIN': 'FI',
    'FRA': 'FR', 'GAB': 'GA', 'GMB': 'GM', 'GEO': 'GE', 'DEU': 'DE',
    'GHA': 'GH', 'GRC': 'GR', 'GRD': 'GD', 'GTM': 'GT', 'GIN': 'GN',
    'GNB': 'GW', 'GUY': 'GY', 'HTI': 'HT', 'HND': 'HN', 'HUN': 'HU',
    'ISL': 'IS', 'IND': 'IN', 'IDN': 'ID', 'IRN': 'IR', 'IRQ': 'IQ',
    'IRL': 'IE', 'ISR': 'IL', 'ITA': 'IT', 'JAM': 'JM', 'JPN': 'JP',
    'JOR': 'JO', 'KAZ': 'KZ', 'KEN': 'KE', 'KIR': 'KI', 'PRK': 'KP',
    'KOR': 'KR', 'KWT': 'KW', 'KGZ': 'KG', 'LAO': 'LA', 'LVA': 'LV',
    'LBN': 'LB', 'LSO': 'LS', 'LBR': 'LR', 'LBY': 'LY', 'LIE': 'LI',
    'LTU': 'LT', 'LUX': 'LU', 'MDG': 'MG', 'MWI': 'MW', 'MYS': 'MY',
    'MDV': 'MV', 'MLI': 'ML', 'MLT': 'MT', 'MHL': 'MH', 'MRT': 'MR',
    'MUS': 'MU', 'MEX': 'MX', 'FSM': 'FM', 'MDA': 'MD', 'MCO': 'MC',
    'MNG': 'MN', 'MNE': 'ME', 'MAR': 'MA', 'MOZ': 'MZ', 'MMR': 'MM',
    'NAM': 'NA', 'NRU': 'NR', 'NPL': 'NP', 'NLD': 'NL', 'NZL': 'NZ',
    'NIC': 'NI', 'NER': 'NE', 'NGA': 'NG', 'MKD': 'MK', 'NOR': 'NO',
    'OMN': 'OM', 'PAK': 'PK', 'PLW': 'PW', 'PSE': 'PS', 'PAN': 'PA',
    'PNG': 'PG', 'PRY': 'PY', 'PER': 'PE', 'PHL': 'PH', 'POL': 'PL',
    'PRT': 'PT', 'QAT': 'QA', 'ROU': 'RO', 'RUS': 'RU', 'RWA': 'RW',
    'KNA': 'KN', 'LCA': 'LC', 'VCT': 'VC', 'WSM': 'WS', 'SMR': 'SM',
    'STP': 'ST', 'SAU': 'SA', 'SEN': 'SN', 'SRB': 'RS', 'SYC': 'SC',
    'SLE': 'SL', 'SGP': 'SG', 'SVK': 'SK', 'SVN': 'SI', 'SLB': 'SB',
    'SOM': 'SO', 'ZAF': 'ZA', 'SSD': 'SS', 'ESP': 'ES', 'LKA': 'LK',
    'SDN': 'SD', 'SUR': 'SR', 'SWE': 'SE', 'CHE': 'CH', 'SYR': 'SY',
    'TWN': 'TW', 'TJK': 'TJ', 'TZA': 'TZ', 'THA': 'TH', 'TLS': 'TL',
    'TGO': 'TG', 'TON': 'TO', 'TTO': 'TT', 'TUN': 'TN', 'TUR': 'TR',
    'TKM': 'TM', 'TUV': 'TV', 'UGA': 'UG', 'UKR': 'UA', 'ARE': 'AE',
    'GBR': 'GB', 'USA': 'US', 'URY': 'UY', 'UZB': 'UZ', 'VUT': 'VU',
    'VAT': 'VA', 'VEN': 'VE', 'VNM': 'VN', 'YEM': 'YE', 'ZMB': 'ZM',
    'ZWE': 'ZW',
    // Territories & special
    'XKX': 'XK', // Kosovo
    'CS-KM': 'XK', // Kosovo (alt code)
    'NCL': 'NC', // New Caledonia
    'GUF': 'GF', // French Guiana
    'FLK': 'FK', // Falklands
    'GRL': 'GL', // Greenland
    'PRI': 'PR', // Puerto Rico
    'SOL': 'SB', // Somaliland
    'ESH': 'EH', // Western Sahara
    'BMU': 'BM', // Bermuda
    'ATA': 'AQ', // Antarctica
    'ATF': 'TF', // French Southern Territories
  };
}
