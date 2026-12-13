import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/data/country.dart';
import '../../quiz/quiz_session.dart';
import '../../ui/flag_image.dart';
import '../../ui/pressable.dart';
import '../flags/flag_quiz_screen.dart' show formatDuration;

/// End of a quiz: the score, big, then what was missed.
class ResultsView extends StatelessWidget {
  const ResultsView({
    super.key,
    required this.score,
    required this.total,
    required this.elapsed,
    required this.missed,
    this.showCapitals = false,
    required this.onRetry,
    required this.onDone,
  });

  ResultsView.of(
    QuizSession session, {
    Key? key,
    bool showCapitals = false,
    required VoidCallback onRetry,
    required VoidCallback onDone,
  }) : this(
          showCapitals: showCapitals,
          key: key,
          score: session.correctCount,
          total: session.questions.length,
          elapsed: session.elapsed,
          missed: [for (final q in session.missed) q.target],
          onRetry: onRetry,
          onDone: onDone,
        );

  final int score;
  final int total;
  final Duration elapsed;
  final List<Country> missed;

  /// List each missed country with its capital.
  final bool showCapitals;
  final VoidCallback onRetry;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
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
              Text('Finished in ${formatDuration(elapsed)}', style: TextStyles.callout.copyWith(color: p.secondaryLabel)),
              const SizedBox(height: Space.xxl),
              if (missed.isNotEmpty) ...[
                Text('To review', style: TextStyles.footnote.copyWith(color: p.secondaryLabel, fontWeight: FontWeight.w600)),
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
