import 'question.dart';

class GradeResult {
  const GradeResult(this.score, {this.feedback});

  /// 0..1. Binary graders give 0 or 1; the AI flag grader will give partial credit.
  final double score;
  final String? feedback;

  bool get correct => score >= 0.999;
}

/// Judges one answer. Async from day one so a network-backed grader
/// (drawn flags, graded by a vision model) drops in without changing callers.
abstract interface class Grader<A> {
  Future<GradeResult> grade(Question question, A answer);
}

/// Answer is a country id: from a tapped option, a resolved typed name, or a map tap.
class IdGrader implements Grader<String?> {
  const IdGrader();

  @override
  Future<GradeResult> grade(Question question, String? answer) async =>
      GradeResult(answer == question.target.id ? 1 : 0);
}
