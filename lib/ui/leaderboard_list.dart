import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import '../core/data/leaderboard.dart';
import 'pixel.dart';
import '../core/facts.dart' show ordinal;
import '../features/flags/flag_quiz_screen.dart' show formatDuration;

/// Ranked runs on one board: rank, score, time, day. [highlight] marks the
/// run just finished.
class LeaderboardList extends StatelessWidget {
  const LeaderboardList({super.key, required this.entries, this.highlight, this.streak = false});

  final List<LeaderboardEntry> entries;
  final DateTime? highlight;

  /// Scores are streaks: show "12 in a row" rather than "12 / 20".
  final bool streak;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      decoration: pixelPanel(p),
      child: Column(
        children: [
          for (final (i, e) in entries.indexed) ...[
            if (i > 0) Divider(height: 2, thickness: 2, color: p.separator),
            Semantics(
              label:
                  '${ordinal(i + 1)}: ${_score(e)} in ${formatDuration(e.elapsed)}'
                  '${e.at == highlight ? ', this run' : ''}',
              excludeSemantics: true,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.m),
                color: e.at == highlight ? p.gold.withValues(alpha: 0.35) : null,
                child: Row(
                  children: [
                    SizedBox(
                      width: 28,
                      child: Text(
                        '${i + 1}',
                        style: TextStyles.legend.copyWith(color: i == 0 ? p.label : p.secondaryLabel, fontSize: 14),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        e.at == highlight ? '${e.player} · this run' : e.player,
                        style: TextStyles.body.copyWith(
                          color: p.label,
                          fontWeight: e.at == highlight ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                    Text(_score(e), style: TextStyles.numeric.copyWith(color: p.label, fontSize: 15)),
                    const SizedBox(width: Space.l),
                    SizedBox(
                      width: 44,
                      child: Text(
                        formatDuration(e.elapsed),
                        textAlign: TextAlign.end,
                        style: TextStyles.numeric.copyWith(color: p.secondaryLabel, fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _score(LeaderboardEntry e) => streak ? '${e.score} in a row' : '${e.score} / ${e.total}';
}
