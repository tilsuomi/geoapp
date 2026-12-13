import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/country.dart';
import '../../quiz/mode_spec.dart';
import '../../ui/flag_image.dart';
import '../../ui/list_row.dart';
import '../../ui/pressable.dart';
import '../../ui/tab_page.dart';

String quizLocation(QuizMode mode, String? continent) =>
    Uri(path: '/quiz/${mode.name}', queryParameters: continent == null ? null : {'continent': continent}).toString();

class FlagsScreen extends StatefulWidget {
  const FlagsScreen({super.key});

  @override
  State<FlagsScreen> createState() => _FlagsScreenState();
}

class _FlagsScreenState extends State<FlagsScreen> {
  String? _continent;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final all = AppScope.of(context).countries;
    final pool = _continent == null ? all : all.where((c) => c.continent == _continent).toList();

    return TabPage(
      title: 'Flags',
      slivers: [
        SliverToBoxAdapter(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                for (final c in [null, ...Country.continents])
                  Padding(
                    padding: const EdgeInsets.only(right: Space.s),
                    child: _Chip(
                      label: c ?? 'All',
                      selected: c == _continent,
                      onTap: () => setState(() => _continent = c),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
        SliverToBoxAdapter(child: SectionLabel('Quiz · ${pool.length} flags')),
        SliverList.separated(
          itemCount: QuizMode.values.length,
          separatorBuilder: (_, _) => const SizedBox(height: Space.s),
          itemBuilder: (context, i) {
            final mode = QuizMode.values[i];
            return ListRow(
              title: mode.title,
              subtitle: mode.subtitle,
              onTap: () => context.push(quizLocation(mode, _continent)),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
        const SliverToBoxAdapter(child: SectionLabel('Study')),
        SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 128,
            mainAxisExtent: 104,
            crossAxisSpacing: Space.m,
            mainAxisSpacing: Space.m,
          ),
          itemCount: pool.length,
          itemBuilder: (context, i) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 60, child: Align(alignment: Alignment.centerLeft, child: FlagImage(pool[i], height: 56, width: 112))),
              const SizedBox(height: Space.s),
              Text(
                pool[i].name,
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

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      pressedScale: 0.94,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
        decoration: BoxDecoration(
          color: selected ? p.label : p.surface,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyles.callout.copyWith(
            color: selected ? p.background : p.label,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
