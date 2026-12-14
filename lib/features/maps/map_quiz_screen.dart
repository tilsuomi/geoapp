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
import '../../quiz/grader.dart';
import '../../quiz/mode_spec.dart';
import '../../quiz/question.dart';
import '../../quiz/quiz_session.dart';
import '../../ui/announce.dart';
import '../../ui/confirm_dialog.dart';
import '../../ui/flag_image.dart';
import '../../ui/progress_line.dart';
import '../../ui/pressable.dart';
import '../../ui/round_button.dart';
import '../flags/flag_quiz_screen.dart' show formatDuration;
import '../results/results_view.dart';
import 'map_view.dart';

/// Names a country (or a capital, or shows a flag); the player taps it (or
/// its capital's dot) on the map. Every country in the region is asked once,
/// in random order.
class MapQuizScreen extends StatefulWidget {
  const MapQuizScreen({super.key, required this.quiz});

  /// mapFind, capitalFind or mapFlagFind, with region, atlas and borders.
  final QuizKey quiz;

  String? get continent => quiz.continent;
  AtlasId get atlas => quiz.atlas;
  bool get capitals => quiz.mode == QuizMode.capitalFind;
  bool get flags => quiz.mode == QuizMode.mapFlagFind;

  @override
  State<MapQuizScreen> createState() => _MapQuizScreenState();
}

class _MapQuizScreenState extends State<MapQuizScreen>
    with SingleTickerProviderStateMixin {
  late QuizSession<String?> _session;
  late final _fade = AnimationController(
    vsync: this,
    duration: Timing.inkSpread,
  );
  final _mapKey = GlobalKey<MapViewState>();
  final _fills = <String, Color>{};
  Set<String> _fresh = {};
  String? _wrongTap;
  Timer? _advance;
  late AppScope _scope;
  late final Atlas _atlas = _scope.atlas(widget.atlas);

  @override
  void initState() {
    super.initState();
    _scope = context.getInheritedWidgetOfExactType<AppScope>()!;
    _start();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scope.lastPlayed.value = widget.quiz,
    );
  }

  late final Set<String> _regionIds = _atlas.idsIn(widget.continent);

  void _start() {
    final all = _atlas.places;
    final pool = _atlas.inRegion(widget.continent);
    _session = QuizSession(
      questions: buildQuestions(pool, all, count: pool.length),
      grader: const IdGrader(),
    );
    _fills.clear();
    _fresh = {};
    _wrongTap = null;
  }

  @override
  void dispose() {
    _advance?.cancel();
    _fade.dispose();
    super.dispose();
  }

  void _paint(Map<String, Color> changes) {
    _fills.addAll(changes);
    _fresh = changes.keys.toSet();
    _fade.forward(from: 0);
  }

  Future<void> _onTap(MapShape? shape) async {
    // Taps on water or non-quiz land are ignored rather than counted wrong.
    if (shape == null || !shape.inQuiz || _session.isDone) return;
    if (_session.currentResult != null ||
        _fills.containsKey(shape.id) &&
            shape.id != _session.current.target.id) {
      return;
    }
    final target = _session.current.target.id;
    final result = await _session.submit(shape.id);
    if (result == null || !mounted) return;
    final p = Palette.of(context);
    if (result.correct) {
      HapticFeedback.lightImpact();
      announce(
        context,
        widget.flags ? 'Correct, ${_session.current.target.name}' : 'Correct',
      );
      setState(() => _paint({target: p.correct.withValues(alpha: 0.6)}));
      // Long enough to read the country's name when the prompt was a flag.
      _advance = Timer(Duration(milliseconds: widget.flags ? 900 : 250), _next);
    } else {
      HapticFeedback.mediumImpact();
      final picked = _atlas.places.firstWhere((c) => c.id == shape.id);
      announce(context, 'Wrong, that’s ${_nameOf(picked)}');
      setState(() {
        _wrongTap = shape.id;
        _paint({target: p.wrong.withValues(alpha: 0.75)});
      });
      _advance = Timer(Timing.revealWrong, _next);
    }
  }

  /// Close the quiz; once anything is answered, ask first.
  Future<void> _leave() async {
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

  void _next() {
    setState(() {
      _session.next();
      _wrongTap = null;
    });
  }

  String _nameOf(Country c) => widget.capitals ? c.capital : c.name;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final map = _atlas.map;
    final focus = widget.continent == null
        ? map.worldFrame
        : map.frame(_regionIds);
    final wrong = _wrongTap;

    if (_session.isDone) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.l),
                child: ResultsView.of(
                  _session,
                  quiz: widget.quiz,
                  showCapitals: widget.capitals,
                  onRetry: () => setState(_start),
                  onDone: () => context.pop(),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): _leave},
        child: Focus(
          autofocus: true,
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: MapView(
                    key: _mapKey,
                    map: map,
                    focus: focus,
                    fills: {..._fills, ?wrong: p.wrong.withValues(alpha: 0.35)},
                    fresh: _fresh,
                    fade: _fade,
                    onTap: _onTap,
                    active: _regionIds,
                    capitals: widget.capitals,
                    borders: widget.quiz.borders,
                    insets: EdgeInsets.only(
                      top: top + (widget.flags ? 120 : 88),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: Space.l,
                right: Space.l,
                top: top + Space.m,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: _PromptBar(
                      session: _session,
                      capitals: widget.capitals,
                      flags: widget.flags,
                      wrongName: wrong == null
                          ? null
                          : _nameOf(
                              _atlas.places.firstWhere((c) => c.id == wrong),
                            ),
                      onClose: _leave,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: Space.l,
                bottom: MediaQuery.paddingOf(context).bottom + Space.l,
                child: RoundButton(
                  icon: Icons.center_focus_weak_rounded,
                  label: 'Reset view',
                  onTap: () => _mapKey.currentState?.fit(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Floating card above the map: what to find, progress, time.
/// Solid surface with a shadow, no blur: a backdrop blur over the map would
/// cost a full-screen layer on every pan frame.
class _PromptBar extends StatefulWidget {
  const _PromptBar({
    required this.session,
    required this.capitals,
    required this.flags,
    required this.wrongName,
    required this.onClose,
  });

  final QuizSession<String?> session;
  final bool capitals;

  /// Show the flag instead of the name.
  final bool flags;
  final String? wrongName;
  final VoidCallback onClose;

  @override
  State<_PromptBar> createState() => _PromptBarState();
}

class _PromptBarState extends State<_PromptBar> {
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
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final s = widget.session;
    final result = s.currentResult;
    final label = result == null
        ? (widget.capitals
              ? 'Find the capital'
              : (widget.flags ? 'Find this flag’s country' : 'Find'))
        : widget.flags
        // The flag alone never names the country: say it once answered.
        ? (result.correct
              ? 'Correct: ${s.current.target.name}'
              : 'That’s ${widget.wrongName}; it’s ${s.current.target.name}')
        : (result.correct ? 'Correct' : 'That’s ${widget.wrongName}');
    final labelColor = result == null
        ? p.secondaryLabel
        : (result.correct ? p.correct : p.wrong);
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.s, Space.s, Space.l, Space.s),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(Radii.panel),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Pressable(
                onTap: widget.onClose,
                semanticLabel: 'Close quiz',
                pressedScale: 0.9,
                child: SizedBox.square(
                  dimension: 44,
                  child: Icon(
                    Icons.close_rounded,
                    size: 22,
                    color: p.secondaryLabel,
                  ),
                ),
              ),
              const SizedBox(width: Space.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.footnote.copyWith(
                        color: labelColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: Timing.fade,
                      layoutBuilder: (current, previous) => Stack(
                        alignment: Alignment.centerLeft,
                        children: [...previous, ?current],
                      ),
                      child: widget.flags
                          ? Padding(
                              key: ValueKey(s.index),
                              padding: const EdgeInsets.only(top: Space.xs),
                              child: Semantics(
                                label: 'Flag to find',
                                child: FlagImage(
                                  s.current.target,
                                  height: 56,
                                  width: 110,
                                  radius: 3,
                                ),
                              ),
                            )
                          : Text(
                              widget.capitals
                                  ? s.current.target.capital
                                  : s.current.target.name,
                              key: ValueKey(s.index),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyles.title2.copyWith(color: p.label),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.m),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${s.index + 1} / ${s.questions.length}',
                    style: TextStyles.numeric.copyWith(
                      color: p.label,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    formatDuration(s.elapsed),
                    style: TextStyles.numeric.copyWith(
                      color: p.secondaryLabel,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.s, Space.xs, 0, Space.xs),
            child: ProgressLine(
              value: (s.index + (result == null ? 0 : 1)) / s.questions.length,
              height: 3,
            ),
          ),
        ],
      ),
    );
  }
}
