import 'package:flutter/foundation.dart';

import 'fetch_stub.dart' if (dart.library.io) 'fetch_io.dart';

/// Where every release is listed, newest first, each with its downloads.
const releasesUrl = 'https://github.com/tilsuomi/geoapp/releases/latest';

/// A newer release than the one running, such as '1.1.0'; null until the
/// check finds one. Only the Mac and Windows apps check: the web app
/// updates itself.
final newerRelease = ValueNotifier<String?>(null);

/// Asks GitHub once for the latest release; silent when offline.
Future<void> checkForUpdate(String current) async {
  if (kIsWeb || !(defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.windows)) {
    return;
  }
  try {
    final tag = await fetchLatestTag();
    if (tag != null && isNewer(tag, current)) newerRelease.value = tag.replaceFirst('v', '');
  } on Object catch (e) {
    debugPrint('update check failed: $e');
  }
}

/// 'v1.2.0' is newer than '1.1.9'; anything unreadable is not.
bool isNewer(String tag, String current) {
  List<int>? parts(String v) {
    final nums = v.replaceFirst('v', '').split('+').first.split('.').map(int.tryParse).toList();
    return nums.length == 3 && !nums.contains(null) ? nums.cast<int>() : null;
  }

  final a = parts(tag), b = parts(current);
  if (a == null || b == null) return false;
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}
