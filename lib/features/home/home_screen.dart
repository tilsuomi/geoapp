import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../maps/map_view.dart';
import '../../ui/list_row.dart';
import '../../ui/pressable.dart';
import '../../ui/tab_page.dart';
import '../../core/data/atlas.dart';
import '../../quiz/mode_spec.dart';
import '../flags/flags_screen.dart';
import '../stats/knowledge_atlas.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final countries = scope.countries;

    return TabPage(
      atlas: const Offset(15, 45),
      title: 'Geography',
      trailing: Pressable(
        onTap: () => context.push('/settings'),
        semanticLabel: 'Settings',
        pressedScale: 0.9,
        child: SizedBox.square(
          dimension: 44,
          child: Icon(
            Icons.settings_outlined,
            size: 24,
            color: Palette.of(context).secondaryLabel,
          ),
        ),
      ),
      subtitle: '${countries.length} countries to learn',
      slivers: [
        SliverToBoxAdapter(
          child: ValueListenableBuilder(
            valueListenable: scope.lastPlayed,
            builder: (context, last, _) => Padding(
              padding: const EdgeInsets.only(bottom: Space.xl),
              // First launch: one clear place to begin instead of a menu.
              child: last == null
                  ? _ContinueCard(
                      label: 'Start here',
                      title: 'Flags of Europe',
                      detail: '20 flags, four options each',
                      continent: 'Europe',
                      onTap: () => context.push(
                        quizLocation(QuizMode.flagChoice, 'Europe'),
                      ),
                    )
                  : _ContinueCard(
                      label: 'Continue',
                      title: last.mode.heading(last.atlas),
                      detail: last.continent ?? (last.atlas == AtlasId.us ? 'All states' : 'All continents'),
                      continent: last.continent,
                      atlas: last.atlas,
                      onTap: () =>
                          context.push(quizLocation(last.mode, last.continent, last.atlas)),
                    ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SectionLabel('Your atlas')),
        const SliverToBoxAdapter(child: KnowledgeAtlas()),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
        const SliverToBoxAdapter(child: SectionLabel('Practice')),
        SliverToBoxAdapter(
          child: ListRow(
            title: 'Maps',
            subtitle: 'Find every country, continent by continent',
            leading: SizedBox(
              width: 36,
              child: Icon(
                Icons.map_rounded,
                size: 24,
                color: Palette.of(context).accent,
              ),
            ),
            onTap: () => context.go('/maps'),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.s)),
        SliverToBoxAdapter(
          child: ListRow(
            title: 'Flags',
            subtitle: 'Multiple choice or typed, by continent',
            leading: SizedBox(
              width: 36,
              child: Icon(
                Icons.flag_rounded,
                size: 24,
                color: Palette.of(context).accent,
              ),
            ),
            onTap: () => context.go('/flags'),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.s)),
        SliverToBoxAdapter(
          child: ListRow(
            title: 'Capitals',
            subtitle: 'Type, pick or find every capital',
            leading: SizedBox(
              width: 36,
              child: Icon(
                Icons.location_city_rounded,
                size: 24,
                color: Palette.of(context).accent,
              ),
            ),
            onTap: () => context.go('/capitals'),
          ),
        ),
        if (scope.us != null) ...[
          const SliverToBoxAdapter(child: SizedBox(height: Space.s)),
          SliverToBoxAdapter(
            child: ListRow(
              title: 'United States',
              subtitle: 'The 50 states: map, flags and capitals',
              leading: SizedBox(
                width: 36,
                child: Icon(Icons.star_rounded, size: 24, color: Palette.of(context).accent),
              ),
              onTap: () => context.push('/us'),
            ),
          ),
        ],
      ],
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({
    required this.label,
    required this.title,
    required this.detail,
    required this.continent,
    this.atlas = AtlasId.world,
    required this.onTap,
  });

  final String label;
  final String title;
  final String detail;
  final String? continent;
  final AtlasId atlas;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Pressable(
      onTap: onTap,
      semanticLabel: '$label: $title',
      child: Container(
        padding: const EdgeInsets.all(Space.xl),
        decoration: BoxDecoration(
          color: p.accent,
          borderRadius: BorderRadius.circular(Radii.panel),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyles.footnote.copyWith(
                      color: p.onAccent.withValues(alpha: 0.75),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    title,
                    style: TextStyles.title2.copyWith(color: p.onAccent),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: TextStyles.callout.copyWith(
                      color: p.onAccent.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.l),
            _RegionInset(continent: continent, atlas: atlas),
          ],
        ),
      ),
    );
  }
}

/// The region being played, as a small inset map on the Continue card.
class _RegionInset extends StatelessWidget {
  const _RegionInset({required this.continent, required this.atlas});

  final String? continent;
  final AtlasId atlas;

  @override
  Widget build(BuildContext context) {
    final atlas = AppScope.of(context).atlas(this.atlas);
    final map = atlas.map;
    final ids = atlas.idsIn(continent);
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.control),
      child: SizedBox(
        width: 136,
        height: 88,
        child: IgnorePointer(
          child: MapView(
            map: map,
            focus: continent == null ? map.worldFrame : map.frame(ids),
            active: ids,
            fills: {for (final id in ids) id: Colors.white},
            interactive: false,
          ),
        ),
      ),
    );
  }
}
