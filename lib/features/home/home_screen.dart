import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../../ui/flag_image.dart';
import '../../ui/list_row.dart';
import '../../ui/pressable.dart';
import '../../ui/tab_page.dart';
import '../flags/flags_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final countries = scope.countries;
    final sample = countries[DateTime.now().day % countries.length];

    return TabPage(
      title: 'Geography',
      subtitle: '${countries.length} countries to learn',
      slivers: [
        SliverToBoxAdapter(
          child: ValueListenableBuilder(
            valueListenable: scope.lastPlayed,
            builder: (context, last, _) => last == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: Space.xl),
                    child: _ContinueCard(
                      title: '${last.mode.tab.label} · ${last.mode.title}',
                      detail: last.continent ?? 'All continents',
                      onTap: () => context.push(quizLocation(last.mode, last.continent)),
                    ),
                  ),
          ),
        ),
        const SliverToBoxAdapter(child: SectionLabel('Practice')),
        SliverToBoxAdapter(
          child: ListRow(
            title: 'Maps',
            subtitle: 'Find every country, continent by continent',
            leading: SizedBox(width: 36, child: Icon(Icons.map_rounded, size: 24, color: Palette.of(context).accent)),
            onTap: () => context.go('/maps'),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.s)),
        SliverToBoxAdapter(
          child: ListRow(
            title: 'Flags',
            subtitle: 'Multiple choice or typed, by continent',
            leading: SizedBox(width: 36, child: Center(child: FlagImage(sample, height: 24, width: 36, radius: 3))),
            onTap: () => context.go('/flags'),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.s)),
        SliverToBoxAdapter(
          child: ListRow(
            title: 'Capitals',
            subtitle: 'Type, pick or find every capital',
            leading: SizedBox(width: 36, child: Icon(Icons.location_city_rounded, size: 24, color: Palette.of(context).accent)),
            onTap: () => context.go('/capitals'),
          ),
        ),
      ],
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.title, required this.detail, required this.onTap});

  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Pressable(
      onTap: onTap,
      semanticLabel: 'Continue $title',
      child: Container(
        padding: const EdgeInsets.all(Space.xl),
        decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(Radii.panel)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Continue', style: TextStyles.footnote.copyWith(color: p.onAccent.withValues(alpha: 0.75), fontWeight: FontWeight.w600)),
                  const SizedBox(height: Space.xs),
                  Text(title, style: TextStyles.title2.copyWith(color: p.onAccent)),
                  const SizedBox(height: 2),
                  Text(detail, style: TextStyles.callout.copyWith(color: p.onAccent.withValues(alpha: 0.75))),
                ],
              ),
            ),
            Icon(Icons.play_arrow_rounded, size: 32, color: p.onAccent),
          ],
        ),
      ),
    );
  }
}
