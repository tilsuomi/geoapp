import 'dart:math';

import '../core/data/country.dart';
import '../core/data/extras.dart';
import 'mode_spec.dart';

class Question {
  const Question(this.target, {this.choices = const [], this.kind, this.level});

  final Country target;

  /// Options for multiple choice, target included. Empty for typed answers.
  final List<Country> choices;

  /// In the mixed quiz, the mode this question is asked in; otherwise null
  /// and the quiz's own mode applies.
  final QuizMode? kind;

  /// In the Daily Geotopia, how hard this question is; shown with it.
  final Difficulty? level;
}

/// The places a flag quiz at [difficulty] asks about: easy keeps the
/// best-known 40% of [pool], hard the least-known half, each at least ten
/// (or all of a smaller pool). Known means read about on Wikipedia.
List<Country> byDifficulty(List<Country> pool, Difficulty difficulty, Extras extras) {
  if (difficulty == Difficulty.medium || extras.byId.isEmpty) return pool;
  int views(Country c) => extras[c.id]?.flagViews ?? 0;
  final sorted = [...pool]..sort((a, b) => views(b).compareTo(views(a)));
  final n = sorted.length;
  final keep = max(min(n, 10), (n * (difficulty == Difficulty.easy ? 0.4 : 0.5)).round());
  return difficulty == Difficulty.easy ? sorted.take(keep).toList() : sorted.skip(n - keep).toList();
}

/// Up to [count] questions from [pool]. With [choiceCount] > 0, each question
/// gets distractors from [all]:
/// - medium: the same subregion first, then the same continent, so options
///   look plausible rather than random;
/// - easy: well-known flags from elsewhere in the world, none look-alikes;
/// - hard: the flags that look most like the answer (Ireland for Ivory
///   Coast), then the same subregion.
/// [kinds] makes a mixed quiz: each question gets one of them at random.
List<Question> buildQuestions(
  List<Country> pool,
  List<Country> all, {
  int count = 20,
  int choiceCount = 0,
  Difficulty difficulty = Difficulty.medium,
  Extras extras = Extras.empty,
  List<QuizMode> kinds = const [],
  Random? random,
}) {
  final rng = random ?? Random();
  final targets = [...pool]..shuffle(rng);
  final byId = {for (final c in all) c.id: c};
  final views = [for (final c in all) extras[c.id]?.flagViews ?? 0]..sort();
  final median = views.isEmpty ? 0 : views[views.length ~/ 2];

  List<Country> distractors(Country target) {
    final others = all.where((c) => c.id != target.id).toList()..shuffle(rng);
    final alike = extras[target.id]?.similar ?? const [];
    switch (difficulty) {
      case Difficulty.easy when extras.byId.isNotEmpty:
        bool known(Country c) => (extras[c.id]?.flagViews ?? 0) >= median;
        final far = others.where((c) => c.subregion != target.subregion && !alike.contains(c.id) && known(c)).toList();
        return far.length >= choiceCount - 1 ? far : others;
      case Difficulty.hard:
        final first = [for (final id in alike) ?byId[id]];
        int rank(Country c) => c.subregion == target.subregion ? 0 : (c.continent == target.continent ? 1 : 2);
        others.sort((a, b) => rank(a).compareTo(rank(b)));
        return [...first, ...others.where((c) => !first.contains(c))];
      case _:
        int rank(Country c) => c.subregion == target.subregion ? 0 : (c.continent == target.continent ? 1 : 2);
        return others..sort((a, b) => rank(a).compareTo(rank(b)));
    }
  }

  return targets.take(count).map((target) {
    final kind = kinds.isEmpty ? null : kinds[rng.nextInt(kinds.length)];
    final n = kind?.choices ?? choiceCount;
    if (n == 0) return Question(target, kind: kind);
    final choices = [target, ...distractors(target).take(n - 1)]..shuffle(rng);
    return Question(target, choices: choices, kind: kind);
  }).toList();
}
