import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/core/data/country.dart';
import 'package:geo_quiz/core/data/extras.dart';
import 'package:geo_quiz/core/data/stats_store.dart';
import 'package:geo_quiz/quiz/daily.dart';
import 'package:geo_quiz/quiz/mode_spec.dart';

void main() {
  final countries = (jsonDecode(File('assets/data/countries.json').readAsStringSync()) as List)
      .cast<Map<String, dynamic>>()
      .map(Country.fromJson)
      .toList();
  final extras = Extras.parse(File('assets/data/extras.json').readAsStringSync());
  bool drawable(Country c) => (extras[c.id]?.area ?? 0) >= 1000;
  List<String> ids(String day) => [for (final q in Daily.build(day, countries, extras, drawable)) '${q.kind!.name}:${q.target.id}'];

  test('the random numbers match standard mulberry32, so a server can rebuild any day', () {
    final r = DailyRandom(20261213);
    expect([for (var i = 0; i < 3; i++) r.nextDouble().toStringAsFixed(12)], [
      '0.593430544948',
      '0.195698053343',
      '0.663515038788',
    ]);
  });

  test('a day is always the same 15 questions; the next day differs', () {
    expect(ids('2026-12-13'), ids('2026-12-13'));
    expect(ids('2026-12-13'), isNot(ids('2026-12-14')));
  });

  test('five per level, easy to hard, each kind once per level, no country twice', () {
    final qs = Daily.build('2026-12-13', countries, extras, drawable);
    expect(qs, hasLength(Daily.length));
    for (final (i, level) in Difficulty.values.indexed) {
      final part = qs.sublist(i * 5, i * 5 + 5);
      expect(part.every((q) => q.level == level), isTrue);
      expect({for (final q in part) q.kind}, Daily.kinds.toSet());
    }
    expect({for (final q in qs) q.target.id}, hasLength(15));
    for (final q in qs) {
      expect(q.choices, hasLength(4));
      expect(q.choices.map((c) => c.id), contains(q.target.id));
      if (q.kind!.tab == QuizTab.outlines) expect(drawable(q.target), isTrue);
    }
  });

  test('one result per day, a streak of days in a row', () {
    QuizRecord day(String d) => QuizRecord(
      mode: QuizMode.daily,
      continent: d,
      score: 10,
      total: 15,
      elapsed: const Duration(seconds: 90),
      at: DateTime.parse(d),
      missed: const [],
    );
    final s = StatsStore()
      ..add(day('2026-12-10'))
      ..add(day('2026-12-12'))
      ..add(day('2026-12-13'));
    expect(s.daily('2026-12-13'), isNotNull);
    expect(s.daily('2026-12-11'), isNull);
    expect(s.dailyStreak('2026-12-13'), 2);
    // Not played yet today: the streak still counts up to yesterday.
    expect(s.dailyStreak('2026-12-14'), 2);
    expect(s.dailyStreak('2026-12-15'), 0);
    expect(quizKey(QuizMode.daily, '2026-12-13').boardId, 'world/daily/2026-12-13');
  });
}
