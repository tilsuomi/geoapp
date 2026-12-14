import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

import 'data/country.dart';

/// One fact, with the places it is about (their flags show beside it).
class Fact {
  const Fact(this.text, this.ids);

  final String text;
  final List<String> ids;
}

/// The fact-of-the-day pool, from assets/data/facts.json: hand-picked
/// facts, each checked against its sources by
/// tool/data_pipeline/check_facts.py. Facts about a country hidden by the
/// UN-members setting are left out.
List<Fact> parseFacts(String raw, Iterable<Country> countries) {
  final ids = {for (final c in countries) c.id};
  return [
    for (final f in (jsonDecode(raw) as List).cast<Map<String, dynamic>>())
      if ((f['ids'] as List).cast<String>().every(ids.contains))
        Fact(f['text'] as String, (f['ids'] as List).cast<String>()),
  ]..shuffle(Random(20261213)); // fixed: neighbouring days differ in topic, every device agrees
}

Future<String>? _raw;

/// Loads the facts once per run.
Future<List<Fact>> loadFacts(Iterable<Country> countries) async =>
    parseFacts(await (_raw ??= rootBundle.loadString('assets/data/facts.json')), countries);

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
