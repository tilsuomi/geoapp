import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/core/data/atlas.dart';
import 'package:geo_quiz/core/data/stats_store.dart';
import 'package:geo_quiz/features/stats/stats_screen.dart' show playedOn;
import 'package:geo_quiz/quiz/mode_spec.dart';
import 'package:shared_preferences/shared_preferences.dart';

QuizRecord _r(int score, {int seconds = 60, String? continent = 'Europe', List<String> missed = const []}) => QuizRecord(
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
    final best = s.best(QuizMode.flagChoice, 'Europe')!;
    expect((best.score, best.elapsed.inSeconds), (18, 70));
    expect(s.best(QuizMode.flagTyped, 'Europe'), isNull);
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
    first.lastPlayed.value = (mode: QuizMode.capitalFind, continent: null, atlas: AtlasId.world);

    final second = await StatsStore.load();
    expect(second.records.single.missed, ['ITA']);
    expect(second.lastPlayed.value, (mode: QuizMode.capitalFind, continent: null, atlas: AtlasId.world));
  });

  test('corrupt stored data is ignored, not fatal', () async {
    SharedPreferences.setMockInitialValues({'records.v1': 'not json'});
    expect((await StatsStore.load()).records, isEmpty);
  });

  test('reset forgets results and the continue target, also after restart', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await StatsStore.load();
    s.add(_r(3));
    s.lastPlayed.value = (mode: QuizMode.flagTyped, continent: 'Asia', atlas: AtlasId.us);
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
      ..add(QuizRecord(
        mode: QuizMode.mapFind,
        continent: 'Asia',
        score: 0,
        total: 1,
        elapsed: Duration.zero,
        at: DateTime(2026),
        missed: const ['JPN'],
      ));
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
