import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/core/data/country.dart';
import 'package:geo_quiz/core/data/extras.dart';
import 'package:geo_quiz/core/facts.dart';
import 'package:geo_quiz/core/text/format.dart';
import 'package:geo_quiz/quiz/comparison.dart';
import 'package:geo_quiz/quiz/mode_spec.dart';
import 'package:geo_quiz/quiz/question.dart';

void main() {
  List<Country> load(String f) => (jsonDecode(File('assets/data/$f').readAsStringSync()) as List)
      .cast<Map<String, dynamic>>()
      .map(Country.fromJson)
      .toList();
  final countries = load('countries.json');
  final states = load('states.json');
  final extras = Extras.parse(File('assets/data/extras.json').readAsStringSync());
  Country c(String id) => countries.firstWhere((x) => x.id == id);

  test('every country has population, area and flag data; every state its flag data', () {
    for (final x in countries) {
      final f = extras[x.id]!;
      expect(f.population, greaterThan(0), reason: x.id);
      expect(f.area, greaterThan(0), reason: x.id);
      expect(f.similar, isNotEmpty, reason: x.id);
    }
    for (final s in states) {
      expect(extras[s.id]!.similar.every((id) => states.any((t) => t.id == id)), isTrue, reason: s.id);
    }
  });

  test('easy asks well-known flags, hard the least known', () {
    final easy = byDifficulty(countries, Difficulty.easy, extras).map((x) => x.id);
    final hard = byDifficulty(countries, Difficulty.hard, extras).map((x) => x.id);
    expect(easy, containsAll(['USA', 'GBR', 'DEU']));
    expect(hard, isNot(contains('USA')));
    expect(hard, contains('STP'));
    expect(easy.toSet().intersection(hard.toSet()), isEmpty);
    // A small region still gets a playable quiz.
    final tiny = countries.where((x) => x.subregion == 'Northern Africa').toList();
    expect(byDifficulty(tiny, Difficulty.hard, extras), hasLength(tiny.length));
  });

  test('hard options are look-alikes: Ireland for Ivory Coast', () {
    final q = buildQuestions(
      [c('CIV')],
      countries,
      choiceCount: 4,
      difficulty: Difficulty.hard,
      extras: extras,
      random: Random(1),
    ).single;
    expect(q.choices.map((x) => x.id), containsAll(['CIV', 'IRL']));
    final e = buildQuestions(
      [c('CIV')],
      countries,
      choiceCount: 4,
      difficulty: Difficulty.easy,
      extras: extras,
      random: Random(1),
    ).single;
    expect(e.choices.map((x) => x.id), isNot(contains('IRL')));
    expect(e.choices.where((x) => x.subregion == 'Western Africa'), [c('CIV')]);
  });

  test('mixed quizzes give each question a kind', () {
    final qs = buildQuestions(
      countries,
      countries,
      kinds: const [QuizMode.flagChoice, QuizMode.outlinePick],
      extras: extras,
    );
    expect(qs, hasLength(20));
    expect(qs.every((q) => q.kind != null && q.choices.length == 4), isTrue);
  });

  test('every fact names real countries, has a checked source, and changes daily', () {
    final raw = File('assets/data/facts.json').readAsStringSync();
    final all = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    final ids = {for (final c in countries) c.id};
    for (final f in all) {
      expect((f['ids'] as List).every(ids.contains), isTrue, reason: f['text'] as String);
      final sources = (f['sources'] as List).cast<Map<String, dynamic>>();
      expect(sources, isNotEmpty, reason: f['text'] as String);
      for (final s in sources) {
        expect(s['url'], startsWith('https://'), reason: f['text'] as String);
        expect(s['quote'], isNotEmpty, reason: f['text'] as String);
      }
    }
    final facts = parseFacts(raw, countries);
    expect(facts, hasLength(all.length));
    expect(factFor(facts, DateTime(2026, 12, 13)).text, isNot(factFor(facts, DateTime(2026, 12, 14)).text));
    // Hiding Vatican City drops the facts about it.
    expect(parseFacts(raw, countries.where((c) => c.id != 'VAT')).length, lessThan(all.length));
  });

  test('number formats', () {
    expect(formatCount(949), '949');
    expect(formatCount(11947), '11,947');
    expect(formatCount(68551653), '68.6 million');
    expect(formatCount(1450935791), '1.45 billion');
    expect(formatCount(2000000), '2 million');
    expect(formatArea(0.44), '0.4 km²');
    expect(formatArea(551695), '551,695 km²');
    expect(Comparison.population.prompt('Brazil', 'France'), 'Does Brazil have more or fewer people than France?');
  });
}
