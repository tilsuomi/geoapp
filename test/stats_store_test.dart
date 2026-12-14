import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/core/data/atlas.dart';
import 'package:geo_quiz/core/data/stats_store.dart';
import 'package:geo_quiz/features/stats/stats_screen.dart' show playedOn;
import 'package:geo_quiz/quiz/mode_spec.dart';
import 'package:shared_preferences/shared_preferences.dart';

QuizRecord _r(int score, {int seconds = 60, String? continent = 'Europe', List<String> missed = const []}) =>
    QuizRecord(
      mode: QuizMode.flagChoice,
      continent: continent,
      score: score,
      total: 20,
      elapsed: Duration(seconds: seconds),
      at: DateTime(2026),
      missed: missed,
    );

void main() {
  test('best prefers score, then time, within the same mode and region', () {
    final s = StatsStore()
      ..add(_r(15))
      ..add(_r(18, seconds: 90))
      ..add(_r(18, seconds: 70))
      ..add(_r(20, continent: 'Asia'));
    final best = s.best(quizKey(QuizMode.flagChoice, 'Europe'))!;
    expect((best.score, best.elapsed.inSeconds), (18, 70));
    expect(s.best(quizKey(QuizMode.flagTyped, 'Europe')), isNull);
    expect([for (final r in s.top(quizKey(QuizMode.flagChoice, 'Europe'))) r.score], [18, 18, 15]);
  });

  test('difficulty and borders keep separate boards, and survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await StatsStore.load();
    s
      ..add(_r(20))
      ..add(
        QuizRecord(
          mode: QuizMode.flagChoice,
          continent: 'Europe',
          score: 9,
          total: 20,
          elapsed: const Duration(seconds: 50),
          at: DateTime(2026),
          missed: const [],
          difficulty: Difficulty.hard,
        ),
      )
      ..add(
        QuizRecord(
          mode: QuizMode.mapFind,
          continent: 'Asia',
          score: 40,
          total: 48,
          elapsed: const Duration(minutes: 3),
          at: DateTime(2026),
          missed: const [],
          borders: false,
        ),
      );
    final again = await StatsStore.load();
    final hard = quizKey(QuizMode.flagChoice, 'Europe', difficulty: Difficulty.hard);
    expect(again.best(hard)!.score, 9);
    expect(again.best(quizKey(QuizMode.flagChoice, 'Europe'))!.score, 20);
    expect(again.best(quizKey(QuizMode.mapFind, 'Asia', borders: false))!.score, 40);
    expect(again.best(quizKey(QuizMode.mapFind, 'Asia')), isNull);
    expect(hard.boardId, 'world/flagChoice/Europe/hard');
  });

  test('settings that do not apply to a mode do not split its board', () {
    expect(quizKey(QuizMode.mapFind, null, difficulty: Difficulty.hard), quizKey(QuizMode.mapFind, null));
    expect(quizKey(QuizMode.flagChoice, null, borders: false), quizKey(QuizMode.flagChoice, null));
  });

  test('streak games rank by streak, then time', () {
    QuizRecord run(int streak, int seconds) => QuizRecord(
      mode: QuizMode.higherPopulation,
      continent: null,
      score: streak,
      total: streak,
      elapsed: Duration(seconds: seconds),
      at: DateTime(2026),
      missed: const [],
    );
    final s = StatsStore()
      ..add(run(3, 10))
      ..add(run(7, 90))
      ..add(run(7, 60));
    final best = s.best(quizKey(QuizMode.higherPopulation, null))!;
    expect((best.score, best.elapsed.inSeconds), (7, 60));
  });

  test('most missed counts across quizzes', () {
    final s = StatsStore()
      ..add(_r(1, missed: ['FRA', 'DEU']))
      ..add(_r(1, missed: ['DEU']));
    expect(s.mostMissed(), [('DEU', 2), ('FRA', 1)]);
  });

  test('records and the continue target survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final first = await StatsStore.load();
    first.add(_r(12, missed: ['ITA']));
    first.lastPlayed.value = quizKey(QuizMode.capitalFind, null, borders: false);

    final second = await StatsStore.load();
    expect(second.records.single.missed, ['ITA']);
    expect(second.lastPlayed.value, quizKey(QuizMode.capitalFind, null, borders: false));
  });

  test('corrupt stored data is ignored, not fatal', () async {
    SharedPreferences.setMockInitialValues({'records.v1': 'not json'});
    expect((await StatsStore.load()).records, isEmpty);
  });

  test('reset forgets results and the continue target, also after restart', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await StatsStore.load();
    s.add(_r(3));
    s.lastPlayed.value = quizKey(QuizMode.flagTyped, 'Asia', atlas: AtlasId.us, difficulty: Difficulty.easy);
    s.reset();
    expect(s.records, isEmpty);
    final again = await StatsStore.load();
    expect(again.records, isEmpty);
    expect(again.lastPlayed.value, isNull);
  });

  test('played-on labels', () {
    final now = DateTime(2026, 12, 13, 9);
    expect(playedOn(DateTime(2026, 12, 13, 1), now), 'today');
    expect(playedOn(DateTime(2026, 12, 12, 23), now), 'yesterday');
    expect(playedOn(DateTime(2026, 3, 2), now), '2 Mar');
    expect(playedOn(DateTime(2025, 3, 2), now), '2 Mar 2025');
  });

  test('knowledge keeps the latest answer per country, per skill', () {
    final s = StatsStore()
      ..add(_r(1, missed: ['FRA']).copyWithAsked(['FRA', 'DEU']))
      ..add(_r(1).copyWithAsked(['FRA']))
      ..add(
        QuizRecord(
          mode: QuizMode.mapFind,
          continent: 'Asia',
          score: 0,
          total: 1,
          elapsed: Duration.zero,
          at: DateTime(2026),
          missed: const ['JPN'],
        ),
      );
    final flags = s.knowledge(QuizTab.flags, (_) => const []);
    expect(flags, {'FRA': true, 'DEU': true});
    // Older results without the asked list fall back to the region.
    final maps = s.knowledge(QuizTab.maps, (r) => r == 'Asia' ? const ['JPN', 'CHN'] : const []);
    expect(maps, {'JPN': false, 'CHN': true});
  });
}

extension on QuizRecord {
  QuizRecord copyWithAsked(List<String> asked) => QuizRecord(
    mode: mode,
    continent: continent,
    score: score,
    total: total,
    elapsed: elapsed,
    at: at,
    missed: missed,
    asked: asked,
  );
}
