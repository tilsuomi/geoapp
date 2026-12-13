import 'package:flutter/foundation.dart';

import 'grader.dart';
import 'question.dart';

/// Runs one quiz: asks questions in order, grades answers, keeps the score.
/// No widget code, so it can be unit-tested directly.
class QuizSession<A> extends ChangeNotifier {
  QuizSession({required this.questions, required this.grader}) : _results = List.filled(questions.length, null) {
    _clock.start();
  }

  final List<Question> questions;
  final Grader<A> grader;
  final List<GradeResult?> _results;
  final _clock = Stopwatch();
  int _index = 0;
  bool _grading = false;

  int get index => _index;
  Question get current => questions[_index];
  GradeResult? get currentResult => _results[_index];
  bool get isDone => _index >= questions.length;
  int get correctCount => _results.where((r) => r?.correct ?? false).length;
  Duration get elapsed => _clock.elapsed;

  List<Question> get missed => [
        for (var i = 0; i < questions.length; i++)
          if (!(_results[i]?.correct ?? false)) questions[i],
      ];

  /// Grades [answer] for the current question. Ignored once graded.
  Future<GradeResult?> submit(A answer) async {
    if (isDone || _grading || currentResult != null) return null;
    _grading = true;
    final result = await grader.grade(current, answer);
    _grading = false;
    _results[_index] = result;
    notifyListeners();
    return result;
  }

  void next() {
    if (isDone) return;
    _index++;
    if (isDone) _clock.stop();
    notifyListeners();
  }
}
