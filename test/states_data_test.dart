import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/core/data/country.dart';
import 'package:geo_quiz/core/data/world_map.dart';

void main() {
  final states = (jsonDecode(File('assets/data/states.json').readAsStringSync()) as List)
      .cast<Map<String, dynamic>>()
      .map(Country.fromJson)
      .toList();
  final map = WorldMap.parse(ByteData.sublistView(File('assets/data/us.bin').readAsBytesSync()), grid: false);

  test('50 states in four regions, each with a flag and an outline', () {
    expect(states, hasLength(50));
    expect({for (final s in states) s.continent}, {'Northeast', 'Midwest', 'South', 'West'});
    for (final s in states) {
      expect(File(s.flagAsset).existsSync(), isTrue, reason: s.id);
      expect(map.byId[s.id], isNotNull, reason: s.id);
    }
    expect(map.shapes, hasLength(50));
  });

  test('every capital dot lies inside its own state', () {
    for (final s in states) {
      final shape = map.byId[s.id]!;
      expect(shape.detail.contains(shape.capital!), isTrue, reason: '${s.capital}, ${s.name}');
    }
  });

  test('no flag colours shapes through CSS, which the SVG compiler ignores', () {
    final svgs = [
      ...Directory('assets/flags').listSync().whereType<File>(),
      ...Directory('assets/flags/us').listSync().whereType<File>(),
    ].where((f) => f.path.endsWith('.svg'));
    for (final f in svgs) {
      expect(f.readAsStringSync().contains('<style'), isFalse, reason: f.path);
    }
  });
}
