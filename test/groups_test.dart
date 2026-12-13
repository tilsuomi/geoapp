import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every flag group names real quiz countries', () {
    final ids = {for (final c in jsonDecode(File('assets/data/countries.json').readAsStringSync()) as List) c['id']};
    for (final g in jsonDecode(File('assets/data/groups.json').readAsStringSync()) as List) {
      final missing = (g['ids'] as List).where((id) => !ids.contains(id));
      expect(missing, isEmpty, reason: g['name'] as String);
    }
  });
}
