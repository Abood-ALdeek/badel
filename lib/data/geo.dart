import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// A country (ISO code like JO, US, DE).
class Country {
  const Country(this.code, this.en, this.ar);

  final String code;
  final String en;
  final String ar;

  String label(bool arabic) => arabic ? ar : en;

  /// The flag emoji, built from the two letters of the code.
  String get flag => String.fromCharCodes(code.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 65));
}

/// A city from the world list. [id] is its GeoNames number, stored as text.
class GeoCity {
  const GeoCity(this.id, this.en, this.ar, this.state);

  final String id;
  final String en;
  final String ar;
  final String state;

  String label(bool arabic) => arabic && ar.isNotEmpty ? ar : en;

  bool matches(String q) {
    if (q.isEmpty) return true;
    return en.toLowerCase().contains(q) || ar.contains(q) || _plain(en).contains(q);
  }

  /// "Ḩayy Khildā" -> "hayy khilda", so people can search without accents.
  static String _plain(String s) {
    const from = 'āáàâäãåḩḥçčéèêëēīíìîïñóòôöõōşšṣţṭúùûüūýźžẓḑḍʼ‘’\'';
    const to = 'aaaaaaahhcceeeeeiiiiinoooooossstttuuuuuyzzzdd    ';
    final b = StringBuffer();
    for (final ch in s.toLowerCase().split('')) {
      final i = from.indexOf(ch);
      b.write(i >= 0 ? to[i] : ch);
    }
    return b.toString().replaceAll(' ', '');
  }
}

/// World countries and their main regions (governorates, states, provinces;
/// or the biggest cities in small countries), bundled in assets/geo and built
/// by tool/build_geo.py from GeoNames. A region's [GeoCity.id] is its GeoNames
/// number, stored as text in `city` columns.
class Geo {
  Geo._();

  static List<Country> countries = const [];
  static final Map<String, Country> _byCode = {};
  static final Map<String, List<GeoCity>> _regions = {};
  static final Map<String, GeoCity> _byId = {};

  /// Older versions stored Jordan town names, then town numbers. Both point
  /// to the governorate they're in.
  static const _legacy = {
    'amman': '250439', 'zarqa': '250092', 'irbid': '248944', 'salt': '250751', //
    'madaba': '443123', 'aqaba': '443122', 'jerash': '443121', 'ajloun': '443120',
    'mafraq': '250583', 'karak': '250625', 'tafilah': '250199', 'maan': '248380',
    '250441': '250439', '250090': '250092', '248946': '248944', '250258': '250751',
    '248370': '443123', '250774': '443122', '248875': '443121', '250799': '443120',
    '250582': '250583', '250624': '250625', '250198': '250199', '248382': '248380',
  };

  static Future<void> init() async {
    if (countries.isNotEmpty) return;
    final (c, r) = await (
      rootBundle.loadString('assets/geo/countries.json'),
      rootBundle.loadString('assets/geo/regions.json'),
    ).wait;
    countries = [for (final x in jsonDecode(c) as List) Country(x[0] as String, x[1] as String, x[2] as String)];
    for (final x in countries) {
      _byCode[x.code] = x;
    }
    (jsonDecode(r) as Map<String, dynamic>).forEach((code, rows) {
      final list = [for (final x in rows as List) GeoCity('${x[0]}', x[1] as String, x[2] as String, '')];
      _regions[code] = list;
      for (final g in list) {
        _byId[g.id] = g;
      }
    });
  }

  static Country? country(String code) => _byCode[code.toUpperCase()];
  static bool has(String code) => _byCode.containsKey(code.toUpperCase());

  /// Main regions of a country, biggest first.
  static List<GeoCity> loaded(String code) => _regions[code.toUpperCase()] ?? const [];
  static Future<List<GeoCity>> cities(String code) async => loaded(code);

  static GeoCity? city(String id) => _byId[_legacy[id] ?? id];

  /// The region a stored value points to, as an id (old values are mapped).
  static String normalize(String value) => _legacy[value] ?? value;

  /// Display name for a stored region id (or an old Jordan value). Anything
  /// else, like a name typed by hand in an older version, is shown as is.
  static String cityLabel(String value, bool arabic) {
    if (value.isEmpty) return '';
    final c = city(value);
    if (c != null) return c.label(arabic);
    return RegExp(r'^\d+$').hasMatch(value) ? '' : value;
  }
}
