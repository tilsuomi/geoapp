import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/core/data/graticule.dart';
import 'package:geo_quiz/core/data/world_map.dart';

void main() {
  final map = WorldMap.parse(ByteData.sublistView(File('assets/data/world.bin').readAsBytesSync()));

  test('every shape parses with an outline', () {
    expect(map.shapes.length, greaterThan(240));
    expect(map.byId.keys, containsAll(['FRA', 'VAT', 'LSO', 'ZAF', 'UNK']));
  });

  test('a tap inside France hits France at world zoom', () {
    expect(map.hitTest(map.byId['FRA']!.mainBounds.center, 1)?.id, 'FRA');
  });

  test('microstates win through their circle; enclaves beat their surroundings', () {
    // At world zoom Vatican is far below the tap threshold, so its circle wins over Italy.
    expect(map.hitTest(map.byId['VAT']!.label, 0.5)?.id, 'VAT');
    // Lesotho sits in a hole of South Africa.
    expect(map.hitTest(map.byId['LSO']!.label, 50)?.id, 'LSO');
  });

  test('every quiz country has its capital inside or next to its outline', () {
    final quiz = map.shapes.where((s) => s.inQuiz).toList();
    expect(quiz.where((s) => s.capital == null), isEmpty);
    // Paris lies in mainland France; a tap on it finds France's dot.
    final paris = map.byId['FRA']!.capital!;
    expect(map.byId['FRA']!.path.contains(paris), isTrue);
    expect(map.hitTestCapital(paris, 4)?.id, 'FRA');
    expect(map.hitTestCapital(map.byId['FRA']!.label, 40), isNull);
  });

  test('graticule projection matches the projected capitals', () {
    for (final (id, lat, lon) in [('FRA', 48.86, 2.35), ('AUS', -35.28, 149.13), ('USA', 38.9, -77.01)]) {
      final d = (equalEarth(lat, lon, map.size.height) - map.byId[id]!.capital!).distance;
      expect(d, lessThan(3), reason: id);
    }
  });

  test('framing a region ignores far-off territories', () {
    final europe = map.frame(['FRA', 'DEU', 'ESP']);
    expect(europe.width, lessThan(map.size.width / 4)); // French Guiana excluded
    expect(europe.contains(map.byId['DEU']!.label), isTrue);
  });

  test('water hits nothing', () {
    // Middle of the Pacific.
    expect(map.hitTest(const Offset(30, 500), 1), isNull);
  });

  test('detailed outlines line up with the light ones', () {
    for (final s in map.shapes.where((s) => s.inQuiz)) {
      final a = s.bounds, b = s.detail.getBounds();
      // The detailed level only adds (small islands, e.g. Easter Island for Chile).
      final grown = b.inflate(3);
      expect(grown.contains(a.topLeft) && grown.contains(a.bottomRight), isTrue, reason: '${s.id} $a $b');
    }
    expect(map.byId['NOR']!.pathAt(0.5), same(map.byId['NOR']!.path));
    expect(map.byId['NOR']!.pathAt(4), same(map.byId['NOR']!.detail));
  });
}
