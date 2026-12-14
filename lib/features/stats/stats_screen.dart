import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/atlas.dart';
import '../../core/data/stats_store.dart';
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


        // One row per mode and region played, most recent first.
        final played = <LastPlayed, int>{};
        final lastAt = <LastPlayed, DateTime>{};
        for (final r in stats.records.reversed) {
          final key = (mode: r.mode, continent: r.continent, atlas: r.atlas);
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
            if (played.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
              const SliverToBoxAdapter(child: SectionLabel('Best results')),
              SliverList.separated(
                itemCount: played.length,
                separatorBuilder: (_, _) => const SizedBox(height: Space.s),
                itemBuilder: (context, i) {
                  final (key, plays) = (
                    played.keys.elementAt(i),
                    played.values.elementAt(i),
                  );
                  final best = stats.best(key.mode, key.continent, key.atlas)!;
                  final us = key.atlas == AtlasId.us;
                  return ListRow(
                    title: key.mode.heading(key.atlas),
                    subtitle:
                        '${key.continent ?? (us ? 'All states' : 'All continents')} · best ${best.score} / ${best.total} '
                        'in ${formatDuration(best.elapsed)} · played $plays×, last ${playedOn(lastAt[key]!, now)}',
                    onTap: () =>
                        context.push(quizLocation(key.mode, key.continent, key.atlas)),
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
