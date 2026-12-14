import 'dart:math';

import 'data/country.dart';
import 'data/extras.dart';
import 'text/format.dart';

/// One fact, with the places it is about (their flags show beside it).
class Fact {
  const Fact(this.text, this.ids);

  final String text;
  final List<String> ids;
}

/// Facts computed from the bundled data: rankings by population and area,
/// neighbours, landlocked countries, capitals and look-alike flags. Each one
/// is only as true as extras.json and countries.json, and states nothing
/// those files do not hold.
List<Fact> buildFacts(List<Country> countries, Extras extras) {
  final facts = <Fact>[];
  final byId = {for (final c in countries) c.id: c};
  int? pop(Country c) => extras[c.id]?.population;
  double? area(Country c) => extras[c.id]?.area;
  List<Country> neighbours(Country c) => [for (final id in extras[c.id]?.borders ?? const <String>[]) ?byId[id]];

  final byPop = [
    for (final c in countries)
      if (pop(c) != null) c,
  ]..sort((a, b) => pop(b)!.compareTo(pop(a)!));
  for (final (i, c) in byPop.take(15).indexed) {
    facts.add(
      Fact(
        i == 0
            ? 'With ${formatCount(pop(c)!)} people, ${c.name} has more people than any other country.'
            : 'With ${formatCount(pop(c)!)} people, ${c.name} has the ${ordinal(i + 1)} largest population in the world.',
        [c.id],
      ),
    );
  }

  final byArea = [
    for (final c in countries)
      if (area(c) != null) c,
  ]..sort((a, b) => area(b)!.compareTo(area(a)!));
  for (final (i, c) in byArea.take(15).indexed) {
    facts.add(
      Fact(
        i == 0
            ? '${c.name} is the largest country in the world: ${formatArea(area(c)!)}.'
            : '${c.name} is the ${ordinal(i + 1)} largest country by area: ${formatArea(area(c)!)}.',
        [c.id],
      ),
    );
  }
  for (final c in byArea.reversed.take(10)) {
    facts.add(Fact('${c.name} covers just ${formatArea(area(c)!)}, one of the ten smallest countries.', [c.id]));
  }

  // People per km², for the most and least crowded.
  final dense = [
    for (final c in countries)
      if (pop(c) != null && area(c) != null && area(c)! > 0) c,
  ]..sort((a, b) => (pop(b)! / area(b)!).compareTo(pop(a)! / area(a)!));
  for (final c in [...dense.take(8), ...dense.reversed.take(8)]) {
    facts.add(
      Fact(
        '${c.name} has about ${groupThousands(pop(c)! / area(c)!)} '
        '${(pop(c)! / area(c)!).round() == 1 ? 'person' : 'people'} per km².',
        [c.id],
      ),
    );
  }

  final mostNeighbours = countries.map((c) => neighbours(c).length).fold(0, max);
  for (final c in countries) {
    final n = neighbours(c);
    if (n.isEmpty || (extras[c.id]?.bordersDisputed ?? false)) continue;
    final names = [for (final x in n) x.name];
    if (n.length == mostNeighbours) {
      final tied = [
        for (final x in countries)
          if (x != c && neighbours(x).length == mostNeighbours) x.name,
      ];
      facts.add(
        Fact(
          '${c.name} borders ${n.length} countries, '
          '${tied.isEmpty ? 'more than any other country' : 'tied with ${listing(tied)} for the most'}: ${listing(names)}.',
          [c.id],
        ),
      );
    } else if (c.landlocked) {
      final doubly = n.every((x) => x.landlocked);
      facts.add(
        Fact(
          doubly
              ? '${c.name} is doubly landlocked: its neighbours, ${listing(names)}, have no coast either.'
              : '${c.name} is landlocked. Its neighbours: ${listing(names)}.',
          [c.id],
        ),
      );
    } else if (n.length == 1) {
      facts.add(Fact('${c.name} shares a land border with only one country: ${n.first.name}.', [c.id, n.first.id]));
    } else if (n.length <= 6) {
      facts.add(Fact('${c.name} borders ${n.length} countries: ${listing(names)}.', [c.id]));
    }
  }

  for (final c in countries) {
    if (c.capitals.length > 1) {
      facts.add(Fact('${c.name} has ${c.capitals.length} capitals: ${listing(c.capitals)}.', [c.id]));
    }
  }

  // Look-alike flags: pairs that are each other's closest match, and close
  // enough to confuse (Egypt and Yemen 6, Haiti and Liechtenstein 45;
  // Cyprus and Japan, at 49, are not).
  final seen = <String>{};
  for (final c in countries) {
    final first = extras[c.id]?.similar.firstOrNull;
    final other = byId[first];
    if (other == null ||
        extras[other.id]?.similar.firstOrNull != c.id ||
        (extras[c.id]?.alike ?? 999) > 45 ||
        !seen.add(([c.id, other.id]..sort()).join())) {
      continue;
    }
    facts.add(
      Fact('The flags of ${c.name} and ${other.name} are easy to mix up. Spot the difference?', [c.id, other.id]),
    );
  }

  // Shuffled once with a fixed seed, so neighbouring days differ in kind and
  // every device shows the same fact on the same day.
  return facts..shuffle(Random(20261213));
}

/// The fact for [day], plus [offset] for "Another fact".
Fact factFor(List<Fact> facts, DateTime day, [int offset = 0]) {
  final days = DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  return facts[(days + offset) % facts.length];
}

/// "A", "A and B", "A, B and C".
String listing(List<String> items) => switch (items.length) {
  0 => '',
  1 => items.first,
  _ => '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}',
};

String ordinal(int n) => switch (n % 100) {
  11 || 12 || 13 => '${n}th',
  _ => switch (n % 10) {
    1 => '${n}st',
    2 => '${n}nd',
    3 => '${n}rd',
    _ => '${n}th',
  },
};
