import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/leaderboard.dart';
import '../../core/data/stats_store.dart';
import '../../quiz/mode_spec.dart';
import '../../ui/leaderboard_list.dart';
import '../../ui/flag_image.dart';
import '../../ui/list_row.dart';
import '../../ui/confirm_dialog.dart';
import '../../ui/pressable.dart';
import '../../ui/tab_page.dart';
import 'knowledge_atlas.dart';
import '../flags/flag_quiz_screen.dart' show formatDuration;
import '../flags/flags_screen.dart' show quizLocation;

/// Best result per quiz played, and the countries missed most often.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: scope.stats,
      builder: (context, _) {
        final p = Palette.of(context);
        final stats = scope.stats;

        // One row per quiz variant played, most recent first.
        final played = <QuizKey, int>{};
        final lastAt = <QuizKey, DateTime>{};
        for (final r in stats.records.reversed) {
          // Every Daily is its own board; they share one row, to the Daily page.
          if (r.mode == QuizMode.daily) continue;
          final key = r.key;
          played[key] = (played[key] ?? 0) + 1;
          lastAt.putIfAbsent(key, () => r.at);
        }
        final now = DateTime.now();
        final missed = stats.mostMissed();

        return TabPage(
          atlas: const Offset(140, -25),
          title: 'Stats',
          subtitle: stats.records.isEmpty
              ? null
              : '${stats.records.length} ${stats.records.length == 1 ? 'quiz' : 'quizzes'} finished',
          slivers: [
            const SliverToBoxAdapter(child: SectionLabel('Your atlas')),
            const SliverToBoxAdapter(child: KnowledgeAtlas(byContinent: true)),
            if (stats.records.isEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: Space.l)),
              SliverToBoxAdapter(
                child: Text(
                  'Countries fill in as you play: green when you get them right, red when they need another look.',
                  style: TextStyles.body.copyWith(color: p.secondaryLabel),
                ),
              ),
            ],
            if (played.isNotEmpty || stats.dailyHistory.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
              const SliverToBoxAdapter(child: SectionLabel('High scores')),
              if (stats.dailyHistory.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: ListRow(
                    title: 'Daily Geotopia',
                    subtitle: () {
                      final h = stats.dailyHistory;
                      final best = h.reduce((a, b) => b.beats(a) ? b : a);
                      return '${h.length} ${h.length == 1 ? 'day' : 'days'} played · '
                          'best ${best.score} / ${best.total} in ${formatDuration(best.elapsed)}';
                    }(),
                    onTap: () => context.push('/daily'),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: Space.s)),
              ],
              SliverList.separated(
                itemCount: played.length,
                separatorBuilder: (_, _) => const SizedBox(height: Space.s),
                itemBuilder: (context, i) {
                  final (key, plays) = (
                    played.keys.elementAt(i),
                    played.values.elementAt(i),
                  );
                  final best = stats.best(key)!;
                  final score = key.mode.streak
                      ? '${best.score} in a row'
                      : '${best.score} / ${best.total}';
                  return ListRow(
                    title: key.heading,
                    subtitle: [
                      if (key.detail.isNotEmpty) key.detail,
                      'best $score in ${formatDuration(best.elapsed)}',
                      'played $plays×, last ${playedOn(lastAt[key]!, now)}',
                    ].join(' · '),
                    onTap: () => _showBoard(context, key),
                  );
                },
              ),
            ],
            if (missed.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
              const SliverToBoxAdapter(
                child: SectionLabel('Missed most often'),
              ),
              SliverList.builder(
                itemCount: missed.length,
                itemBuilder: (context, i) {
                  final (id, count) = missed[i];
                  final c = scope.place(id);
                  if (c == null) return const SizedBox.shrink();
                  return Container(
                    padding: const EdgeInsets.symmetric(vertical: Space.m),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: p.separator, width: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 44,
                          child: Center(
                            child: FlagImage(
                              c,
                              height: 28,
                              width: 44,
                              radius: 3,
                            ),
                          ),
                        ),
                        const SizedBox(width: Space.m),
                        Expanded(
                          child: Text(
                            c.name,
                            style: TextStyles.body.copyWith(color: p.label),
                          ),
                        ),
                        Text(
                          '$count×',
                          style: TextStyles.numeric.copyWith(
                            color: p.secondaryLabel,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
            if (stats.records.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
              SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Saved on this device only.',
                        style: TextStyles.footnote.copyWith(
                          color: p.secondaryLabel,
                        ),
                      ),
                    ),
                    Pressable(
                      onTap: () => _confirmReset(context, stats),
                      semanticLabel: 'Reset stats',
                      child: Padding(
                        padding: const EdgeInsets.all(Space.m),
                        child: Text(
                          'Reset stats',
                          style: TextStyles.callout.copyWith(
                            color: p.wrong,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// One variant's leaderboard in a sheet, with a way to play it again.
Future<void> _showBoard(BuildContext context, QuizKey key) async {
  final board = AppScope.of(context).leaderboard;
  final entries = await board.top(key);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Palette.of(context).background,
    builder: (sheet) =>
        _BoardSheet(quiz: key, title: board.title, entries: entries),
  );
}

class _BoardSheet extends StatelessWidget {
  const _BoardSheet({
    required this.quiz,
    required this.title,
    required this.entries,
  });

  final QuizKey quiz;
  final String title;
  final List<LeaderboardEntry> entries;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.l,
            Space.xl,
            Space.l,
            Space.l,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                quiz.heading,
                style: TextStyles.title2.copyWith(color: p.label),
              ),
              if (quiz.detail.isNotEmpty)
                Text(
                  quiz.detail,
                  style: TextStyles.callout.copyWith(color: p.secondaryLabel),
                ),
              const SizedBox(height: Space.l),
              Text(
                title.toUpperCase(),
                style: TextStyles.legend.copyWith(color: p.secondaryLabel),
              ),
              const SizedBox(height: Space.s),
              Flexible(
                child: SingleChildScrollView(
                  child: LeaderboardList(
                    entries: entries,
                    streak: quiz.mode.streak,
                  ),
                ),
              ),
              const SizedBox(height: Space.s),
              Text(
                'Ranked by score, then time. Online leaderboards arrive with accounts.',
                style: TextStyles.footnote.copyWith(color: p.tertiaryLabel),
              ),
              const SizedBox(height: Space.l),
              Pressable(
                onTap: () {
                  Navigator.of(context).pop();
                  context.push(quizLocation(quiz));
                },
                semanticLabel: 'Play',
                child: Container(
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(Radii.row),
                  ),
                  child: Text(
                    'Play',
                    style: TextStyles.bodyStrong.copyWith(color: p.onAccent),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _confirmReset(BuildContext context, StatsStore stats) async {
  final ok = await confirm(
    context,
    title: 'Reset stats?',
    message: 'Every quiz result and best score on this device is deleted. This cannot be undone.',
    action: 'Reset',
  );
  if (ok) stats.reset();
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "today", "yesterday", "12 Dec" or "12 Dec 2025".
String playedOn(DateTime at, DateTime now) {
  final day = DateTime(at.year, at.month, at.day);
  final days = DateTime(now.year, now.month, now.day).difference(day).inDays;
  if (days == 0) return 'today';
  if (days == 1) return 'yesterday';
  final d = '${at.day} ${_months[at.month - 1]}';
  return at.year == now.year ? d : '$d ${at.year}';
}
