import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/motion.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/country.dart';
import '../../core/text/answer_matcher.dart';
import '../../quiz/grader.dart';
import '../../quiz/mode_spec.dart';
import '../../quiz/question.dart';
import '../../quiz/quiz_session.dart';
import '../../ui/flag_image.dart';
import '../../ui/confirm_dialog.dart';
import '../../ui/pressable.dart';
import '../results/results_view.dart';

/// One question per card: a flag (pick or type the country), a country (type
/// its capital) or a capital (pick its country).
class FlagQuizScreen extends StatefulWidget {
  const FlagQuizScreen({super.key, required this.mode, this.continent});

  final QuizMode mode;
  final String? continent;

  @override
  State<FlagQuizScreen> createState() => _FlagQuizScreenState();
}

class _FlagQuizScreenState extends State<FlagQuizScreen> {
  late QuizSession<String?> _session;
  late AnswerMatcher<String> _matcher;
  Timer? _advance;

  Duration get _switchDuration => reduceMotion(context) ? Timing.fade : const Duration(milliseconds: 320);
  String? _picked;

  @override
  void initState() {
    super.initState();
    final scope = context.getInheritedWidgetOfExactType<AppScope>()!;
    _matcher = AnswerMatcher({
      for (final c in scope.countries) c.id: widget.mode.capitals ? c.capitalAliases : c.aliases,
    });
    _start();
    // After the frame: Home listens to this, and must not rebuild mid-build.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => scope.lastPlayed.value = (mode: widget.mode, continent: widget.continent),
    );
  }

  void _start() {
    final scope = context.getInheritedWidgetOfExactType<AppScope>()!;
    final all = scope.countries;
    final pool = scope.inRegion(widget.continent);
    _session = QuizSession(
      questions: buildQuestions(pool, all, choiceCount: widget.mode.choices),
      grader: const IdGrader(),
    );
  }

  @override
  void dispose() {
    _advance?.cancel();
    super.dispose();
  }

  Future<void> _answer(String? id) async {
    final result = await _session.submit(id);
    if (result == null || !mounted) return;
    HapticFeedback.lightImpact();
    setState(() => _picked = id);
    _advance = Timer(result.correct ? Timing.revealCorrect : Timing.revealWrong, _next);
  }

  /// Close the quiz; once anything is answered, ask first.
  Future<void> _leave() async {
    if (!_session.isDone && (_session.index > 0 || _session.currentResult != null) &&
        !await confirm(context, title: 'End quiz?', message: 'Answers so far are not saved.', action: 'End quiz')) {
      return;
    }
    if (mounted) context.pop();
  }

  void _next() {
    _advance?.cancel();
    if (_session.currentResult == null) return;
    setState(() {
      _session.next();
      _picked = null;
    });

  }

  void _onTyped(String text) {
    // Auto-submit only on the right answer; a wrong but valid name waits for
    // Enter, since the player may still be typing a longer one.
    if (_matcher.lookup(text) == _session.current.target.id) _answer(_session.current.target.id);
  }

  void _onEnter(String text) {
    if (_session.currentResult != null) return _next();
    _answer(_matcher.lookup(text));
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      body: SafeArea(
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): _leave,
            if (widget.mode.choices > 0)
              for (var i = 0; i < widget.mode.choices; i++)
                SingleActivator(LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i)): () {
                  if (!_session.isDone && _session.currentResult == null) _answer(_session.current.choices[i].id);
                },
          },
          child: Focus(
            autofocus: widget.mode.choices > 0,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.l),
                  child: Column(
                    children: [
                      _TopBar(session: _session, onClose: _leave),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: _switchDuration,
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: reduceMotion(context)
                                ? child
                                : SlideTransition(
                                    position: Tween(begin: const Offset(0.04, 0), end: Offset.zero).animate(anim),
                                    child: child,
                                  ),
                          ),
                          child: _session.isDone
                              ? ResultsView.of(
                                  _session,
                                  key: const ValueKey('results'),
                                  mode: widget.mode,
                                  continent: widget.continent,
                                  showCapitals: widget.mode.capitals,
                                  onRetry: () => setState(_start),
                                  onDone: () => context.pop(),
                                )
                              : KeyedSubtree(key: ValueKey(_session.index), child: _questionBody(p)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _questionBody(Palette p) {
    final q = _session.current;
    final result = _session.currentResult;
    final compact = MediaQuery.sizeOf(context).height < 700;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xl),
              child: _prompt(p, q.target, compact),
            ),
          ),
        ),
        if (widget.mode.choices > 0)
          for (final c in q.choices)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: _Option(
                country: c,
                state: result == null
                    ? _OptionState.idle
                    : c.id == q.target.id
                        ? _OptionState.correct
                        : c.id == _picked
                            ? _OptionState.wrong
                            : _OptionState.dimmed,
                onTap: result == null ? () => _answer(c.id) : _next,
              ),
            )
        else
          _TypedAnswer(
            result: result,
            answer: widget.mode.capitals ? q.target.capital : q.target.name,
            hint: widget.mode.capitals ? 'Capital city' : 'Country name',
            onChanged: _onTyped,
            onEnter: _onEnter,
          ),
        const SizedBox(height: Space.xl),
      ],
    );
  }
}

extension on _FlagQuizScreenState {
  Widget _prompt(Palette p, Country target, bool compact) => switch (widget.mode) {
        QuizMode.capitalTyped => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FlagImage(target, height: compact ? 64 : 88, width: 160, radius: 4),
              const SizedBox(height: Space.l),
              Text(target.name, textAlign: TextAlign.center, style: TextStyles.largeTitle.copyWith(color: p.label)),
              const SizedBox(height: Space.xs),
              Text('What is the capital?', style: TextStyles.callout.copyWith(color: p.secondaryLabel)),
            ],
          ),
        QuizMode.capitalChoice => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(target.capital, textAlign: TextAlign.center, style: TextStyles.largeTitle.copyWith(color: p.label)),
              const SizedBox(height: Space.xs),
              Text('Capital of which country?', style: TextStyles.callout.copyWith(color: p.secondaryLabel)),
            ],
          ),
        _ => FlagImage(target, height: compact ? 160 : 220, width: 420, radius: 6),
      };
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.session, required this.onClose});

  final QuizSession session;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final total = session.questions.length;
    final done = (session.index + (session.currentResultOrNull != null ? 1 : 0)).clamp(0, total);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.m),
      child: Row(
        children: [
          Pressable(
            onTap: onClose,
            semanticLabel: 'Close quiz',
            pressedScale: 0.9,
            child: SizedBox.square(dimension: 36, child: Icon(Icons.close_rounded, size: 24, color: p.secondaryLabel)),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: SizedBox(
                height: 4,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: p.separator),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: total == 0 ? 0 : done / total),
                      duration: const Duration(milliseconds: 420),
                      curve: SpringCurve(AppSprings.smooth, const Duration(milliseconds: 420)),
                      builder: (context, v, _) => Transform.scale(
                        scaleX: v,
                        alignment: Alignment.centerLeft,
                        child: ColoredBox(color: p.accent),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: Space.m),
          _Clock(session: session),
        ],
      ),
    );
  }
}

extension on QuizSession {
  GradeResult? get currentResultOrNull => isDone ? null : currentResult;
}

class _Clock extends StatefulWidget {
  const _Clock({required this.session});

  final QuizSession session;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
        formatDuration(widget.session.elapsed),
        style: TextStyles.numeric.copyWith(color: Palette.of(context).secondaryLabel, fontSize: 15),
      );
}

String formatDuration(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

enum _OptionState { idle, correct, wrong, dimmed }

class _Option extends StatelessWidget {
  const _Option({required this.country, required this.state, required this.onTap});

  final Country country;
  final _OptionState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final (bg, fg) = switch (state) {
      _OptionState.idle => (p.surface, p.label),
      _OptionState.correct => (p.correct, Colors.white),
      _OptionState.wrong => (p.wrong, Colors.white),
      _OptionState.dimmed => (p.surface, p.tertiaryLabel),
    };
    final row = Pressable(
      onTap: onTap,
      semanticLabel: country.name,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.l - 1),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(Radii.row),
          border: Border.all(color: state == _OptionState.idle || state == _OptionState.dimmed ? p.separator : bg, width: 0.5),
        ),
        child: Text(country.name, style: TextStyles.body.copyWith(color: fg, fontWeight: FontWeight.w500)),
      ),
    );
    if (state != _OptionState.correct || reduceMotion(context)) return row;
    // One bouncy pop on the right answer; the only bouncy spring in the app.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.96, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: SpringCurve(AppSprings.bouncy, const Duration(milliseconds: 600)),
      builder: (context, s, child) => Transform.scale(scale: s, child: child),
      child: row,
    );
  }
}

/// Each question gets a fresh field with its own controller and focus: the
/// outgoing field lives on during the switch animation, and sharing either
/// with it sends keystrokes to the field being removed.
class _TypedAnswer extends StatefulWidget {
  const _TypedAnswer({
    required this.result,
    required this.answer,
    required this.hint,
    required this.onChanged,
    required this.onEnter,
  });

  final GradeResult? result;
  /// The right answer, shown once graded.
  final String answer;
  final String hint;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onEnter;

  @override
  State<_TypedAnswer> createState() => _TypedAnswerState();
}

class _TypedAnswerState extends State<_TypedAnswer> {
  final controller = TextEditingController();
  final focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // autofocus is skipped while the outgoing field still holds focus, so ask directly.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    controller.dispose();
    focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final _TypedAnswer(:result, :answer, :hint, :onChanged, :onEnter) = widget;
    final r = result;
    final border = r == null ? Colors.transparent : (r.correct ? p.correct : p.wrong);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 22,
          child: AnimatedOpacity(
            opacity: r == null ? 0 : 1,
            duration: Timing.fade,
            child: Text(
              r == null ? '' : (r.correct ? answer : 'It’s $answer'),
              style: TextStyles.bodyStrong.copyWith(color: r?.correct ?? false ? p.correct : p.wrong),
            ),
          ),
        ),
        const SizedBox(height: Space.s),
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(Radii.row),
            border: Border.all(color: border, width: 1.5),
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            autofocus: true,
            readOnly: r != null,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onChanged: onChanged,
            onSubmitted: (text) {
              onEnter(text);
              focusNode.requestFocus();
            },
            style: TextStyles.body.copyWith(color: p.label),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyles.body.copyWith(color: p.tertiaryLabel),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.l - 1),
            ),
          ),
        ),
        const SizedBox(height: Space.s),
        Text(
          r == null ? 'Press Enter to skip' : 'Press Enter to continue',
          style: TextStyles.footnote.copyWith(color: p.tertiaryLabel),
        ),
      ],
    );
  }
}
