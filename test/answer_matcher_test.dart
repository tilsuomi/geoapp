import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/core/text/answer_matcher.dart';
import 'package:geo_quiz/core/text/normalize.dart';

void main() {
  final countries = (jsonDecode(File('assets/data/countries.json').readAsStringSync()) as List)
      .cast<Map<String, dynamic>>();
  final matcher = AnswerMatcher<String>({
    for (final c in countries) c['id'] as String: (c['aliases'] as List).cast<String>(),
  });

  test('normalize', () {
    expect(normalizeAnswer("Côte d'Ivoire"), 'cotedivoire');
    expect(normalizeAnswer('St. Lucia'), 'saintlucia');
    expect(normalizeAnswer('The Gambia'), 'gambia');
    expect(normalizeAnswer('Bosnia & Herzegovina'), 'bosniaandherzegovina');
    expect(normalizeAnswer('Guinea-Bissau'), 'guineabissau');
  });

  test('accepts names and curated abbreviations', () {
    expect(matcher.lookup('DRC'), 'COD');
    expect(matcher.lookup('democratic republic of the congo'), 'COD');
    expect(matcher.lookup('uae'), 'ARE');
    expect(matcher.lookup('Ivory Coast'), 'CIV');
    expect(matcher.lookup("cote d'ivoire"), 'CIV');
    expect(matcher.lookup('usa'), 'USA');
    expect(matcher.lookup('St Kitts and Nevis'), 'KNA');
  });

  test('rejects ISO codes and partial names', () {
    expect(matcher.lookup('CD'), isNull);
    expect(matcher.lookup('BA'), isNull);
    expect(matcher.lookup('Austr'), isNull);
  });

  test('prefix rule delays Niger only while Nigeria is open', () {
    expect(matcher.lookup('Niger'), 'NER');
    expect(matcher.mightBeLonger('Niger', (_) => true), isTrue);
    expect(matcher.mightBeLonger('Niger', (id) => id != 'NGA'), isFalse);
    // Same-country longer alias must not delay.
    expect(matcher.mightBeLonger('United States', (id) => id != 'UMI'), isFalse);
    expect(matcher.mightBeLonger('Chad', (_) => true), isFalse);
  });

  test('forgives one typo on longer names, never when ambiguous or short', () {
    expect(matcher.lookup('Columbia'), isNull);
    expect(matcher.near('Columbia'), 'COL');
    expect(matcher.near('Argnetina'), 'ARG'); // swapped letters
    expect(matcher.near('Venezula'), 'VEN'); // dropped letter
    expect(matcher.near('Sambia'), isNull); // Gambia or Zambia
    expect(matcher.near('Irak'), isNull); // too short to guess
    expect(matcher.near('Clmbia'), isNull); // two letters off
  });
}
