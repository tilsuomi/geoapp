import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../../quiz/mode_spec.dart';
import '../../ui/list_row.dart';
import '../../ui/region_chips.dart';
import '../../ui/search_field.dart';
import '../../ui/tab_page.dart';
import '../flags/flags_screen.dart' show quizLocation;

class CapitalsScreen extends StatefulWidget {
  const CapitalsScreen({super.key});

  @override
  State<CapitalsScreen> createState() => _CapitalsScreenState();
}

class _CapitalsScreenState extends State<CapitalsScreen> {
  String? _continent;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final pool = [...AppScope.of(context).inRegion(_continent)]..sort((a, b) => a.name.compareTo(b.name));
    final study = [
      for (final c in pool)
        if (SearchField.matches(_query, [c.name, ...c.capitalAliases])) c,
    ];
    final modes = QuizMode.of(QuizTab.capitals);

    return TabPage(
      atlas: const Offset(25, 0),
      title: 'Capitals',
      slivers: [
        SliverToBoxAdapter(
          child: RegionChips(selected: _continent, onSelect: (c) => setState(() => _continent = c)),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
        SliverToBoxAdapter(child: SectionLabel('Quiz · ${pool.length} capitals')),
        SliverList.separated(
          itemCount: modes.length,
          separatorBuilder: (_, _) => const SizedBox(height: Space.s),
          itemBuilder: (context, i) => ListRow(
            title: modes[i].title,
            subtitle: modes[i].subtitle,
            onTap: () => context.push(quizLocation(AppScope.of(context).quiz(modes[i], _continent))),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
        const SliverToBoxAdapter(child: SectionLabel('Study')),
        SliverToBoxAdapter(
          child: SearchField(hint: 'Search countries or capitals', onChanged: (q) => setState(() => _query = q)),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.m)),
        if (study.isEmpty)
          SliverToBoxAdapter(
            child: Text('No country matches “$_query”.', style: TextStyles.body.copyWith(color: p.secondaryLabel)),
          ),
        SliverList.builder(
          itemCount: study.length,
          itemBuilder: (context, i) => Container(
            padding: const EdgeInsets.symmetric(vertical: Space.m),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.separator, width: 0.5)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(study[i].name, style: TextStyles.body.copyWith(color: p.label)),
                ),
                const SizedBox(width: Space.l),
                Flexible(
                  child: Text(
                    study[i].capitals.join(', '),
                    textAlign: TextAlign.end,
                    style: TextStyles.body.copyWith(color: p.secondaryLabel),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
