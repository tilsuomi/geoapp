import 'dart:convert';
import 'dart:io';

/// The latest release's tag, such as 'v1.1.0', from GitHub's public API.
Future<String?> fetchLatestTag() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final request = await client.getUrl(Uri.parse('https://api.github.com/repos/tilsuomi/geoapp/releases/latest'));
    request.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
    request.headers.set(HttpHeaders.userAgentHeader, 'Geotopia');
    final response = await request.close().timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) return null;
    final body = jsonDecode(await response.transform(utf8.decoder).join());
    return body is Map && body['tag_name'] is String ? body['tag_name'] as String : null;
  } finally {
    client.close();
  }
}
