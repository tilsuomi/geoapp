import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../../quiz/mode_spec.dart';
import '../../ui/list_row.dart';
import '../../ui/pixel.dart';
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
    final wide = MediaQuery.sizeOf(context).width >= 980;
    Widget rows(List<QuizMode> modes, {int columns = 3}) => TileGrid(
      maxColumns: columns,
      children: [
        for (final m in modes)
          ListRow(
            title: m.title,
            subtitle: m.subtitle,
            onTap: () => context.push(quizLocation(scope.quiz(m, _continent))),
          ),
      ],
    );
    final map = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelFrame(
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
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.xs, Space.m, 0, 0),
          child: Text(switch (Theme.of(context).platform) {
            TargetPlatform.iOS || TargetPlatform.android => 'Tap a country to see its name.',
            _ => 'Point at a country to see its name.',
          }, style: TextStyles.footnote.copyWith(color: Palette.of(context).secondaryLabel)),
        ),
      ],
    );
    final quiz = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel('Quiz · ${ids.length} countries'),
        rows(modes, columns: wide ? 1 : 3),
      ],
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
        // Near the top: it changes the map below and every map quiz.
        SliverToBoxAdapter(
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: const BordersPicker()),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
        SliverToBoxAdapter(
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: map),
                    const SizedBox(width: Space.xl),
                    Expanded(flex: 2, child: quiz),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [map, const SizedBox(height: Space.xl), quiz],
                ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
        const SliverToBoxAdapter(child: SectionLabel('Shapes')),
        SliverToBoxAdapter(child: rows(shapes)),
      ],
    );
  }
}
