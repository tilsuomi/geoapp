import 'dart:math';

import '../core/data/country.dart';

class Question {
  const Question(this.target, {this.choices = const []});

  final Country target;

  /// Options for multiple choice, target included. Empty for typed answers.
  final List<Country> choices;
}

/// Up to [count] questions from [pool]. With [choiceCount] > 0, each question
/// gets distractors from the same subregion first, then the same continent,
/// so options look plausible rather than random.
List<Question> buildQuestions(
  List<Country> pool,
  List<Country> all, {
  int count = 20,
  int choiceCount = 0,
  Random? random,
}) {
  final rng = random ?? Random();
  final targets = [...pool]..shuffle(rng);
  return targets.take(count).map((target) {
    if (choiceCount == 0) return Question(target);
    final others = all.where((c) => c.id != target.id).toList()..shuffle(rng);
    int rank(Country c) => c.subregion == target.subregion ? 0 : (c.continent == target.continent ? 1 : 2);
    others.sort((a, b) => rank(a).compareTo(rank(b)));
    final choices = [target, ...others.take(choiceCount - 1)]..shuffle(rng);
    return Question(target, choices: choices);
  }).toList();
}
