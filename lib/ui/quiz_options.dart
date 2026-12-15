import 'package:material_ui/material_ui.dart';

import '../app/app.dart';
import '../app/theme/tokens.dart';
import '../quiz/mode_spec.dart';
import 'segmented.dart';

/// Borders shown or hidden in map quizzes; remembered across launches.
class BordersPicker extends StatelessWidget {
  const BordersPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => _Labelled(
        detail: settings.borders ? 'Every border is drawn' : 'Land only: find each place by where it lies',
        child: Segmented<bool>(
          value: settings.borders,
          options: const {true: 'Borders', false: 'Borderless'},
          onChanged: (v) => settings.borders = v,
        ),
      ),
    );
  }
}

/// Easy, medium or hard flag quizzes; remembered across launches.
class DifficultyPicker extends StatelessWidget {
  const DifficultyPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => _Labelled(
        label: 'Difficulty',
        detail: settings.difficulty.detail,
        child: Segmented<Difficulty>(
          value: settings.difficulty,
          options: {for (final d in Difficulty.values) d: d.label},
          onChanged: (v) => settings.difficulty = v,
        ),
      ),
    );
  }
}

class _Labelled extends StatelessWidget {
  const _Labelled({this.label, required this.detail, required this.child});

  /// Heading above the control; none when the options name themselves.
  final String? label;
  final String detail;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (label case final label?) ...[
            Semantics(
              header: true,
              child: Text(
                label,
                style: TextStyles.callout.copyWith(color: p.label, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: Space.s),
          ],
          child,
          const SizedBox(height: Space.xs + 2),
          Text(detail, style: TextStyles.footnote.copyWith(color: p.secondaryLabel)),
        ],
      ),
    );
  }
}
