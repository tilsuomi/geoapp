import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/country.dart';
import '../../core/data/leaderboard.dart';
import '../../core/data/stats_store.dart';
import '../../quiz/mode_spec.dart';
import '../../quiz/quiz_session.dart';
import '../../ui/flag_image.dart';
import '../../ui/leaderboard_list.dart';
import '../maps/map_view.dart';
import '../../ui/pressable.dart';
import '../flags/flag_quiz_screen.dart' show formatDuration;

/// End of a quiz: the score, big, then what was missed. Showing it records
/// the result once.
class ResultsView extends StatefulWidget {
  const ResultsView({
    super.key,
    required this.quiz,
    required this.score,
    required this.total,
    required this.elapsed,
    required this.missed,
    required this.asked,
    this.showCapitals = false,
    required this.onRetry,
    required this.onDone,
  });

  ResultsView.of(
    QuizSession session, {
    Key? key,
    required QuizKey quiz,
    bool showCapitals = false,
    required VoidCallback? onRetry,
    required VoidCallback onDone,
  }) : this(
         quiz: quiz,
         showCapitals: showCapitals,
         key: key,
         score: session.correctCount,
         total: session.questions.length,
         elapsed: session.elapsed,
         missed: [for (final q in session.missed) q.target],
         asked: [for (final q in session.questions) q.target.id],
         onRetry: onRetry,
         onDone: onDone,
       );

  /// Which quiz variant: mode, region, atlas, difficulty, borders.
  final QuizKey quiz;
  final int score;
  final int total;
  final Duration elapsed;
  final List<Country> missed;

  /// Ids of every country in the quiz, saved for the progress map.
  final List<String> asked;

  /// List each missed country with its capital.
  final bool showCapitals;
  /// Null when there is no second try (the Daily Geotopia).
  final VoidCallback? onRetry;
  final VoidCallback onDone;

  @override
  State<ResultsView> createState() => _ResultsViewState();
}

class _ResultsViewState extends State<ResultsView> {
  /// Best earlier result, read before this one is saved.
  QuizRecord? _previousBest;

  /// This variant's best runs, this one included once saved.
  List<LeaderboardEntry> _board = const [];
  late final QuizRecord _record;

  @override
  void initState() {
    super.initState();
    final w = widget;
    final scope = context.getInheritedWidgetOfExactType<AppScope>()!;
    final stats = scope.stats;
    _previousBest = stats.best(w.quiz);
    final q = w.quiz;
    final record = _record = QuizRecord(
      mode: q.mode,
      continent: q.continent,
      atlas: q.atlas,
      difficulty: q.difficulty,
      borders: q.borders,
      score: w.score,
      total: w.total,
      elapsed: w.elapsed,
      at: DateTime.now(),
      missed: [for (final c in w.missed) c.id],
      asked: w.asked,
    );
    // After this frame: Home and Stats listen, and must not rebuild mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      stats.add(record);
      await scope.leaderboard.submit(record);
      final board = await scope.leaderboard.top(q, limit: 5);
      if (mounted) setState(() => _board = board);
    });
  }

  String get _bestLine {
    final b = _previousBest;
    final w = widget;
    if (b == null) return 'Finished in ${formatDuration(w.elapsed)}';
    return _record.beats(b)
        ? 'New best · ${formatDuration(w.elapsed)}'
        : 'Finished in ${formatDuration(w.elapsed)} · best ${b.score} / ${b.total} in ${formatDuration(b.elapsed)}';
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final ResultsView(:score, :total, :missed, :showCapitals, :onRetry, :onDone) = widget;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(top: Space.xxl),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('$score', style: TextStyles.score.copyWith(color: p.label)),
                  Text(' / $total', style: TextStyles.title2.copyWith(color: p.tertiaryLabel)),
                ],
              ),
              const SizedBox(height: Space.s),
              Text(_bestLine, style: TextStyles.callout.copyWith(color: p.secondaryLabel)),
              if (widget.quiz.detail.isNotEmpty) ...[
                const SizedBox(height: Space.xs),
                Text(
                  '${widget.quiz.heading} · ${widget.quiz.detail}',
                  style: TextStyles.footnote.copyWith(color: p.tertiaryLabel),
                ),
              ],
              const SizedBox(height: Space.xxl),
              if (_board.length > 1) ...[
                Text(
                  AppScope.of(context).leaderboard.title.toUpperCase(),
                  style: TextStyles.legend.copyWith(color: p.secondaryLabel),
                ),
                const SizedBox(height: Space.s),
                LeaderboardList(entries: _board, highlight: _record.at),
                const SizedBox(height: Space.xl),
              ],
              if (missed.isNotEmpty) ...[
                _MissedMap(quiz: widget.quiz, missed: {for (final c in missed) c.id}),
                const SizedBox(height: Space.xl),
                Text('TO REVIEW', style: TextStyles.legend.copyWith(color: p.secondaryLabel)),
                const SizedBox(height: Space.s),
                DecoratedBox(
                  decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(Radii.row)),
                  child: Column(
                    children: [
                      for (final (i, c) in missed.indexed) ...[
                        if (i > 0) Divider(height: 0.5, thickness: 0.5, indent: 72, color: p.separator),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.m),
                          child: Row(
                            children: [
                              SizedBox(width: 44, child: Center(child: FlagImage(c, height: 28, width: 44, radius: 3))),
                              const SizedBox(width: Space.m),
                              Expanded(
                                child: Text(c.name, style: TextStyles.body.copyWith(color: p.label)),
                              ),
                              if (showCapitals)
                                Flexible(
                                  child: Text(
                                    c.capital,
                                    textAlign: TextAlign.end,
                                    style: TextStyles.body.copyWith(color: p.secondaryLabel),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ] else
                Text('Nothing missed.', style: TextStyles.body.copyWith(color: p.label)),
            ],
          ),
        ),
        const SizedBox(height: Space.l),
        Row(
          children: [
            Expanded(
              child: _Button(label: onRetry == null ? 'Continue' : 'Done', onTap: onDone, primary: onRetry == null),
            ),
            if (onRetry case final retry?) ...[
              const SizedBox(width: Space.m),
              Expanded(
                child: _Button(label: 'Try again', onTap: retry, primary: true),
              ),
            ],
          ],
        ),
        const SizedBox(height: Space.xl),
      ],
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({required this.label, required this.onTap, required this.primary});

  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary ? p.accent : p.surface,
          borderRadius: BorderRadius.circular(Radii.row),
        ),
        child: Text(label, style: TextStyles.bodyStrong.copyWith(color: primary ? p.onAccent : p.label)),
      ),
    );
  }
}

/// The quiz region with every missed country marked, so misses read as places.
class _MissedMap extends StatelessWidget {
  const _MissedMap({required this.quiz, required this.missed});

  final QuizKey quiz;
  final Set<String> missed;

  @override
  Widget build(BuildContext context) {
    final atlas = AppScope.of(context).atlas(quiz.atlas);
    final region = quiz.continent;
    final p = Palette.of(context);
    final ids = atlas.idsIn(region);
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.panel),
      child: SizedBox(
        height: 200,
        child: IgnorePointer(
          child: MapView(
            map: atlas.map,
            focus: region == null ? atlas.map.worldFrame : atlas.map.frame(ids),
            active: ids,
            fills: {for (final id in missed) id: p.wrong.withValues(alpha: 0.8)},
            interactive: false,
          ),
        ),
      ),
    );
  }
}
