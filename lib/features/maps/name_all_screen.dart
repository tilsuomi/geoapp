import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../core/data/atlas.dart';
import '../../app/theme/motion.dart';
import '../../app/theme/tokens.dart';
import '../../core/text/answer_matcher.dart';
import '../../quiz/mode_spec.dart';
import '../../quiz/name_all_session.dart';
import '../../ui/announce.dart';
import '../../ui/confirm_dialog.dart';
import '../../ui/progress_line.dart';
import '../../ui/pressable.dart';
import '../../ui/round_button.dart';
import '../flags/flag_quiz_screen.dart' show formatDuration;
import '../results/results_view.dart';
import 'map_view.dart';

/// Type every country (or capital) in a region from memory; each fills in on
/// the map the moment its full name (or an accepted abbreviation) is typed.
class NameAllScreen extends StatefulWidget {
  const NameAllScreen({
    super.key,
    required this.continent,
    this.capitals = false,
    this.atlas = AtlasId.world,
  });

  final String? continent;
  final bool capitals;

  /// Countries or US states.
  final AtlasId atlas;

  @override
  State<NameAllScreen> createState() => _NameAllScreenState();
}

class _NameAllScreenState extends State<NameAllScreen>
    with SingleTickerProviderStateMixin {
  late final AppScope _scope = context
      .getInheritedWidgetOfExactType<AppScope>()!;
  late final Atlas _atlas = _scope.atlas(widget.atlas);
  late final AnswerMatcher<String> _matcher = AnswerMatcher({
    for (final c in _atlas.places)
      c.id: widget.capitals ? c.capitalAliases : c.aliases,
  });
  late NameAllSession _session;
  late final _fade = AnimationController(
    vsync: this,
    duration: Timing.inkSpread,
  );
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _mapKey = GlobalKey<MapViewState>();
  Set<String> _fresh = {};
  Timer? _pause;
  Timer? _tick;
  String? _hint;
  bool _hintIsError = false;

  String get _regionName => _atlas.regionName(widget.continent);

  @override
  void initState() {
    super.initState();
    _start();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scope.lastPlayed.value = (
        mode: widget.capitals ? QuizMode.capitalTypeAll : QuizMode.mapTypeAll,
        continent: widget.continent,
        atlas: widget.atlas,
      ),
    );
  }

  void _start() {
    final region = _atlas.inRegion(widget.continent);
    _session = NameAllSession(region: region, matcher: _matcher);
    _fresh = {};
    _hint = null;
    _input.clear();
  }

  @override
  void dispose() {
    _pause?.cancel();
    _tick?.cancel();
    _fade.dispose();
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String text, {bool force = false}) {
    _pause?.cancel();
    final r = _session.check(text, force: force);
    final country = r.id == null
        ? null
        : _atlas.places.firstWhere((c) => c.id == r.id);
    final name = widget.capitals ? country?.capital : country?.name;
    setState(() {
      switch (r.outcome) {
        case NameOutcome.accepted:
          HapticFeedback.selectionClick();
          _fresh = {r.id!};
          _fade.forward(from: 0);
          _input.clear();
          final label = widget.capitals ? '$name, ${country!.name}' : name!;
          _setHint(r.near ? 'Close enough: $label' : label, error: false);
          announce(
            context,
            '$label. ${_session.named.length} of ${_session.region.length}',
          );
        case NameOutcome.waiting:
          _setHint(null, error: false);
          _pause = Timer(const Duration(milliseconds: 600), () {
            if (_input.text == text) _onChanged(text, force: true);
          });
        case NameOutcome.alreadyNamed:
          _setHint('$name is already named', error: true);
        case NameOutcome.notInRegion:
          _setHint('$name is not in $_regionName', error: true);
        case NameOutcome.none:
          _setHint(
            force && text.trim().isNotEmpty
                ? widget.capitals
                      ? 'Not a capital'
                      : 'Not a ${_atlas.noun} name'
                : null,
            error: true,
          );
      }
    });
  }

  void _setHint(String? text, {required bool error}) {
    _hint = text;
    _hintIsError = error;
  }

  /// Close the quiz; once anything is answered, ask first.
  Future<void> _leave() async {
    if (!_session.isDone &&
        _session.named.isNotEmpty &&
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

  void _giveUp() => setState(_session.giveUp);

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final map = _atlas.map;
    final ids = {for (final c in _session.region) c.id};

    if (_session.isDone) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.l),
                child: ResultsView(
                  mode: widget.capitals
                      ? QuizMode.capitalTypeAll
                      : QuizMode.mapTypeAll,
                  continent: widget.continent, atlas: widget.atlas,
                  score: _session.named.length,
                  total: _session.region.length,
                  elapsed: _session.elapsed,
                  missed: _session.missed,
                  asked: [for (final c in _session.region) c.id],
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
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: MapView(
                        key: _mapKey,
                        map: map,
                        focus: widget.continent == null
                            ? map.worldFrame
                            : map.frame(ids),
                        active: ids,
                        capitals: widget.capitals,
                        fills: {
                          for (final id in _session.named)
                            id: p.correct.withValues(alpha: 0.6),
                        },
                        fresh: _fresh,
                        fade: _fade,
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
                        child: _TopBar(
                          title:
                              'Name every ${widget.capitals ? 'capital' : _atlas.noun} in $_regionName',
                          named: _session.named.length,
                          total: _session.region.length,
                          elapsed: _session.elapsed,
                          onClose: _leave,
                          onGiveUp: _giveUp,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: Space.l,
                    bottom: Space.l,
                    child: RoundButton(
                      icon: Icons.center_focus_weak_rounded,
                      label: 'Reset view',
                      onTap: () => _mapKey.currentState?.fit(),
                    ),
                  ),
                ],
              ),
            ),
            _InputBar(
              placeholder: widget.capitals
                  ? 'Type a capital'
                  : 'Type a ${_atlas.noun}',
              controller: _input,
              focusNode: _focus,
              hint: _hint,
              hintIsError: _hintIsError,
              onChanged: _onChanged,
              onSubmitted: (t) {
                _onChanged(t, force: true);
                _focus.requestFocus();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.named,
    required this.total,
    required this.elapsed,
    required this.onClose,
    required this.onGiveUp,
  });

  final String title;
  final int named;
  final int total;
  final Duration elapsed;
  final VoidCallback onClose;
  final VoidCallback onGiveUp;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.s, Space.s, Space.s, Space.s),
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
                onTap: onClose,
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
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.footnote.copyWith(
                        color: p.secondaryLabel,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '$named',
                          style: TextStyles.title2.copyWith(
                            color: p.label,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          ' / $total',
                          style: TextStyles.callout.copyWith(
                            color: p.tertiaryLabel,
                          ),
                        ),
                        const SizedBox(width: Space.m),
                        Text(
                          formatDuration(elapsed),
                          style: TextStyles.numeric.copyWith(
                            color: p.secondaryLabel,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Pressable(
                onTap: onGiveUp,
                semanticLabel: 'Give up',
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.m,
                    vertical: Space.m,
                  ),
                  child: Text(
                    'Give up',
                    style: TextStyles.callout.copyWith(
                      color: p.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.s,
              Space.xs,
              Space.s,
              Space.xs,
            ),
            child: ProgressLine(
              value: total == 0 ? 0 : named / total,
              height: 3,
            ),
          ),
        ],
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.placeholder,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.hintIsError,
    required this.onChanged,
    required this.onSubmitted,
  });

  final String placeholder;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? hint;
  final bool hintIsError;
  final void Function(String) onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.separator, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.l,
                Space.m,
                Space.l,
                Space.m,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 20,
                    child: AnimatedSwitcher(
                      duration: Timing.fade,
                      layoutBuilder: (current, previous) => Stack(
                        alignment: Alignment.centerLeft,
                        children: [...previous, ?current],
                      ),
                      child: Text(
                        hint ?? '',
                        key: ValueKey(hint),
                        style: TextStyles.footnote.copyWith(
                          color: hintIsError ? p.wrong : p.correct,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.background,
                      borderRadius: BorderRadius.circular(Radii.row),
                    ),
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      autofocus: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      onChanged: onChanged,
                      onSubmitted: onSubmitted,
                      style: TextStyles.body.copyWith(color: p.label),
                      decoration: InputDecoration(
                        hintText: placeholder,
                        hintStyle: TextStyles.body.copyWith(
                          color: p.tertiaryLabel,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: Space.l,
                          vertical: Space.l - 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
