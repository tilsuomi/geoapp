import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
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

/// The route that plays [quiz]: /quiz/flagChoice?continent=Europe&level=hard.
String quizLocation(QuizKey quiz) {
  final query = {
    'continent': ?quiz.continent,
    if (quiz.atlas != AtlasId.world) 'atlas': quiz.atlas.name,
    if (quiz.difficulty != Difficulty.medium) 'level': quiz.difficulty.name,
    if (!quiz.borders) 'borders': 'off',
  };
  return Uri(path: '/quiz/${quiz.mode.name}', queryParameters: query.isEmpty ? null : query).toString();
}

class FlagsScreen extends StatefulWidget {
  const FlagsScreen({super.key});

  @override
  State<FlagsScreen> createState() => _FlagsScreenState();
}

class _FlagsScreenState extends State<FlagsScreen> {
  String? _continent;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final scope = AppScope.of(context);
    final pool = scope.inRegion(_continent);
    final study = [
      for (final c in pool)
        if (SearchField.matches(_query, [c.name, ...c.aliases])) c,
    ];
    final modes = QuizMode.of(QuizTab.flags);

    return TabPage(
      atlas: const Offset(100, 30),
      title: 'Flags',
      slivers: [
        SliverToBoxAdapter(
          child: RegionChips(
            selected: _continent,
            more: {for (final g in AppScope.of(context).groups.keys) g: AppScope.of(context).inRegion(g).length},
            onSelect: (c) => setState(() => _continent = c),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
        // Rebuilt with the difficulty: easy and hard ask fewer flags.
        SliverToBoxAdapter(
          child: ListenableBuilder(
            listenable: scope.settings,
            builder: (context, _) =>
                SectionLabel('Quiz · ${byDifficulty(pool, scope.settings.difficulty, scope.extras).length} flags'),
          ),
        ),
        const SliverToBoxAdapter(child: DifficultyPicker()),
        SliverList.separated(
          itemCount: modes.length,
          separatorBuilder: (_, _) => const SizedBox(height: Space.s),
          itemBuilder: (context, i) {
            final mode = modes[i];
            return ListRow(
              title: mode.title,
              subtitle: mode.subtitle,
              onTap: () => context.push(quizLocation(scope.quiz(mode, _continent))),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
        const SliverToBoxAdapter(child: SectionLabel('Study')),
        SliverToBoxAdapter(
          child: SearchField(hint: 'Search flags', onChanged: (q) => setState(() => _query = q)),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.m)),
        if (study.isEmpty)
          SliverToBoxAdapter(
            child: Text('No country matches “$_query”.', style: TextStyles.body.copyWith(color: p.secondaryLabel)),
          ),
        SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 128,
            mainAxisExtent: 104,
            crossAxisSpacing: Space.m,
            mainAxisSpacing: Space.m,
          ),
          itemCount: study.length,
          itemBuilder: (context, i) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 60,
                child: Align(alignment: Alignment.centerLeft, child: FlagImage(study[i], height: 56, width: 112)),
              ),
              const SizedBox(height: Space.s),
              Text(
                study[i].name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.footnote.copyWith(color: p.label),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
