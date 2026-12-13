import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/stats_store.dart';
import '../../ui/flag_image.dart';
import '../../ui/list_row.dart';
import '../../ui/pressable.dart';
import '../../ui/tab_page.dart';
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
        final byId = {for (final c in scope.countries) c.id: c};

        // One row per mode and region played, most recent first.
        final played = <LastPlayed, int>{};
        for (final r in stats.records.reversed) {
          final key = (mode: r.mode, continent: r.continent);
          played[key] = (played[key] ?? 0) + 1;
        }
        final missed = stats.mostMissed();

        return TabPage(
      atlas: const Offset(140, -25),
          title: 'Stats',
          subtitle: stats.records.isEmpty ? null : '${stats.records.length} ${stats.records.length == 1 ? 'quiz' : 'quizzes'} finished',
          slivers: [
            if (stats.records.isEmpty)
              SliverToBoxAdapter(
                child: Text('Finish a quiz to see your results here.', style: TextStyles.body.copyWith(color: p.secondaryLabel)),
              ),
            if (played.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SectionLabel('Best results')),
              SliverList.separated(
                itemCount: played.length,
                separatorBuilder: (_, _) => const SizedBox(height: Space.s),
                itemBuilder: (context, i) {
                  final (key, plays) = (played.keys.elementAt(i), played.values.elementAt(i));
                  final best = stats.best(key.mode, key.continent)!;
                  return ListRow(
                    title: '${key.mode.tab.label} · ${key.mode.title}',
                    subtitle: '${key.continent ?? 'All continents'} · best ${best.score} / ${best.total} '
                        'in ${formatDuration(best.elapsed)} · played $plays×',
                    onTap: () => context.push(quizLocation(key.mode, key.continent)),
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
                        style: TextStyles.footnote.copyWith(color: p.secondaryLabel),
                      ),
                    ),
                    Pressable(
                      onTap: () => _confirmReset(context, stats),
                      semanticLabel: 'Reset stats',
                      child: Padding(
                        padding: const EdgeInsets.all(Space.m),
                        child: Text('Reset stats', style: TextStyles.callout.copyWith(color: p.wrong, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (missed.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
              const SliverToBoxAdapter(child: SectionLabel('Missed most often')),
              SliverList.builder(
                itemCount: missed.length,
                itemBuilder: (context, i) {
                  final (id, count) = missed[i];
                  final c = byId[id];
                  if (c == null) return const SizedBox.shrink();
                  return Container(
                    padding: const EdgeInsets.symmetric(vertical: Space.m),
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.separator, width: 0.5))),
                    child: Row(
                      children: [
                        SizedBox(width: 44, child: Center(child: FlagImage(c, height: 28, width: 44, radius: 3))),
                        const SizedBox(width: Space.m),
                        Expanded(child: Text(c.name, style: TextStyles.body.copyWith(color: p.label))),
                        Text('$count×', style: TextStyles.numeric.copyWith(color: p.secondaryLabel, fontSize: 15)),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

Future<void> _confirmReset(BuildContext context, StatsStore stats) async {
  final p = Palette.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.panel)),
      title: Text('Reset stats?', style: TextStyles.title2.copyWith(color: p.label)),
      content: Text(
        'Every quiz result and best score on this device is deleted. This cannot be undone.',
        style: TextStyles.body.copyWith(color: p.secondaryLabel),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('Cancel', style: TextStyles.callout.copyWith(color: p.accent)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text('Reset', style: TextStyles.callout.copyWith(color: p.wrong, fontWeight: FontWeight.w600)),
        ),
      ],
    ),
  );
  if (ok ?? false) stats.reset();
}
