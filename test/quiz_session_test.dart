import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/core/data/country.dart';
import 'package:geo_quiz/quiz/grader.dart';
import 'package:geo_quiz/quiz/question.dart';
import 'package:geo_quiz/quiz/quiz_session.dart';

Country _c(String id, String sub, String cont) => Country(
      id: id, name: id, aliases: [id], continent: cont, subregion: sub,
      capitals: const [], capitalAliases: const [], capitalAt: const [0, 0], landlocked: false, status: 'member', flag: '',
    );

void main() {
  final all = [
    _c('A', 'West', 'X'), _c('B', 'West', 'X'), _c('C', 'West', 'X'),
    _c('D', 'West', 'X'), _c('E', 'East', 'X'), _c('F', 'Far', 'Y'),
  ];

  test('distractors prefer the same subregion and include the target once', () {
    final qs = buildQuestions([all[0]], all, choiceCount: 4, random: Random(1));
    final ids = qs.single.choices.map((c) => c.id).toSet();
    expect(ids, {'A', 'B', 'C', 'D'});
  });

  test('session scores, ignores double submits and lists missed', () async {
    final s = QuizSession<String?>(questions: buildQuestions(all.take(2).toList(), all), grader: const IdGrader());
    final first = s.current.target.id;
    expect((await s.submit(first))!.correct, isTrue);
    expect(await s.submit('nope'), isNull);
    s.next();
    expect((await s.submit(null))!.correct, isFalse);
    s.next();
    expect(s.isDone, isTrue);
    expect(s.correctCount, 1);
    expect(s.missed.single.target.id, isNot(first));
  });
}
