import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/atlas.dart';
import '../../core/data/country.dart';
import '../../core/data/stats_store.dart';
import '../../quiz/mode_spec.dart';
import '../../quiz/quiz_session.dart';
import '../../ui/flag_image.dart';
import '../maps/map_view.dart';
import '../../ui/pressable.dart';
import '../flags/flag_quiz_screen.dart' show formatDuration;

/// End of a quiz: the score, big, then what was missed. Showing it records
/// the result once.
class ResultsView extends StatefulWidget {
  const ResultsView({
    super.key,
    required this.mode,
    required this.continent,
    required this.score,
    required this.total,
    required this.elapsed,
    required this.missed,
    required this.asked,
    this.atlas = AtlasId.world,
    this.showCapitals = false,
    required this.onRetry,
    required this.onDone,
  });

  ResultsView.of(
    QuizSession session, {
    Key? key,
    required QuizMode mode,
    required String? continent,
    AtlasId atlas = AtlasId.world,
    bool showCapitals = false,
    required VoidCallback onRetry,
    required VoidCallback onDone,
  }) : this(
          mode: mode,
          continent: continent,
          atlas: atlas,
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

  final QuizMode mode;
  final String? continent;
  final int score;
  final int total;
  final Duration elapsed;
  final List<Country> missed;

  /// Ids of every country in the quiz, saved for the progress map.
  final List<String> asked;

  /// Countries or US states.
  final AtlasId atlas;

  /// List each missed country with its capital.
  final bool showCapitals;
  final VoidCallback onRetry;
  final VoidCallback onDone;

  @override
  State<ResultsView> createState() => _ResultsViewState();
}

class _ResultsViewState extends State<ResultsView> {
  /// Best earlier result, read before this one is saved.
  QuizRecord? _previousBest;

  @override
  void initState() {
    super.initState();
    final w = widget;
    final stats = context.getInheritedWidgetOfExactType<AppScope>()!.stats;
    _previousBest = stats.best(w.mode, w.continent, w.atlas);
    final record = QuizRecord(
      mode: w.mode,
      continent: w.continent,
      score: w.score,
      total: w.total,
      elapsed: w.elapsed,
      at: DateTime.now(),
      missed: [for (final c in w.missed) c.id],
      asked: w.asked,
      atlas: w.atlas,
    );
    // After this frame: Home and Stats listen, and must not rebuild mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) => stats.add(record));
  }

  String get _bestLine {
    final b = _previousBest;
    final w = widget;
    if (b == null) return 'Finished in ${formatDuration(w.elapsed)}';
    final ratio = w.total == 0 ? 0 : w.score / w.total;
    final better = ratio > b.ratio || ratio == b.ratio && w.elapsed < b.elapsed;
    return better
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
              const SizedBox(height: Space.xxl),
              if (missed.isNotEmpty) ...[
                _MissedMap(atlas: widget.atlas, region: widget.continent, missed: {for (final c in missed) c.id}),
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
                              Expanded(child: Text(c.name, style: TextStyles.body.copyWith(color: p.label))),
                              if (showCapitals)
                                Flexible(child: Text(c.capital, textAlign: TextAlign.end, style: TextStyles.body.copyWith(color: p.secondaryLabel))),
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
            Expanded(child: _Button(label: 'Done', onTap: onDone, primary: false)),
            const SizedBox(width: Space.m),
            Expanded(child: _Button(label: 'Try again', onTap: onRetry, primary: true)),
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
        decoration: BoxDecoration(color: primary ? p.accent : p.surface, borderRadius: BorderRadius.circular(Radii.row)),
        child: Text(label, style: TextStyles.bodyStrong.copyWith(color: primary ? p.onAccent : p.label)),
      ),
    );
  }
}

/// The quiz region with every missed country marked, so misses read as places.
class _MissedMap extends StatelessWidget {
  const _MissedMap({required this.atlas, required this.region, required this.missed});

  final AtlasId atlas;
  final String? region;
  final Set<String> missed;

  @override
  Widget build(BuildContext context) {
    final atlas = AppScope.of(context).atlas(this.atlas);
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
