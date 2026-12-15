import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../core/data/atlas.dart';
import '../../app/theme/motion.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/country.dart';
import '../../core/data/world_map.dart';
import '../../core/text/answer_matcher.dart';
import '../../core/data/stats_store.dart';
import '../../quiz/daily.dart';
import '../../quiz/grader.dart';
import '../../quiz/mode_spec.dart';
import '../../quiz/question.dart';
import '../../quiz/quiz_session.dart';
import '../../ui/announce.dart';
import '../../ui/pixel.dart';
import '../../ui/flag_image.dart';
import '../../ui/outline_image.dart';
import '../../ui/progress_line.dart';
import '../../ui/confirm_dialog.dart';
import '../../ui/pressable.dart';
import '../results/results_view.dart';

/// One question per card: a flag (pick or type the country), a country (type
/// its capital), a capital (pick its country), an outline (pick or type the
/// country, or pick its flag) or a name (pick its outline). The mixed quiz
/// asks a different kind each time.
class FlagQuizScreen extends StatefulWidget {
  const FlagQuizScreen({super.key, required this.quiz});

  final QuizKey quiz;

  QuizMode get mode => quiz.mode;
  String? get continent => quiz.continent;
  AtlasId get atlas => quiz.atlas;

  @override
  State<FlagQuizScreen> createState() => _FlagQuizScreenState();
}

class _FlagQuizScreenState extends State<FlagQuizScreen> {
  late QuizSession<String?> _session;
  late AnswerMatcher<String> _matcher;
  Timer? _advance;

  Duration get _switchDuration =>
      reduceMotion(context) ? Timing.fade : const Duration(milliseconds: 320);
  String? _picked;

  /// The last typed answer was accepted with a typo forgiven.
  bool _closeEnough = false;

  /// "country" or "state".
  String get _noun => widget.atlas == AtlasId.us ? 'state' : 'country';

  @override
  void initState() {
    super.initState();
    final scope = context.getInheritedWidgetOfExactType<AppScope>()!;
    _matcher = AnswerMatcher({
      for (final c in scope.atlas(widget.atlas).places)
        c.id: widget.mode.capitals ? c.capitalAliases : c.aliases,
    });
    _start();
    // After the frame: Home listens to this, and must not rebuild mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scope.lastPlayed.value = widget.quiz;
      // Opening the Daily is its one try.
      if (_daily) scope.stats.startDaily(widget.continent!);
    });
  }

  /// The Daily Geotopia; its day is in [QuizKey.continent].
  bool get _daily => widget.mode == QuizMode.daily;

  late final AppScope _scope = context
      .getInheritedWidgetOfExactType<AppScope>()!;
  late final Atlas _atlas = _scope.atlas(widget.atlas);

  /// Big enough to recognise as an outline: microstates and small islands
  /// (under 1,000 km²) are specks at any size, so shape questions skip them.
  bool _drawable(Country c) =>
      _outline(c) != null &&
      (_scope.extras[c.id]?.area ?? double.infinity) >= 1000;

  QuizMode _kindOf(Question q) => q.kind ?? widget.mode;

  /// The place's own outline, drawn true to shape; the quiz map's cut-out if
  /// the outlines did not load.
  MapShape? _outline(Country c) => _scope.outlines?.byId[c.id] ?? _atlas.map.byId[c.id];

  void _start() {
    if (_daily) {
      _session = QuizSession(
        questions: Daily.build(widget.continent!, _scope.countries, _scope.extras, _drawable),
        grader: const IdGrader(),
      );
      return;
    }
    final all = _atlas.places;
    var pool = _atlas.inRegion(widget.continent);
    final mode = widget.mode;
    if (mode.hasDifficulty) {
      pool = byDifficulty(pool, widget.quiz.difficulty, _scope.extras);
    }
    if (mode.tab == QuizTab.outlines) pool = pool.where(_drawable).toList();
    final questions = buildQuestions(
      pool,
      // Outline options must be drawable too, or the answer stands out.
      mode == QuizMode.outlinePick ? all.where(_drawable).toList() : all,
      choiceCount: mode.choices,
      difficulty: widget.quiz.difficulty,
      extras: _scope.extras,
    );
    _session = QuizSession(questions: questions, grader: const IdGrader());
  }

  @override
  void dispose() {
    _advance?.cancel();
    super.dispose();
  }

  /// The right answer as the player gives it: a capital or a country name.
  String get _answerText {
    final q = _session.current;
    return _kindOf(q) == QuizMode.capitalTyped
        ? q.target.capital
        : q.target.name;
  }

  Future<void> _answer(String? id, {bool near = false}) async {
    final result = await _session.submit(id);
    if (result == null || !mounted) return;
    HapticFeedback.lightImpact();
    announce(
      context,
      result.correct ? 'Correct, $_answerText' : 'Wrong. It’s $_answerText',
    );
    setState(() {
      _picked = id;
      _closeEnough = near && result.correct;
    });
    _advance = Timer(
      result.correct ? Timing.revealCorrect : Timing.revealWrong,
      _next,
    );
  }

  /// Close the quiz; once anything is answered, ask first.
  Future<void> _leave() async {
    if (_daily && !_session.isDone) return _leaveDaily();
    if (!_session.isDone &&
        (_session.index > 0 || _session.currentResult != null) &&
        !await confirm(
          context,
          title: 'End quiz?',
          message: 'Answers so far are not saved.',
          action: 'End quiz',
        )) {
      return;
    }
    if (mounted) context.pop();
  }

  /// Leaving the Daily ends it: what is answered counts, the rest is wrong,
  /// and there is no second try today.
  Future<void> _leaveDaily() async {
    if (!await confirm(
      context,
      title: 'End today’s Daily?',
      message: 'You get one try a day. Answers so far count; the rest are marked wrong.',
      action: 'End Daily',
    )) {
      return;
    }
    if (!mounted) return;
    _advance?.cancel();
    final s = _session;
    _scope.stats.add(
      QuizRecord(
        mode: QuizMode.daily,
        continent: widget.continent,
        score: s.correctCount,
        total: s.questions.length,
        elapsed: s.elapsed,
        at: DateTime.now(),
        missed: [for (final q in s.missed) q.target.id],
        asked: [for (final q in s.questions) q.target.id],
      ),
    );
    context.pop();
  }

  void _next() {
    _advance?.cancel();
    if (_session.currentResult == null) return;
    setState(() {
      _session.next();
      _picked = null;
      _closeEnough = false;
    });
  }

  void _onTyped(String text) {
    // Auto-submit only on the right answer; a wrong but valid name waits for
    // Enter, since the player may still be typing a longer one.
    if (_matcher.lookup(text) == _session.current.target.id) {
      _answer(_session.current.target.id);
    }
  }

  void _onEnter(String text) {
    if (_session.currentResult != null) return _next();
    final exact = _matcher.lookup(text);
    _answer(exact ?? _matcher.near(text), near: exact == null);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: SkyBackdrop(seed: (widget.continent ?? 'World').hashCode),
          ),
          SafeArea(
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): _leave,
                for (var i = 0; i < 4; i++)
                  SingleActivator(
                    LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i),
                  ): () {
                    if (!_session.isDone &&
                        _session.currentResult == null &&
                        i < _session.current.choices.length) {
                      _answer(_session.current.choices[i].id);
                    }
                  },
              },
              child: Focus(
                autofocus: widget.mode.choices > 0,
                child: Center(
                  child: ConstrainedBox(
                    // Wide windows get a wider stage and options two by two.
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width >= 900 ? 920 : 640),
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
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(
                                    opacity: anim,
                                    child: reduceMotion(context)
                                        ? child
                                        : SlideTransition(
                                            position: Tween(
                                              begin: const Offset(0.04, 0),
                                              end: Offset.zero,
                                            ).animate(anim),
                                            child: child,
                                          ),
                                  ),
                              child: _session.isDone
                                  ? ResultsView.of(
                                      _session,
                                      key: const ValueKey('results'),
                                      quiz: widget.quiz,
                                      showCapitals: widget.mode.capitals,
                                      onRetry: _daily ? null : () => setState(_start),
                                      onDone: _daily ? () => context.pop() : () => context.pop(),
                                    )
                                  : KeyedSubtree(
                                      key: ValueKey(_session.index),
                                      child: _questionBody(p),
                                    ),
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
        ],
      ),
    );
  }

  Widget _questionBody(Palette p) {
    final q = _session.current;
    final result = _session.currentResult;
    final compact = MediaQuery.sizeOf(context).height < 700;
    final kind = _kindOf(q);
    // Prompt and answers sit together so the eye does not travel between
    // them. On phones and tablets a typed answer stays low, next to the
    // on-screen keyboard; with a real keyboard it sits under the prompt.
    final typed = q.choices.isEmpty;
    final lowInput = typed &&
        switch (Theme.of(context).platform) {
          TargetPlatform.iOS || TargetPlatform.android => true,
          _ => false,
        };
    _OptionState stateOf(Country c) => result == null
        ? _OptionState.idle
        : c.id == q.target.id
        ? _OptionState.correct
        : c.id == _picked
        ? _OptionState.wrong
        : _OptionState.dimmed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(flex: 2),
        if (q.level case final level?)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.m),
            child: Center(child: _LevelTag(level)),
          ),
        Center(child: _prompt(p, q.target, kind, compact)),
        SizedBox(height: compact ? Space.l : Space.xxl),
        if (lowInput) const Spacer(flex: 3),
        if (kind == QuizMode.outlineFlag || kind == QuizMode.outlinePick)
          _TileGrid(
            choices: q.choices,
            stateOf: stateOf,
            revealed: result != null,
            compact: compact,
            onTap: (c) => result == null ? _answer(c.id) : _next(),
            tile: (c, size) => kind == QuizMode.outlineFlag
                ? FlagImage(
                    c,
                    height: size.height,
                    width: size.width
                  )
                : OutlineImage(
                    shape: _outline(c)!,
                    crop: _scope.outlines == null,
                    size: size,
                    color: p.label,
                  ),
          )
        else if (!typed && MediaQuery.sizeOf(context).width >= 900)
          for (var row = 0; row < q.choices.length; row += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.m),
              child: Row(
                children: [
                  for (var i = row; i < row + 2; i++) ...[
                    if (i > row) const SizedBox(width: Space.m),
                    Expanded(
                      child: i < q.choices.length
                          ? _Option(
                              country: q.choices[i],
                              index: i,
                              state: stateOf(q.choices[i]),
                              onTap: result == null ? () => _answer(q.choices[i].id) : _next,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            )
        else if (!typed)
          for (final (i, c) in q.choices.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: _Option(
                country: c,
                index: i,
                state: stateOf(c),
                onTap: result == null ? () => _answer(c.id) : _next,
              ),
            )
        else
          _TypedAnswer(
            result: result,
            answer: kind.capitals ? q.target.capital : q.target.name,
            hint: kind.capitals
                ? 'Capital city'
                : '${_noun[0].toUpperCase()}${_noun.substring(1)} name',
            closeEnough: _closeEnough,
            onChanged: _onTyped,
            onEnter: _onEnter,
          ),
        if (!lowInput) const Spacer(flex: 3),
        const SizedBox(height: Space.xl),
      ],
    );
  }
}

extension on _FlagQuizScreenState {
  Widget _prompt(Palette p, Country target, QuizMode kind, bool compact) =>
      switch (kind) {
        QuizMode.capitalTyped => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FlagImage(target, height: compact ? 64 : 88, width: 160),
            const SizedBox(height: Space.l),
            Text(
              target.name,
              textAlign: TextAlign.center,
              style: TextStyles.largeTitle.copyWith(color: p.label),
            ),
            const SizedBox(height: Space.xs),
            Text(
              'What is the capital?',
              style: TextStyles.callout.copyWith(color: p.secondaryLabel),
            ),
          ],
        ),
        QuizMode.capitalChoice => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              target.capital,
              textAlign: TextAlign.center,
              style: TextStyles.largeTitle.copyWith(color: p.label),
            ),
            const SizedBox(height: Space.xs),
            Text(
              'Capital of which $_noun?',
              style: TextStyles.callout.copyWith(color: p.secondaryLabel),
            ),
          ],
        ),
        QuizMode.outlineChoice ||
        QuizMode.outlineTyped ||
        QuizMode.outlineFlag => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlineImage(
              shape: _outline(target)!,
              crop: _scope.outlines == null,
              size: Size(compact ? 200 : 280, compact ? 150 : 210),
              color: p.label,
            ),
            const SizedBox(height: Space.l),
            Text(switch (kind) {
              QuizMode.outlineFlag => 'Which flag belongs to this $_noun?',
              QuizMode.outlineChoice => 'Which $_noun is this?',
              _ => 'Name this $_noun',
            }, style: TextStyles.callout.copyWith(color: p.secondaryLabel)),
          ],
        ),
        QuizMode.outlinePick => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              target.name,
              textAlign: TextAlign.center,
              style: TextStyles.largeTitle.copyWith(color: p.label),
            ),
            const SizedBox(height: Space.xs),
            Text(
              'Which shape is it?',
              style: TextStyles.callout.copyWith(color: p.secondaryLabel),
            ),
          ],
        ),
        _ => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FlagImage(
              target,
              height: compact ? 140 : (MediaQuery.sizeOf(context).width >= 900 ? 240 : 200),
              width: 400
            ),
            const SizedBox(height: Space.l),
            Text(
              kind == QuizMode.flagChoice
                  ? 'Which $_noun is this?'
                  : 'Name this $_noun',
              style: TextStyles.callout.copyWith(color: p.secondaryLabel),
            ),
          ],
        ),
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
    final done = (session.index + (session.currentResultOrNull != null ? 1 : 0))
        .clamp(0, total);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.m),
      child: Row(
        children: [
          Pressable(
            onTap: onClose,
            semanticLabel: 'Close quiz',
            pressedScale: 0.9,
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: pixelPanel(p, steps: 1, raised: false),
              child: PixelIcon(PixelGlyph.cross, size: 18, color: p.label),
            ),
          ),
          const SizedBox(width: Space.m),
          Expanded(child: ProgressLine(value: total == 0 ? 0 : done / total)),
          const SizedBox(width: Space.m),
          Text(
            '${(session.index + 1).clamp(1, total)} / $total',
            style: TextStyles.legend.copyWith(color: p.label, fontSize: 14),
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
    style: TextStyles.legend.copyWith(
      color: Palette.of(context).secondaryLabel,
      fontSize: 14,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

String formatDuration(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

enum _OptionState { idle, correct, wrong, dimmed }

/// "Easy", "Medium" or "Hard" over a Daily question.
class _LevelTag extends StatelessWidget {
  const _LevelTag(this.level);

  final Difficulty level;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final color = switch (level) {
      Difficulty.easy => p.correct,
      Difficulty.medium => p.accent,
      Difficulty.hard => p.wrong,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.xs),
      decoration: pixelPanel(p, color: color, frame: color, steps: 1, raised: false, width: 0),
      child: Text(
        level.label.toUpperCase(),
        style: TextStyles.legend.copyWith(
          color: switch (level) {
            Difficulty.easy => p.onCorrect,
            Difficulty.medium => p.onAccent,
            Difficulty.hard => p.onWrong,
          },
        ),
      ),
    );
  }
}

/// Four picture options, two by two: flags or outlines. Once answered, each
/// tile names its place, so a wrong pick still teaches something.
class _TileGrid extends StatelessWidget {
  const _TileGrid({
    required this.choices,
    required this.stateOf,
    required this.revealed,
    required this.compact,
    required this.onTap,
    required this.tile,
  });

  final List<Country> choices;
  final _OptionState Function(Country) stateOf;
  final bool revealed;
  final bool compact;
  final ValueChanged<Country> onTap;
  final Widget Function(Country, Size) tile;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final picture = compact ? const Size(110, 72) : (wide ? const Size(240, 150) : const Size(150, 100));
    Widget cell(int i) {
      final c = choices[i];
      final state = stateOf(c);
      final edge = switch (state) {
        _OptionState.correct => p.correct,
        _OptionState.wrong => p.wrong,
        _OptionState.dimmed => p.separator,
        _OptionState.idle => p.frame,
      };
      return Expanded(
        child: Pressable(
          onTap: () => onTap(c),
          // The name is the answer: announced only once revealed.
          semanticLabel: revealed ? c.name : 'Option ${i + 1}',
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(Space.m),
            decoration: pixelPanel(
              p,
              frame: edge,
              raised: state == _OptionState.idle,
              width: state == _OptionState.idle || state == _OptionState.dimmed ? Px.frame : Px.frame + 1,
            ),
            child: Column(
              children: [
                AnimatedOpacity(
                  opacity: state == _OptionState.dimmed ? 0.45 : 1,
                  duration: Timing.fade,
                  child: SizedBox.fromSize(
                    size: picture,
                    child: Center(child: tile(c, picture)),
                  ),
                ),
                const SizedBox(height: Space.s),
                SizedBox(
                  height: 20,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (state == _OptionState.correct)
                        Padding(
                          padding: const EdgeInsets.only(right: Space.xs),
                          child: PixelIcon(PixelGlyph.check, size: 16, color: p.correct),
                        ),
                      if (state == _OptionState.wrong)
                        Padding(
                          padding: const EdgeInsets.only(right: Space.xs),
                          child: PixelIcon(PixelGlyph.cross, size: 16, color: p.wrong),
                        ),
                      Flexible(
                        child: Text(
                          revealed ? c.name : '${i + 1}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: (revealed ? TextStyles.footnote : TextStyles.legend).copyWith(
                            color: revealed ? p.label : p.tertiaryLabel,
                            fontWeight: state == _OptionState.correct
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var row = 0; row < choices.length; row += 2) ...[
          if (row > 0) const SizedBox(height: Space.s),
          Row(
            children: [
              cell(row),
              const SizedBox(width: Space.s),
              if (row + 1 < choices.length) cell(row + 1) else const Spacer(),
            ],
          ),
        ],
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.country,
    required this.index,
    required this.state,
    required this.onTap,
  });

  final Country country;

  /// Its number key, shown as a key cap.
  final int index;
  final _OptionState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final (bg, fg) = switch (state) {
      _OptionState.idle => (p.surface, p.label),
      _OptionState.correct => (p.correct, p.onCorrect),
      _OptionState.wrong => (p.wrong, p.onWrong),
      _OptionState.dimmed => (p.surface, p.tertiaryLabel),
    };
    final row = Pressable(
      onTap: onTap,
      semanticLabel: country.name,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.l,
          vertical: Space.l - 1,
        ),
        decoration: pixelPanel(
          p,
          color: bg,
          frame: switch (state) {
            _OptionState.idle => p.frame,
            _OptionState.dimmed => p.separator,
            _ => bg,
          },
          raised: state == _OptionState.idle,
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 24,
                height: 24,
                margin: const EdgeInsets.only(right: Space.m),
                alignment: Alignment.center,
                decoration: pixelPanel(p, color: fg.withValues(alpha: 0.12), frame: fg.withValues(alpha: 0.5), raised: false, steps: 1, width: 2),
                child: Text('${index + 1}', style: TextStyles.legend.copyWith(color: fg, fontSize: 11)),
              ),
            ),
            Expanded(
              child: Text(
                country.name,
                style: TextStyles.body.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            // A mark as well as a colour, so the result never rests on colour alone.
            if (state == _OptionState.correct)
              PixelIcon(PixelGlyph.check, size: 20, color: fg),
            if (state == _OptionState.wrong)
              PixelIcon(PixelGlyph.cross, size: 20, color: fg),
          ],
        ),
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
    required this.closeEnough,
    required this.onChanged,
    required this.onEnter,
  });

  final GradeResult? result;
  final bool closeEnough;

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
    final _TypedAnswer(
      :result,
      :answer,
      :hint,
      :closeEnough,
      :onChanged,
      :onEnter,
    ) = widget;
    final r = result;
    final border = r == null
        ? p.frame
        : (r.correct ? p.correct : p.wrong);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 22,
          child: AnimatedOpacity(
            opacity: r == null ? 0 : 1,
            duration: Timing.fade,
            child: Row(
              children: [
                if (r != null) ...[
                  PixelIcon(
                    r.correct ? PixelGlyph.check : PixelGlyph.cross,
                    size: 18,
                    color: r.correct ? p.correct : p.wrong,
                  ),
                  const SizedBox(width: Space.xs),
                ],
                Text(
                  r == null
                      ? ''
                      : (r.correct
                            ? (closeEnough ? 'Close enough: $answer' : answer)
                            : 'It’s $answer'),
                  style: TextStyles.bodyStrong.copyWith(
                    color: r?.correct ?? false ? p.correct : p.wrong,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.s),
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: pixelPanel(p, frame: border, raised: false),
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
              contentPadding: const EdgeInsets.symmetric(
                horizontal: Space.l,
                vertical: Space.l - 1,
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.s),
        Text(
          '${submitKey(context)} to ${r == null ? 'skip' : 'continue'}',
          style: TextStyles.footnote.copyWith(color: p.tertiaryLabel),
        ),
      ],
    );
  }
}
