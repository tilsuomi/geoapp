import '../../quiz/mode_spec.dart';
import 'stats_store.dart';

/// One run on a leaderboard.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.player,
    required this.score,
    required this.total,
    required this.elapsed,
    required this.at,
    this.mine = false,
  });

  /// Display name; "You" on this device.
  final String player;
  final int score;

  /// Questions asked; for streak games, equal to [score].
  final int total;
  final Duration elapsed;
  final DateTime at;

  /// This player's own run, to highlight.
  final bool mine;
}

/// Fastest and best runs per quiz variant, one board per [QuizKey.boardId].
///
/// Today only [DeviceLeaderboard] exists. Once accounts arrive (Phase 8), an
/// online board implements this too: [submit] posts the run to the server
/// under the signed-in player, [top] reads everyone's best runs, and the
/// results screen and Stats show whichever board [AppScope] holds without
/// changing. The server must rank exactly as [QuizRecord.beats] does, and
/// should accept only runs whose time is plausible for the question count.
abstract interface class Leaderboard {
  /// Heading over the list: "On this device" or "Everyone".
  String get title;

  /// The best runs on [key]'s board, best first.
  Future<List<LeaderboardEntry>> top(QuizKey key, {int limit = 10});

  /// Records a finished run.
  Future<void> submit(QuizRecord record);
}

/// This device's own best runs, read from the saved results.
class DeviceLeaderboard implements Leaderboard {
  DeviceLeaderboard(this.stats);

  final StatsStore stats;

  @override
  String get title => 'Your best runs';

  @override
  Future<List<LeaderboardEntry>> top(QuizKey key, {int limit = 10}) async => [
    for (final r in stats.top(key, limit: limit))
      LeaderboardEntry(player: 'You', score: r.score, total: r.total, elapsed: r.elapsed, at: r.at, mine: true),
  ];

  /// Nothing to send: results are already saved in [stats].
  @override
  Future<void> submit(QuizRecord record) async {}
}
