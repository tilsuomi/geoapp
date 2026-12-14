import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../../quiz/mode_spec.dart';
import '../../ui/list_row.dart';
import '../../ui/quiz_options.dart';
import '../../ui/region_chips.dart';
import '../../ui/tab_page.dart';
import '../flags/flags_screen.dart' show quizLocation;
import 'map_view.dart';

class MapsScreen extends StatefulWidget {
  const MapsScreen({super.key});

  @override
  State<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends State<MapsScreen> {
  String? _continent;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final ids = scope.idsIn(_continent);
    final names = {for (final c in scope.countries) c.id: c.name};
    final modes = QuizMode.of(QuizTab.maps);
    final shapes = QuizMode.of(QuizTab.outlines);
    Widget rows(List<QuizMode> modes) => SliverList.separated(
      itemCount: modes.length,
      separatorBuilder: (_, _) => const SizedBox(height: Space.s),
      itemBuilder: (context, i) => ListRow(
        title: modes[i].title,
        subtitle: modes[i].subtitle,
        onTap: () => context.push(quizLocation(scope.quiz(modes[i], _continent))),
      ),
    );

    return TabPage(
      atlas: const Offset(-75, 20),
      title: 'Maps',
      slivers: [
        SliverToBoxAdapter(
          child: RegionChips(
            selected: _continent,
            allLabel: 'World',
            onSelect: (c) => setState(() => _continent = c),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.l)),
        SliverToBoxAdapter(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Radii.panel),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: ListenableBuilder(
                listenable: scope.settings,
                builder: (context, _) => MapView(
                  borders: scope.settings.borders,
                  map: scope.worldMap,
                  focus: _continent == null ? scope.worldMap.worldFrame : scope.worldMap.frame(ids),
                  active: ids,
                  interactive: false,
                  nameOf: (id) => names[id] ?? id,
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.xs, Space.s, 0, 0),
            child: Text(switch (Theme.of(context).platform) {
              TargetPlatform.iOS || TargetPlatform.android => 'Tap a country to see its name.',
              _ => 'Point at a country to see its name.',
            }, style: TextStyles.footnote.copyWith(color: Palette.of(context).secondaryLabel)),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
        SliverToBoxAdapter(child: SectionLabel('Quiz · ${ids.length} countries')),
        const SliverToBoxAdapter(child: BordersPicker()),
        rows(modes),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
        const SliverToBoxAdapter(child: SectionLabel('Shapes')),
        rows(shapes),
      ],
    );
  }
}
