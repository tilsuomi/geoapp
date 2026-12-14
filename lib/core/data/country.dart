import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class Country {
  const Country({
    required this.id,
    required this.name,
    required this.aliases,
    required this.continent,
    required this.subregion,
    required this.capitals,
    required this.capitalAliases,
    required this.capitalAt,
    required this.landlocked,
    required this.status,
    required this.flag,
  });

  factory Country.fromJson(Map<String, dynamic> j) => Country(
        id: j['id'] as String,
        name: j['name'] as String,
        aliases: (j['aliases'] as List).cast<String>(),
        continent: j['continent'] as String,
        subregion: j['subregion'] as String,
        capitals: (j['capitals'] as List).cast<String>(),
        capitalAliases: (j['capitalAliases'] as List).cast<String>(),
        capitalAt: (j['capitalAt'] as List).cast<num>().map((n) => n.toDouble()).toList(growable: false),
        landlocked: j['landlocked'] as bool,
        status: j['status'] as String,
        flag: j['flag'] as String,
      );

  /// ISO 3166-1 alpha-3 (Kosovo uses the non-standard "UNK" from the source data).
  final String id;
  final String name;
  final List<String> aliases;
  final String continent;
  final String subregion;
  final List<String> capitals;

  /// Every accepted spelling of any official capital.
  final List<String> capitalAliases;

  /// Capital [latitude, longitude].
  final List<double> capitalAt;
  final bool landlocked;

  /// "member", "observer" or "partial".
  final String status;
  final String flag;

  String get capital => capitals.first;

  String get flagAsset => 'assets/flags/$flag';

  static const continents = ['Africa', 'Asia', 'Europe', 'North America', 'South America', 'Oceania'];

  /// Curated flag groups (EU, Nordic cross...): name to country ids.
  static Future<Map<String, Set<String>>> loadGroups() async {
    final raw = await rootBundle.loadString('assets/data/groups.json');
    return {
      for (final g in (jsonDecode(raw) as List).cast<Map<String, dynamic>>())
        g['name'] as String: (g['ids'] as List).cast<String>().toSet(),
    };
  }

  static Future<List<Country>> loadAll() => _load('assets/data/countries.json');

  /// The 50 US states, shaped like countries; see build_states.mjs.
  static Future<List<Country>> loadStates() => _load('assets/data/states.json');

  static Future<List<Country>> _load(String asset) async {
    final raw = await rootBundle.loadString(asset);
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>().map(Country.fromJson).toList(growable: false);
  }
}
