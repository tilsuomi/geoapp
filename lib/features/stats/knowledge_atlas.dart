import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/country.dart';
import '../../quiz/mode_spec.dart';
import '../../ui/segmented.dart';
import '../maps/map_view.dart';

/// The world shaded by what the player knows in one skill: green where the
/// latest answer was right, red where it was missed, plain where never asked.
class KnowledgeAtlas extends StatefulWidget {
  const KnowledgeAtlas({super.key, this.byContinent = false});

  /// Also list known / total per continent (Stats).
  final bool byContinent;

  @override
  State<KnowledgeAtlas> createState() => _KnowledgeAtlasState();
}

class _KnowledgeAtlasState extends State<KnowledgeAtlas> {
  QuizTab? _tab;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final p = Palette.of(context);
    return ListenableBuilder(
      listenable: scope.stats,
      builder: (context, _) {
        // Start on the skill played last.
        final last = scope.lastPlayed.value?.mode.tab;
        final tab = _tab ?? (_skills.contains(last) ? last! : QuizTab.maps);
        final countries = scope.inRegion(null);
        final all = {for (final c in countries) c.id};
        final known = {
          for (final e
              in scope.stats.knowledge(tab, (r) => scope.idsIn(r)).entries)
            if (all.contains(e.key)) e.key: e.value,
        };
        final right = known.values.where((k) => k).length;
        final wrong = known.length - right;
        final status = {true: 'known', false: 'to review'};
        final map = scope.worldMap;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Segmented<QuizTab>(
              value: tab,
              options: {for (final t in _skills) t: t.label},
              onChanged: (t) => setState(() => _tab = t),
            ),
            const SizedBox(height: Space.m),
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.panel),
              child: AspectRatio(
                aspectRatio: map.worldFrame.width / map.worldFrame.height,
                child: MapView(
                  map: map,
                  focus: map.worldFrame,
                  active: all,
                  interactive: false,
                  fills: {
                    for (final e in known.entries)
                      e.key: e.value
                          ? p.correct.withValues(alpha: 0.55)
                          : p.wrong.withValues(alpha: 0.45),
                  },
                  nameOf: (id) {
                    final name = scope.countries
                        .firstWhere((c) => c.id == id)
                        .name;
                    return '$name · ${status[known[id]] ?? 'not asked yet'}';
                  },
                ),
              ),
            ),
            const SizedBox(height: Space.m),
            Wrap(
              spacing: Space.l,
              runSpacing: Space.xs,
              children: [
                _Key(
                  color: p.correct.withValues(alpha: 0.55),
                  label: '$right known',
                ),
                _Key(
                  color: p.wrong.withValues(alpha: 0.45),
                  label: '$wrong to review',
                ),
                _Key(
                  color: p.mapLand,
                  label: '${all.length - known.length} not asked yet',
                ),
              ],
            ),
            if (widget.byContinent) ...[
              const SizedBox(height: Space.l),
              for (final continent in Country.continents)
                _ContinentRow(
                  name: continent,
                  total: countries
                      .where((c) => c.continent == continent)
                      .length,
                  known: countries
                      .where(
                        (c) =>
                            c.continent == continent && (known[c.id] ?? false),
                      )
                      .length,
                ),
            ],
          ],
        );
      },
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: p.mapBorder, width: 0.5),
          ),
        ),
        const SizedBox(width: Space.xs + 2),
        Text(
          label,
          style: TextStyles.footnote.copyWith(color: p.secondaryLabel),
        ),
      ],
    );
  }
}

class _ContinentRow extends StatelessWidget {
  const _ContinentRow({
    required this.name,
    required this.known,
    required this.total,
  });

  final String name;
  final int known;
  final int total;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Semantics(
      label: '$name: $known of $total known',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.s),
        child: Row(
          children: [
            SizedBox(
              width: 132,
              child: Text(
                name,
                style: TextStyles.callout.copyWith(color: p.label),
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: SizedBox(
                  height: 4,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: p.separator),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: total == 0 ? 0 : known / total,
                        child: ColoredBox(color: p.correct),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: Space.m),
            SizedBox(
              width: 64,
              child: Text(
                '$known / $total',
                textAlign: TextAlign.right,
                style: TextStyles.numeric.copyWith(
                  color: p.secondaryLabel,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The skills the atlas maps: shapes and games are not per-country skills.
const _skills = [QuizTab.maps, QuizTab.flags, QuizTab.capitals];
