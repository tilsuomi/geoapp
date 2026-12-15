import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/leaderboard.dart';
import '../../core/data/stats_store.dart';
import '../../core/text/format.dart';
import '../../quiz/daily.dart';
import '../../quiz/mode_spec.dart';
import '../../ui/leaderboard_list.dart';
import '../../ui/pixel.dart';
import '../../ui/pressable.dart';
import '../../ui/list_row.dart';
import '../../ui/tab_page.dart';
import '../flags/flags_screen.dart' show quizLocation;
import '../flags/flag_quiz_screen.dart' show formatDuration;

/// The Daily Geotopia's home: today's quiz or today's result, the streak,
/// the fastest runs and every day played.
class DailyScreen extends StatelessWidget {
  const DailyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: scope.stats,
      builder: (context, _) {
        final p = Palette.of(context);
        final stats = scope.stats;
        final today = Daily.today;
        final result = stats.daily(today);
        final history = stats.dailyHistory;
        final fastest = [...history]..sort((a, b) => a.beats(b) ? -1 : (b.beats(a) ? 1 : 0));
        final streak = stats.dailyStreak(today);
        return Scaffold(
          body: TabPage(
            atlas: const Offset(0, 20),
            title: 'Daily Geotopia',
            maxWidth: 760,
            subtitle: formatDay(today),
            onBack: () => context.pop(),
            slivers: [
              SliverToBoxAdapter(child: DailyCard(expanded: true)),
              if (result != null) ...[
                const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
                SliverToBoxAdapter(
                  child: _TodayBoard(quiz: quizKey(QuizMode.daily, today), result: result),
                ),
              ],
              if (history.isNotEmpty) ...[
                const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
                SliverToBoxAdapter(
                  child: Row(
                    children: [
                      _Figure(value: '$streak', label: streak == 1 ? 'day in a row' : 'days in a row'),
                      _Figure(value: '${history.length}', label: history.length == 1 ? 'day played' : 'days played'),
                      _Figure(
                        value: '${history.where((r) => r.score == r.total).length}',
                        label: 'perfect days',
                      ),
                    ],
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
                const SliverToBoxAdapter(child: SectionLabel('Fastest runs')),
                SliverToBoxAdapter(
                  child: LeaderboardList(
                    entries: [
                      for (final r in fastest.take(5))
                        LeaderboardEntry(
                          player: formatDay(r.continent ?? '', year: false),
                          score: r.score,
                          total: r.total,
                          elapsed: r.elapsed,
                          at: r.at,
                        ),
                    ],
                    highlight: result?.at,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
                const SliverToBoxAdapter(child: SectionLabel('Every day')),
                SliverList.builder(
                  itemCount: history.length,
                  itemBuilder: (context, i) {
                    final r = history[i];
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: Space.m),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: p.separator, width: 2)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(formatDay(r.continent ?? ''), style: TextStyles.body.copyWith(color: p.label)),
                          ),
                          Text(
                            '${r.score} / ${r.total}',
                            style: TextStyles.numeric.copyWith(color: p.label, fontSize: 15),
                          ),
                          const SizedBox(width: Space.l),
                          SizedBox(
                            width: 44,
                            child: Text(
                              formatDuration(r.elapsed),
                              textAlign: TextAlign.end,
                              style: TextStyles.numeric.copyWith(color: p.secondaryLabel, fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
              SliverToBoxAdapter(
                child: Text(
                  'Ranked by score, then time. Everyone gets the same 15 questions each day; '
                  'leaderboards with other players arrive with accounts.',
                  style: TextStyles.footnote.copyWith(color: p.tertiaryLabel),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Today's Daily: a way in, or how it went. On Home and on the Daily page.
class DailyCard extends StatelessWidget {
  const DailyCard({super.key, this.expanded = false});

  /// On the Daily page itself: no link to it, more explanation.
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: scope.stats,
      builder: (context, _) {
        final p = Palette.of(context);
        final today = Daily.today;
        final result = scope.stats.daily(today);
        final unfinished = result == null && scope.stats.dailyStarted == today;
        final open = result == null && !unfinished;
        final streak = scope.stats.dailyStreak(today);
        final (title, detail) = switch (result) {
          final r? => ('${r.score} / ${r.total} in ${formatDuration(r.elapsed)}', 'Back tomorrow for a new one'),
          null when unfinished => ('Left unfinished', 'One try a day: back tomorrow for a new one'),
          null => (
            'Today’s 15 questions',
            expanded
                ? 'Five easy, five medium, five hard: flags, capitals and shapes. One try, and the clock counts.'
                : 'Easy to hard. One try a day',
          ),
        };
        final go = !expanded
            ? () => context.push('/daily')
            : open
            ? () => context.push(quizLocation(quizKey(QuizMode.daily, today)))
            : null;
        const navy = Color(0xFF062C68);
        final dim = Colors.white.withValues(alpha: 0.82);
        // The level sign: always navy with a gold frame, the one place gold
        // frames anything, in both light and dark.
        return Semantics(
          container: true,
          child: Pressable(
            // From Home, the sign opens the Daily page, which explains the one
            // try before starting it; a stray tap on Home never spends it.
            onTap: go,
            semanticLabel: open && expanded ? 'Play today’s Daily Geotopia' : 'Daily Geotopia: $title',
            child: Container(
              padding: const EdgeInsets.all(Space.xl),
              decoration: pixelPanel(p, color: navy, frame: p.gold, width: Px.frame + 1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Today · ${formatDay(today, year: false)}'.toUpperCase(),
                          style: TextStyles.legend.copyWith(color: p.gold),
                        ),
                      ),
                      if (streak > 0) ...[
                        PixelIcon(PixelGlyph.fire, size: 16, color: p.gold),
                        const SizedBox(width: Space.xs),
                        Text(
                          '$streak DAY${streak == 1 ? '' : 'S'}',
                          style: TextStyles.legend.copyWith(color: p.gold),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: Space.m),
                  PixelTitle(
                    expanded || result != null || unfinished ? title : 'Daily Geotopia',
                    style: TextStyles.title.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: Space.s),
                  Text(
                    expanded || result != null || unfinished ? detail : '$title. $detail.',
                    style: TextStyles.callout.copyWith(color: dim),
                  ),
                  const SizedBox(height: Space.l),
                  const _Route(),
                  if (go != null) ...[
                    const SizedBox(height: Space.l),
                    PixelButton(
                      label: !expanded && !open ? 'See the board' : 'Play today',
                      icon: !expanded && !open ? null : PixelGlyph.play,
                      kind: open ? PixelButtonKind.gold : PixelButtonKind.secondary,
                      onTap: go,
                      semanticLabel: open && expanded ? 'Play today’s Daily Geotopia' : null,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The fifteen stops, easy to hard, as pixel squares in each level's colour.
class _Route extends StatelessWidget {
  const _Route();

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Semantics(
      label: '5 easy, 5 medium, 5 hard',
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, c) {
          // Squares up to 20 px, shrinking to fit a narrow card.
          const gaps = 12 * Space.xs + 2 * Space.m;
          final size = ((c.maxWidth - gaps) / 15).clamp(8.0, 20.0).floorToDouble();
          return Row(
            children: [
              for (var i = 0; i < 15; i++) ...[
                if (i > 0) SizedBox(width: i % 5 == 0 ? Space.m : Space.xs),
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: switch (i ~/ 5) { 0 => p.correct, 1 => p.accent, _ => p.wrong },
                    border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Today's board: on this device, only today's own run; online, everyone's.
class _TodayBoard extends StatefulWidget {
  const _TodayBoard({required this.quiz, required this.result});

  final QuizKey quiz;
  final QuizRecord result;

  @override
  State<_TodayBoard> createState() => _TodayBoardState();
}

class _TodayBoardState extends State<_TodayBoard> {
  late final Future<List<LeaderboardEntry>> _board = AppScope.of(
    context,
  ).leaderboard.top(widget.quiz, limit: 10);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _board,
    builder: (context, snap) {
      final entries = snap.data ?? const <LeaderboardEntry>[];
      if (entries.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Today’s leaderboard'),
          LeaderboardList(entries: entries, highlight: widget.result.at),
        ],
      );
    },
  );
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: TextStyles.title.copyWith(color: p.label)),
          Text(label.toUpperCase(), style: TextStyles.legend.copyWith(color: p.secondaryLabel)),
        ],
      ),
    );
  }
}
