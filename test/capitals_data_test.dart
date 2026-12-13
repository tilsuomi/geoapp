import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/core/data/country.dart';
import 'package:geo_quiz/core/text/answer_matcher.dart';

void main() {
  final countries = (jsonDecode(File('assets/data/countries.json').readAsStringSync()) as List)
      .cast<Map<String, dynamic>>()
      .map(Country.fromJson)
      .toList();
  final matcher = AnswerMatcher({for (final c in countries) c.id: c.capitalAliases});

  test('capital aliases resolve to their country', () {
    expect(matcher.lookup('Kyiv'), 'UKR');
    expect(matcher.lookup('Kiev'), 'UKR');
    expect(matcher.lookup('washington dc'), 'USA');
    expect(matcher.lookup('Pretoria'), 'ZAF');
    expect(matcher.lookup('Cape Town'), 'ZAF');
    expect(matcher.lookup('La Paz'), 'BOL');
    expect(matcher.lookup('Sucre'), 'BOL');
  });

  test('no capital spelling is claimed by two countries', () {
    final seen = <String, String>{};
    for (final c in countries) {
      for (final a in c.capitalAliases) {
        final prev = seen[a.toLowerCase()];
        expect(prev == null || prev == c.id, isTrue, reason: '$a: $prev and ${c.id}');
        seen[a.toLowerCase()] = c.id;
      }
    }
  });
}
