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
