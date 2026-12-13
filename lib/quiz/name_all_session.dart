import '../core/data/country.dart';
import '../core/text/answer_matcher.dart';

enum NameOutcome {
  /// Counted; clear the input.
  accepted,

  /// Valid, but a longer unnamed answer starts the same way ("Niger" while
  /// "Nigeria" is open). Submit after a short pause or on Enter.
  waiting,
  alreadyNamed,
  notInRegion,

  /// Not a complete accepted name (yet).
  none,
}

/// "Name every country in a region" from memory, in any order.
class NameAllSession {
  NameAllSession({required this.region, required this.matcher}) : _ids = {for (final c in region) c.id} {
    _clock.start();
  }

  final List<Country> region;
  final AnswerMatcher<String> matcher;
  final Set<String> _ids;
  final named = <String>{};
  final _clock = Stopwatch();
  bool _gaveUp = false;

  Duration get elapsed => _clock.elapsed;
  bool get isDone => _gaveUp || named.length == region.length;
  List<Country> get missed => [for (final c in region) if (!named.contains(c.id)) c];

  /// Checks [input]. With [force] (Enter, or the pause after [NameOutcome.waiting])
  /// a valid answer is accepted even if a longer one could still follow.
  /// [near] is true when a typo was forgiven, which only happens with [force].
  ({NameOutcome outcome, String? id, bool near}) check(String input, {bool force = false}) {
    final exact = matcher.lookup(input);
    final id = exact ?? (force ? matcher.near(input) : null);
    final near = exact == null;
    if (id == null || isDone) return (outcome: NameOutcome.none, id: null, near: false);
    if (!_ids.contains(id)) return (outcome: NameOutcome.notInRegion, id: id, near: near);
    if (named.contains(id)) return (outcome: NameOutcome.alreadyNamed, id: id, near: near);
    if (!force && matcher.mightBeLonger(input, (other) => _ids.contains(other) && !named.contains(other))) {
      return (outcome: NameOutcome.waiting, id: id, near: near);
    }
    named.add(id);
    if (isDone) _clock.stop();
    return (outcome: NameOutcome.accepted, id: id, near: near);
  }

  void giveUp() {
    _gaveUp = true;
    _clock.stop();
  }
}
