import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../ui/pixel.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/atlas.dart';
import '../../quiz/mode_spec.dart';
import '../../ui/flag_image.dart';
import '../../quiz/question.dart';
import '../../ui/list_row.dart';
import '../../ui/quiz_options.dart';
import '../../ui/region_chips.dart';
import '../../ui/search_field.dart';
import '../../ui/tab_page.dart';
import '../flags/flags_screen.dart' show quizLocation;
import '../maps/map_view.dart';

/// The 50 states in one place: a map to study, then the map, flag and
/// capital quizzes, then every state with its flag and capital.
class UsScreen extends StatefulWidget {
  const UsScreen({super.key});

  @override
  State<UsScreen> createState() => _UsScreenState();
}

class _UsScreenState extends State<UsScreen> {
  String? _region;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final scope = AppScope.of(context);
    final us = scope.us!;
    final pool = us.inRegion(_region);
    final ids = {for (final s in pool) s.id};
    final study = [
      for (final s in pool)
        if (SearchField.matches(_query, [s.name, ...s.capitalAliases])) s,
    ];

    Widget modes(QuizTab tab) => SliverToBoxAdapter(
      child: TileGrid(
        children: [
          for (final mode in QuizMode.of(tab))
            ListRow(
              title: mode.title,
              subtitle: mode.subtitleFor(AtlasId.us),
              onTap: () => context.push(quizLocation(scope.quiz(mode, _region, AtlasId.us))),
            ),
        ],
      ),
    );

    return Scaffold(
      body: TabPage(
        atlas: const Offset(-98, 39),
        title: 'United States',
        onBack: () => context.pop(),
        slivers: [
          SliverToBoxAdapter(
            child: RegionChips(
              selected: _region,
              options: Atlas.usRegions,
              onSelect: (r) => setState(() => _region = r),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: Space.l)),
          SliverToBoxAdapter(
            child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: const BordersPicker()),
          ),
          ),
          SliverToBoxAdapter(
            child: PixelFrame(
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: ListenableBuilder(
                  listenable: scope.settings,
                  builder: (context, _) => MapView(
                    borders: scope.settings.borders,
                    map: us.map,
                    focus: _region == null ? us.map.worldFrame : us.map.frame(ids),
                    active: ids,
                    interactive: false,
                    nameOf: (id) => us.byId[id]?.name ?? id,
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.xs, Space.s, 0, 0),
              child: Text(switch (Theme.of(context).platform) {
                TargetPlatform.iOS || TargetPlatform.android => 'Tap a state to see its name.',
                _ => 'Point at a state to see its name.',
              }, style: TextStyles.footnote.copyWith(color: p.secondaryLabel)),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
          SliverToBoxAdapter(child: SectionLabel('Map · ${pool.length} states')),
          modes(QuizTab.maps),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
          const SliverToBoxAdapter(child: SectionLabel('Shapes')),
          modes(QuizTab.outlines),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
          SliverToBoxAdapter(
            child: ListenableBuilder(
              listenable: scope.settings,
              builder: (context, _) =>
                  SectionLabel('Flags · ${byDifficulty(pool, scope.settings.difficulty, scope.extras).length} states'),
            ),
          ),
          const SliverToBoxAdapter(child: DifficultyPicker()),
          modes(QuizTab.flags),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
          const SliverToBoxAdapter(child: SectionLabel('Capitals')),
          modes(QuizTab.capitals),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
          const SliverToBoxAdapter(child: SectionLabel('Study')),
          SliverToBoxAdapter(
            child: SearchField(hint: 'Search states or capitals', onChanged: (q) => setState(() => _query = q)),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: Space.m)),
          if (study.isEmpty)
            SliverToBoxAdapter(
              child: Text('No state matches “$_query”.', style: TextStyles.body.copyWith(color: p.secondaryLabel)),
            ),
          SliverList.builder(
            itemCount: study.length,
            itemBuilder: (context, i) {
              final s = study[i];
              return Container(
                padding: const EdgeInsets.symmetric(vertical: Space.s + 2),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: p.separator, width: 2)),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 56,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FlagImage(s, height: 32, width: 56),
                      ),
                    ),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Text(s.name, style: TextStyles.body.copyWith(color: p.label)),
                    ),
                    const SizedBox(width: Space.l),
                    Flexible(
                      child: Text(
                        s.capital,
                        textAlign: TextAlign.end,
                        style: TextStyles.body.copyWith(color: p.secondaryLabel),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
