/// 1234567 → "1,234,567".
String groupThousands(num n) {
  final digits = n.round().abs().toString();
  final out = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

/// "949", "11,947", "68.6 million", "1.45 billion".
String formatCount(num n) {
  if (n >= 1e9) return '${_trim((n / 1e9).toStringAsFixed(2))} billion';
  if (n >= 1e6) return '${_trim((n / 1e6).toStringAsFixed(1))} million';
  return groupThousands(n);
}

/// "551,695 km²"; under 10, one decimal ("0.4 km²" for Vatican City).
String formatArea(num km2) => km2 < 10 ? '${_trim(km2.toStringAsFixed(1))} km²' : '${groupThousands(km2)} km²';

String _trim(String s) => s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "2026-12-13" → "Sun 13 Dec 2026"; without [year], "Sun 13 Dec".
String formatDay(String iso, {bool year = true}) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  return '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}${year ? ' ${d.year}' : ''}';
}
