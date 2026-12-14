import 'country.dart';
import 'world_map.dart';

/// Which set of places a quiz is about.
enum AtlasId { world, us }

/// One set of quiz places with its map: the world's countries, or the 50 US
/// states. States reuse [Country] (region in `continent`), so every quiz
/// screen takes either.
class Atlas {
  Atlas({
    required this.id,
    required this.places,
    required this.map,
    required this.regions,
    required this.noun,
    required this.plural,
    this.groups = const {},
    this.keep,
  }) : byId = {for (final c in places) c.id: c};

  final AtlasId id;
  final List<Country> places;
  final WorldMap map;

  /// Region chips: continents, or the four US Census regions.
  final List<String> regions;

  /// "country" or "state", for prompts like "Which state is this?".
  final String noun;
  final String plural;

  /// Extra regions by membership (flag groups).
  final Map<String, Set<String>> groups;

  /// Places left out by settings (UN members only).
  final bool Function(Country)? keep;
  final Map<String, Country> byId;

  /// Places in a region: null for all, a region name, or a group name.
  List<Country> inRegion(String? region) {
    final group = groups[region];
    return [
      for (final c in places)
        if ((keep?.call(c) ?? true) && (region == null || (group == null ? c.continent == region : group.contains(c.id)))) c,
    ];
  }

  Set<String> idsIn(String? region) => {for (final c in inRegion(region)) c.id};

  /// "Europe", "the South", or the whole atlas when [region] is null.
  String regionName(String? region) => switch ((id, region)) {
        (AtlasId.world, null) => 'the world',
        (AtlasId.us, null) => 'the United States',
        (AtlasId.us, final r?) when usRegions.contains(r) => 'the $r',
        (_, final r?) => r,
      };

  static const usRegions = ['Northeast', 'Midwest', 'South', 'West'];
}
