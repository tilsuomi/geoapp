import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/motion.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/world_map.dart';
import '../../quiz/grader.dart';
import '../../quiz/mode_spec.dart';
import '../../quiz/question.dart';
import '../../quiz/quiz_session.dart';
import '../../ui/pressable.dart';
import '../flags/flag_quiz_screen.dart' show formatDuration;
import '../results/results_view.dart';
import 'map_view.dart';

/// Names a country; the player taps it on the map. Every country in the
/// region is asked once, in random order.
class MapQuizScreen extends StatefulWidget {
  const MapQuizScreen({super.key, required this.continent});

  final String? continent;

  @override
  State<MapQuizScreen> createState() => _MapQuizScreenState();
}

class _MapQuizScreenState extends State<MapQuizScreen> with SingleTickerProviderStateMixin {
  late QuizSession<String?> _session;
  late final _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 280));
  final _mapKey = GlobalKey<MapViewState>();
  final _fills = <String, Color>{};
  Set<String> _fresh = {};
  String? _wrongTap;
  Timer? _advance;
  late AppScope _scope;

  @override
  void initState() {
    super.initState();
    _scope = context.getInheritedWidgetOfExactType<AppScope>()!;
    _start();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scope.lastPlayed.value = (mode: QuizMode.mapFind, continent: widget.continent),
    );
  }

  late final Set<String> _regionIds = {
    for (final c in _scope.countries)
      if (widget.continent == null || c.continent == widget.continent) c.id,
  };

  void _start() {
    final all = _scope.countries;
    final pool = widget.continent == null ? all : all.where((c) => c.continent == widget.continent).toList();
    _session = QuizSession(questions: buildQuestions(pool, all, count: pool.length), grader: const IdGrader());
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
    if (_session.currentResult != null || _fills.containsKey(shape.id) && shape.id != _session.current.target.id) return;
    final target = _session.current.target.id;
    final result = await _session.submit(shape.id);
    if (result == null || !mounted) return;
    final p = Palette.of(context);
    if (result.correct) {
      HapticFeedback.lightImpact();
      setState(() => _paint({target: p.accent.withValues(alpha: 0.85)}));
      _advance = Timer(const Duration(milliseconds: 250), _next);
    } else {
      HapticFeedback.mediumImpact();
      setState(() {
        _wrongTap = shape.id;
        _paint({target: p.wrong.withValues(alpha: 0.75)});
      });
      _advance = Timer(Timing.revealWrong, _next);
    }
  }

  void _next() {
    setState(() {
      _session.next();
      _wrongTap = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final map = _scope.worldMap;
    final focus = widget.continent == null ? map.worldFrame : map.frame(_regionIds);
    final wrong = _wrongTap;

    if (_session.isDone) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.l),
                child: ResultsView(
                  session: _session,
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
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => context.pop()},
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
                    insets: EdgeInsets.only(top: top + 88),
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
                      wrongName: wrong == null ? null : _scope.countries.firstWhere((c) => c.id == wrong).name,
                      onClose: () => context.pop(),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: Space.l,
                bottom: MediaQuery.paddingOf(context).bottom + Space.l,
                child: _RoundButton(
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
  const _PromptBar({required this.session, required this.wrongName, required this.onClose});

  final QuizSession<String?> session;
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
    final label = result == null ? 'Find' : (result.correct ? 'Correct' : 'You tapped ${widget.wrongName}');
    final labelColor = result == null ? p.secondaryLabel : (result.correct ? p.correct : p.wrong);
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.s, Space.s, Space.l, Space.s),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(Radii.panel),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Row(
        children: [
          Pressable(
            onTap: widget.onClose,
            semanticLabel: 'Close quiz',
            pressedScale: 0.9,
            child: SizedBox.square(dimension: 44, child: Icon(Icons.close_rounded, size: 22, color: p.secondaryLabel)),
          ),
          const SizedBox(width: Space.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyles.footnote.copyWith(color: labelColor, fontWeight: FontWeight.w600)),
                AnimatedSwitcher(
                  duration: Timing.fade,
                  layoutBuilder: (current, previous) => Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
                  child: Text(
                    s.current.target.name,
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
              Text('${s.index + 1} / ${s.questions.length}', style: TextStyles.numeric.copyWith(color: p.label, fontSize: 15)),
              Text(formatDuration(s.elapsed), style: TextStyles.numeric.copyWith(color: p.secondaryLabel, fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      pressedScale: 0.92,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: p.surface,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 16, offset: const Offset(0, 4))],
        ),
        child: Icon(icon, size: 22, color: p.label),
      ),
    );
  }
}
