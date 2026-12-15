import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/core/update/update_check.dart';

void main() {
  test('only a higher version counts as an update', () {
    expect(isNewer('v1.1.0', '1.0.0'), isTrue);
    expect(isNewer('v1.0.10', '1.0.9'), isTrue);
    expect(isNewer('v2.0.0', '1.9.9+5'), isTrue);
    expect(isNewer('v1.0.0', '1.0.0'), isFalse);
    expect(isNewer('v0.9.0', '1.0.0'), isFalse);
    expect(isNewer('nightly', '1.0.0'), isFalse);
  });
}
