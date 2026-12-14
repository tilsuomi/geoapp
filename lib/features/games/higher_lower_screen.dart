import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/motion.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/country.dart';
import '../../core/data/leaderboard.dart';
import '../../core/data/stats_store.dart';
import '../../quiz/comparison.dart';
import '../../quiz/mode_spec.dart';
import '../../ui/announce.dart';
import '../../ui/confirm_dialog.dart';
import '../../ui/flag_image.dart';
import '../../ui/leaderboard_list.dart';
import '../../ui/pressable.dart';
import '../flags/flag_quiz_screen.dart' show formatDuration;

/// Two countries: the first with its number shown, the second hidden. Is
/// the second's higher or lower? Right, and it becomes the first; wrong,
/// and the streak ends.
class HigherLowerScreen extends StatefulWidget {
  const HigherLowerScreen({super.key, required this.mode, this.random});

  /// higherPopulation or higherArea.
  final QuizMode mode;

  /// Seeded in tests.
  final Random? random;

  @override
  State<HigherLowerScreen> createState() => _HigherLowerScreenState();
}

class _HigherLowerScreenState extends State<HigherLowerScreen> {
  late final Comparison _cmp = Comparison.of(widget.mode);
  late final AppScope _scope = context.getInheritedWidgetOfExactType<AppScope>()!;
  late final Random _rng = widget.random ?? Random();
  late final QuizKey _key = quizKey(widget.mode, null);

  /// Countries with a known value.
  late final List<Country> _pool = [
    for (final c in _scope.inRegion(null))
      if (_cmp.valueOf(_scope.extras[c.id]) != null) c,
  ];

  late Country _known;
  late Country _hidden;
  final _recent = <String>[];
  final _clock = Stopwatch();
  int _streak = 0;

  /// The player's guess for [_hidden]: true for more. Null until answered.
  bool? _guess;
  bool _over = false;
  Timer? _advance;
  QuizRecord? _previousBest;
  QuizRecord? _record;
  List<LeaderboardEntry> _board = const [];

  num _value(Country c) => _cmp.valueOf(_scope.extras[c.id])!;

  @override
  void initState() {
    super.initState();
    _restart();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scope.lastPlayed.value = _key);
  }

  @override
  void dispose() {
    _advance?.cancel();
    super.dispose();
  }

  void _restart() {
    _recent.clear();
    _streak = 0;
    _guess = null;
    _over = false;
    _record = null;
    _board = const [];
    _previousBest = _scope.stats.best(_key);
    _known = _draw();
    _hidden = _draw();
    _clock
      ..reset()
      ..start();
  }

  /// A country not shown in the last 30 and not tied with [_known].
  Country _draw() {
    while (true) {
      final c = _pool[_rng.nextInt(_pool.length)];
      if (_recent.contains(c.id)) continue;
      if (_recent.isNotEmpty && _value(c) == _value(_known)) continue;
      _recent.add(c.id);
      if (_recent.length > min(30, _pool.length - 2)) _recent.removeAt(0);
      return c;
    }
  }

  bool get _hiddenIsMore => _value(_hidden) > _value(_known);

  void _answer(bool more) {
    if (_guess != null || _over) return;
    final right = more == _hiddenIsMore;
    HapticFeedback.lightImpact();
    announce(context, '${right ? 'Correct' : 'Wrong'}. ${_hidden.name}: ${_cmp.format(_value(_hidden))}');
    setState(() => _guess = more);
    _advance = Timer(right ? const Duration(milliseconds: 1400) : const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      if (right) {
        setState(() {
          _streak++;
          _known = _hidden;
          _hidden = _draw();
          _guess = null;
        });
      } else {
        _finish();
      }
    });
  }

  void _finish() {
    _clock.stop();
    final record = QuizRecord(
      mode: widget.mode,
      continent: null,
      score: _streak,
      total: _streak,
      elapsed: _clock.elapsed,
      at: DateTime.now(),
      missed: const [],
      asked: const [],
    );
    setState(() {
      _over = true;
      _record = record;
    });
    _scope.stats.add(record);
    _scope.leaderboard.submit(record).then((_) => _scope.leaderboard.top(_key, limit: 5)).then((board) {
      if (mounted) setState(() => _board = board);
    });
  }

  Future<void> _leave() async {
    if (!_over &&
        _streak > 0 &&
        !await confirm(context, title: 'End game?', message: 'This streak is not saved.', action: 'End game')) {
      return;
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      body: SafeArea(
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): _leave,
            const SingleActivator(LogicalKeyboardKey.arrowUp): () => _answer(true),
            const SingleActivator(LogicalKeyboardKey.arrowDown): () => _answer(false),
            const SingleActivator(LogicalKeyboardKey.digit1): () => _answer(true),
            const SingleActivator(LogicalKeyboardKey.digit2): () => _answer(false),
          },
          child: Focus(
            autofocus: true,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.l),
                  child: Column(
                    children: [
                      _topBar(p),
                      Expanded(child: _over ? _gameOver(p) : _round(p)),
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

  Widget _topBar(Palette p) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.m),
    child: Row(
      children: [
        Pressable(
          onTap: _leave,
          semanticLabel: 'Close game',
          pressedScale: 0.9,
          child: SizedBox.square(dimension: 44, child: Icon(Icons.close_rounded, size: 24, color: p.secondaryLabel)),
        ),
        const SizedBox(width: Space.s),
        Expanded(
          child: Text(widget.mode.title, style: TextStyles.callout.copyWith(color: p.secondaryLabel)),
        ),
        Semantics(
          label: 'Streak $_streak',
          excludeSemantics: true,
          child: Row(
            children: [
              Icon(Icons.local_fire_department_rounded, size: 20, color: _streak > 0 ? p.accent : p.tertiaryLabel),
              const SizedBox(width: Space.xs),
              Text(
                '$_streak',
                style: TextStyles.numeric.copyWith(color: p.label, fontSize: 17, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        if (_previousBest case final best?) ...[
          const SizedBox(width: Space.l),
          Text('best ${best.score}', style: TextStyles.numeric.copyWith(color: p.secondaryLabel, fontSize: 15)),
        ],
      ],
    ),
  );

  Widget _round(Palette p) {
    final answered = _guess != null;
    final right = answered && _guess == _hiddenIsMore;
    final wide = MediaQuery.sizeOf(context).width >= 620;
    final known = _Card(key: ValueKey('known ${_known.id}'), country: _known, value: _cmp.format(_value(_known)));
    final hidden = _Card(
      key: ValueKey('hidden ${_hidden.id}'),
      country: _hidden,
      value: answered ? _cmp.format(_value(_hidden)) : null,
      verdict: answered ? right : null,
    );
    final cards = wide
        ? IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: known),
                const SizedBox(width: Space.l),
                Expanded(child: hidden),
              ],
            ),
          )
        : Column(
            children: [
              known,
              const SizedBox(height: Space.m),
              hidden,
            ],
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        AnimatedSwitcher(
          duration: reduceMotion(context) ? Timing.fade : const Duration(milliseconds: 320),
          child: KeyedSubtree(key: ValueKey(_known.id), child: cards),
        ),
        const SizedBox(height: Space.xl),
        Text(
          _cmp.prompt(_hidden.name, _known.name),
          textAlign: TextAlign.center,
          style: TextStyles.title2.copyWith(color: p.label),
        ),
        const SizedBox(height: Space.l),
        Row(
          children: [
            Expanded(
              child: _Choice(
                label: _cmp.more,
                icon: Icons.arrow_upward_rounded,
                state: !answered ? null : (_guess! ? right : null),
                dimmed: answered && !_guess!,
                onTap: () => _answer(true),
              ),
            ),
            const SizedBox(width: Space.m),
            Expanded(
              child: _Choice(
                label: _cmp.fewer,
                icon: Icons.arrow_downward_rounded,
                state: !answered ? null : (!_guess! ? right : null),
                dimmed: answered && _guess!,
                onTap: () => _answer(false),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.s),
        Text(
          'Arrow keys: ↑ ${_cmp.more.toLowerCase()}, ↓ ${_cmp.fewer.toLowerCase()}',
          textAlign: TextAlign.center,
          style: TextStyles.footnote.copyWith(color: p.tertiaryLabel),
        ),
        const Spacer(),
      ],
    );
  }

  Widget _gameOver(Palette p) {
    final best = _previousBest;
    final record = _record!;
    final newBest = best == null ? _streak > 0 : record.beats(best);
    return ListView(
      padding: const EdgeInsets.only(top: Space.xxl),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('$_streak', style: TextStyles.score.copyWith(color: p.label)),
            Text(' in a row', style: TextStyles.title2.copyWith(color: p.tertiaryLabel)),
          ],
        ),
        const SizedBox(height: Space.s),
        Text(
          newBest
              ? 'New best · ${formatDuration(record.elapsed)}'
              : best == null
              ? 'Finished in ${formatDuration(record.elapsed)}'
              : 'Best ${best.score} in a row',
          style: TextStyles.callout.copyWith(color: p.secondaryLabel),
        ),
        const SizedBox(height: Space.l),
        Text(
          '${_hidden.name}: ${_cmp.format(_value(_hidden))}. ${_known.name}: ${_cmp.format(_value(_known))}.',
          style: TextStyles.body.copyWith(color: p.label),
        ),
        const SizedBox(height: Space.xxl),
        if (_board.length > 1) ...[
          Text(_scope.leaderboard.title.toUpperCase(), style: TextStyles.legend.copyWith(color: p.secondaryLabel)),
          const SizedBox(height: Space.s),
          LeaderboardList(entries: _board, highlight: record.at, streak: true),
          const SizedBox(height: Space.xl),
        ],
        Row(
          children: [
            Expanded(
              child: _Button(label: 'Done', onTap: () => context.pop(), primary: false),
            ),
            const SizedBox(width: Space.m),
            Expanded(
              child: _Button(label: 'Play again', onTap: () => setState(_restart), primary: true),
            ),
          ],
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({super.key, required this.country, required this.value, this.verdict});

  final Country country;

  /// Null while hidden.
  final String? value;

  /// Once answered: whether the guess was right, to tint the number.
  final bool? verdict;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final v = value;
    return Container(
      padding: const EdgeInsets.all(Space.l),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(Radii.panel),
        border: Border.all(color: p.separator, width: 0.5),
      ),
      child: Row(
        children: [
          FlagImage(country, height: 56, width: 84, radius: 4),
          const SizedBox(width: Space.l),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(country.name, style: TextStyles.title2.copyWith(color: p.label)),
                const SizedBox(height: Space.xs),
                AnimatedSwitcher(
                  duration: Timing.fade,
                  child: Text(
                    v ?? '?',
                    key: ValueKey(v),
                    style: TextStyles.bodyStrong.copyWith(
                      color: switch (verdict) {
                        true => p.correct,
                        false => p.wrong,
                        null => v == null ? p.tertiaryLabel : p.secondaryLabel,
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.icon,
    required this.state,
    required this.onTap,
    this.dimmed = false,
  });

  final String label;
  final IconData icon;

  /// The option not picked, once answered.
  final bool dimmed;

  /// After answering, on the picked button: right or wrong. Else null.
  final bool? state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final (bg, fg) = switch (state) {
      true => (p.correct, Colors.white),
      false => (p.wrong, Colors.white),
      null when dimmed => (p.surface, p.tertiaryLabel),
      null => (p.accent, p.onAccent),
    };
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 56,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(Radii.row)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: fg),
            const SizedBox(width: Space.s),
            Text(label, style: TextStyles.bodyStrong.copyWith(color: fg)),
          ],
        ),
      ),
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
