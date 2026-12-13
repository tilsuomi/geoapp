import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/core/data/country.dart';
import 'package:geo_quiz/core/text/answer_matcher.dart';
import 'package:geo_quiz/quiz/name_all_session.dart';

void main() {
  final all = (jsonDecode(File('assets/data/countries.json').readAsStringSync()) as List)
      .cast<Map<String, dynamic>>()
      .map(Country.fromJson)
      .toList();
  final matcher = AnswerMatcher({for (final c in all) c.id: c.aliases});
  NameAllSession africa() => NameAllSession(region: all.where((c) => c.continent == 'Africa').toList(), matcher: matcher);

  test('accepts names and abbreviations once', () {
    final s = africa();
    expect(s.check('DRC').outcome, NameOutcome.accepted);
    expect(s.check('Democratic Republic of the Congo').outcome, NameOutcome.alreadyNamed);
    expect(s.check('Kenya').outcome, NameOutcome.accepted);
    expect(s.named, {'COD', 'KEN'});
  });

  test('Niger waits while Nigeria is open, then submits instantly', () {
    final s = africa();
    expect(s.check('Niger').outcome, NameOutcome.waiting);
    expect(s.check('Nigeria').outcome, NameOutcome.accepted);
    expect(s.check('Niger').outcome, NameOutcome.accepted);
  });

  test('Enter forces a waiting answer', () {
    final s = africa();
    expect(s.check('Niger', force: true).outcome, NameOutcome.accepted);
  });

  test('countries outside the region and partial names are not counted', () {
    final s = africa();
    expect(s.check('France').outcome, NameOutcome.notInRegion);
    expect(s.check('Keny').outcome, NameOutcome.none);
    expect(s.named, isEmpty);
  });

  test('naming everything finishes; giving up lists the rest', () {
    final s = NameAllSession(region: all.where((c) => c.subregion == 'Northern Africa').toList(), matcher: matcher);
    for (final c in s.region.skip(1)) {
      s.check(c.name, force: true);
    }
    expect(s.isDone, isFalse);
    s.giveUp();
    expect(s.isDone, isTrue);
    expect(s.missed.single.id, s.region.first.id);
  });
}
