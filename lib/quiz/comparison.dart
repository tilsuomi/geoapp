import '../core/data/extras.dart';
import '../core/text/format.dart';
import 'mode_spec.dart';

/// What a higher-or-lower game compares. A new game (GDP, coastline) is one
/// more entry here, a value in extras.json and a [QuizMode].
enum Comparison {
  population(mode: QuizMode.higherPopulation, question: 'more or fewer people than', more: 'More', fewer: 'Fewer'),
  area(mode: QuizMode.higherArea, question: 'bigger or smaller than', more: 'Bigger', fewer: 'Smaller');

  const Comparison({required this.mode, required this.question, required this.more, required this.fewer});

  final QuizMode mode;

  /// "Does Brazil have [question] France?" reads as the prompt.
  final String question;
  final String more;
  final String fewer;

  static Comparison of(QuizMode mode) => values.firstWhere((c) => c.mode == mode);

  num? valueOf(PlaceFacts? f) => switch (this) {
    population => f?.population,
    area => f?.area,
  };

  /// "68.6 million people", "551,695 km²".
  String format(num v) => switch (this) {
    population => '${formatCount(v)} ${v == 1 ? 'person' : 'people'}',
    area => formatArea(v),
  };

  /// "Does Brazil have more or fewer people than France?"
  String prompt(String subject, String other) => switch (this) {
    population => 'Does $subject have $question $other?',
    area => 'Is $subject $question $other?',
  };
}
