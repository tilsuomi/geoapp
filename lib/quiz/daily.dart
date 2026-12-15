import 'dart:math';

import '../core/data/country.dart';
import '../core/data/extras.dart';
import 'mode_spec.dart';
import 'question.dart';

/// The Daily Geotopia: 15 questions, the same for everyone on a given day.
abstract final class Daily {
  static const length = 15;

  /// One of each kind per difficulty, so a day has three of each.
  static const kinds = [
    QuizMode.flagChoice,
    QuizMode.capitalChoice,
    QuizMode.outlineChoice,
    QuizMode.outlineFlag,
    QuizMode.outlinePick,
  ];

  /// "2026-12-13", the local calendar day: the board and the seed.
  static String dayOf(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  static String get today => dayOf(DateTime.now());

  /// Today's questions: five easy, five medium, five hard, in that order.
  /// Easy asks the best-known countries (by how often their flag is read
  /// about) with options from elsewhere; hard the least known, with
  /// look-alike flags as options. Places under 1,000 km² never get a shape
  /// question. Depends only on [day] and the bundled data, never on
  /// settings, so every player gets the same quiz.
  static List<Question> build(String day, List<Country> countries, Extras extras, bool Function(Country) drawable) {
    final rng = DailyRandom(int.parse(day.replaceAll('-', '')));
    int fame(Country c) => extras[c.id]?.flagViews ?? 0;
    final ranked = [...countries]
      ..sort((a, b) {
        final f = fame(b).compareTo(fame(a));
        return f != 0 ? f : a.id.compareTo(b.id);
      });
    final n = ranked.length;
    final tiers = {
      Difficulty.easy: ranked.sublist(0, n * 3 ~/ 10),
      Difficulty.medium: ranked.sublist(n * 3 ~/ 10, n * 65 ~/ 100),
      Difficulty.hard: ranked.sublist(n * 65 ~/ 100),
    };
    final drawn = countries.where(drawable).toList();
    final used = <String>{};
    final out = <Question>[];
    for (final MapEntry(key: level, value: tier) in tiers.entries) {
      final kinds = [...Daily.kinds]..shuffle(rng);
      for (final kind in kinds) {
        final shape = kind.tab == QuizTab.outlines;
        final pool = [for (final c in tier) if (!used.contains(c.id) && (!shape || drawable(c))) c];
        final target = pool[rng.nextInt(pool.length)];
        used.add(target.id);
        final q = buildQuestions(
          [target],
          kind == QuizMode.outlinePick ? drawn : countries,
          choiceCount: 4,
          // Look-alike options are about flags; hard shapes and capitals
          // take neighbours instead.
          difficulty: level == Difficulty.hard && kind != QuizMode.flagChoice && kind != QuizMode.outlineFlag
              ? Difficulty.medium
              : level,
          extras: extras,
          random: rng,
        ).single;
        out.add(Question(target, choices: q.choices, kind: kind, level: level));
      }
    }
    return out;
  }
}

/// Mulberry32: tiny, and the same sequence on every platform (dart:math's
/// seeded Random is not promised to match between native and web), so a
/// day's quiz is identical everywhere.
class DailyRandom implements Random {
  DailyRandom(int seed) : _state = seed & 0xFFFFFFFF;

  int _state;

  int _next32() {
    _state = (_state + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _state;
    t = _imul(t ^ (t >>> 15), t | 1);
    t ^= (t + _imul(t ^ (t >>> 7), t | 61)) & 0xFFFFFFFF;
    return (t ^ (t >>> 14)) & 0xFFFFFFFF;
  }

  /// 32-bit multiply, low 32 bits, without relying on 64-bit ints (web).
  static int _imul(int a, int b) {
    final lo = (a & 0xFFFF) * b;
    final hi = (((a >>> 16) * b) & 0xFFFF) << 16;
    return (lo + hi) & 0xFFFFFFFF;
  }

  @override
  int nextInt(int max) => (nextDouble() * max).floor();

  @override
  double nextDouble() => _next32() / 4294967296;

  @override
  bool nextBool() => _next32() & 1 == 1;
}
