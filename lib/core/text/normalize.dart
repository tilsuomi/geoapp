const _diacritics = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ā': 'a',
  'ç': 'c', 'č': 'c', 'ć': 'c',
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e',
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ī': 'i',
  'ñ': 'n', 'ń': 'n',
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o', 'ō': 'o',
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ū': 'u',
  'ý': 'y', 'ÿ': 'y',
  'š': 's', 'ś': 's', 'ș': 's', 'ş': 's',
  'ž': 'z', 'ź': 'z', 'ż': 'z',
  'ț': 't', 'ţ': 't', 'ł': 'l', 'đ': 'd', 'ğ': 'g', 'æ': 'ae', 'œ': 'oe', 'ß': 'ss',
};

final _nonAlnum = RegExp(r'[^a-z0-9]');

/// Reduces a typed answer or an alias to a comparison key.
///
/// "Côte d'Ivoire" -> "cotedivoire", "St. Lucia" -> "saintlucia",
/// "The Gambia" -> "gambia", "Bosnia & Herzegovina" -> "bosniaandherzegovina".
String normalizeAnswer(String input) {
  final lower = input.toLowerCase().trim();
  final plain = StringBuffer();
  for (final ch in lower.split('')) {
    plain.write(_diacritics[ch] ?? ch);
  }
  final words = plain
      .toString()
      .replaceAll('&', ' and ')
      .split(RegExp(r'[\s\-.,]+'))
      .where((w) => w.isNotEmpty)
      .map((w) => w == 'st' ? 'saint' : w)
      .toList();
  if (words.length > 1 && words.first == 'the') words.removeAt(0);
  return words.join().replaceAll(_nonAlnum, '');
}
