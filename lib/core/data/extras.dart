import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Facts beyond the quiz records, from tool/data_pipeline/build_extras.mjs.
class PlaceFacts {
  const PlaceFacts({
    this.population,
    this.area,
    this.borders = const [],
    this.bordersDisputed = false,
    required this.flagViews,
    required this.similar,
    this.alike,
  });

  factory PlaceFacts.fromJson(Map<String, dynamic> j) => PlaceFacts(
    population: j['population'] as int?,
    area: (j['area'] as num?)?.toDouble(),
    borders: (j['borders'] as List?)?.cast<String>() ?? const [],
    bordersDisputed: j['bordersDisputed'] as bool? ?? false,
    flagViews: j['flagViews'] as int,
    similar: (j['similar'] as List).cast<String>(),
    alike: j['alike'] as int?,
  );

  /// People, World Bank 2024. Countries only.
  final int? population;

  /// Square kilometres. Countries only.
  final double? area;

  /// Neighbouring countries by land, as quiz ids. Borders through a
  /// territory count for the country holding it (French Guiana: France).
  final List<String> borders;

  /// Also borders Western Sahara, which is disputed and not a quiz country:
  /// [borders] is then not the whole story, so facts do not count them.
  final bool bordersDisputed;

  /// English Wikipedia views of the flag's article in 2025: how well known
  /// the flag is, for easy and hard flag quizzes.
  final int flagViews;

  /// The flags that look most alike, most alike first.
  final List<String> similar;

  /// How far the first of [similar] is: mean colour distance per pixel,
  /// 0 for identical flags. Up to about 45 the two are easy to confuse.
  final int? alike;
}

class Extras {
  const Extras(this.byId);

  final Map<String, PlaceFacts> byId;

  PlaceFacts? operator [](String id) => byId[id];

  static const empty = Extras({});

  static Future<Extras> load() async => parse(await rootBundle.loadString('assets/data/extras.json'));

  static Extras parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return Extras({
      for (final group in ['countries', 'states'])
        for (final e in (j[group] as Map<String, dynamic>).entries)
          e.key: PlaceFacts.fromJson(e.value as Map<String, dynamic>),
    });
  }
}
