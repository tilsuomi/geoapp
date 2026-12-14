import 'dart:math';

import 'data/country.dart';
import 'data/extras.dart';
import 'trivia.dart';

/// One fact, with the places it is about (their flags show beside it).
class Fact {
  const Fact(this.text, this.ids);

  final String text;
  final List<String> ids;
}

/// The fact-of-the-day pool: the hand-picked [trivia], plus pairs of flags
/// that are easy to mix up (from extras.json). Facts about a country hidden
/// by the UN-members setting are left out.
List<Fact> buildFacts(List<Country> countries, Extras extras) {
  final byId = {for (final c in countries) c.id: c};
  final facts = [
    for (final (text, ids) in trivia)
      if (ids.every(byId.containsKey)) Fact(text, ids),
  ];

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
