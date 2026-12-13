import 'normalize.dart';

/// Maps typed text to an answer id through an explicit alias allowlist.
class AnswerMatcher<T> {
  AnswerMatcher(Map<T, Iterable<String>> aliases) {
    for (final entry in aliases.entries) {
      for (final alias in entry.value) {
        final key = normalizeAnswer(alias);
        if (key.isNotEmpty) _index[key] = entry.key;
      }
    }
  }

  final Map<String, T> _index = {};

  /// The id whose alias equals [input] after normalization, or null.
  T? lookup(String input) => _index[normalizeAnswer(input)];

  /// For an answer with no exact match: the one id with an alias a single
  /// typo away ("Columbia" for Colombia: one letter added, dropped, changed
  /// or two swapped). Null when nothing or more than one id is that close
  /// ("Sambia": Gambia and Zambia), and for short answers, where one letter
  /// turns Iran into Iraq.
  T? near(String input) {
    final key = normalizeAnswer(input);
    if (key.length < minTypoLength) return null;
    T? found;
    for (final e in _index.entries) {
      if (e.key.length < minTypoLength || (e.key.length - key.length).abs() > 1) continue;
      if (_withinOneEdit(key, e.key)) {
        if (found != null && found != e.value) return null;
        found = e.value;
      }
    }
    return found;
  }

  static const minTypoLength = 5;

  /// True when [input] matches one id but is also the start of an alias of a
  /// *different* id that [isOpen] still accepts ("Niger" while "Nigeria" is
  /// unanswered). Callers delay auto-submit in that case so a keystroke is
  /// never swallowed.
  bool mightBeLonger(String input, bool Function(T id) isOpen) {
    final key = normalizeAnswer(input);
    final hit = _index[key];
    for (final e in _index.entries) {
      if (e.value != hit && e.key.length > key.length && e.key.startsWith(key) && isOpen(e.value)) {
        return true;
      }
    }
    return false;
  }
}

/// Optimal string alignment distance of at most 1: one insertion, deletion,
/// substitution or swap of neighbours.
bool _withinOneEdit(String a, String b) {
  if (a == b) return true;
  if (a.length == b.length) {
    final diff = [for (var i = 0; i < a.length; i++) if (a[i] != b[i]) i];
    if (diff.length == 1) return true;
    return diff.length == 2 && diff[1] == diff[0] + 1 && a[diff[0]] == b[diff[1]] && a[diff[1]] == b[diff[0]];
  }
  final (short, long) = a.length < b.length ? (a, b) : (b, a);
  var i = 0;
  while (i < short.length && short[i] == long[i]) {
    i++;
  }
  return short.substring(i) == long.substring(i + 1);
}
