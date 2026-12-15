import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/motion.dart';
import '../../app/theme/tokens.dart';
import '../maps/map_view.dart';
import '../../ui/list_row.dart';
import '../../ui/pressable.dart';
import '../../ui/tab_page.dart';
import '../../core/data/atlas.dart';
import '../../core/facts.dart';
import '../daily/daily_screen.dart' show DailyCard;
import '../../ui/flag_image.dart';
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
      title: 'Geotopia',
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
                        quizLocation(quizKey(QuizMode.flagChoice, 'Europe')),
                      ),
                    )
                  : _ContinueCard(
                      label: 'Continue',
                      title: last.heading,
                      detail: last.detail.isEmpty
                          ? 'Beat your best streak'
                          : last.detail,
                      continent: last.continent,
                      atlas: last.atlas,
                      onTap: () => context.push(quizLocation(last)),
                    ),
            ),
          ),
        ),
        if (scope.extras.byId.isNotEmpty) ...[
          const SliverToBoxAdapter(child: DailyCard()),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
          const SliverToBoxAdapter(child: SectionLabel('Fact of the day')),
          const SliverToBoxAdapter(child: _FactCard()),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
        ],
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
                child: Icon(
                  Icons.star_rounded,
                  size: 24,
                  color: Palette.of(context).accent,
                ),
              ),
              onTap: () => context.push('/us'),
            ),
          ),
        ],
        if (scope.extras.byId.isNotEmpty) ...[
          const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
          const SliverToBoxAdapter(child: SectionLabel('Games')),
          SliverList.separated(
            itemCount: _games.length,
            separatorBuilder: (_, _) => const SizedBox(height: Space.s),
            itemBuilder: (context, i) {
              final mode = _games[i];
              return ListRow(
                title: mode.title,
                subtitle: mode.subtitle,
                leading: SizedBox(
                  width: 36,
                  child: Icon(
                    switch (mode) {
                      QuizMode.higherPopulation => Icons.groups_rounded,
                      QuizMode.higherArea => Icons.straighten_rounded,
                      _ => Icons.shuffle_rounded,
                    },
                    size: 24,
                    color: Palette.of(context).accent,
                  ),
                ),
                onTap: () => context.push(quizLocation(quizKey(mode, null))),
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Today's fact, the same on every device; "Another fact" steps through
/// the rest.
class _FactCard extends StatefulWidget {
  const _FactCard();

  @override
  State<_FactCard> createState() => _FactCardState();
}

class _FactCardState extends State<_FactCard> {
  List<Fact>? _facts;
  int _offset = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final countries = AppScope.of(context).countries;
    loadFacts(countries).then((facts) {
      if (mounted) setState(() => _facts = facts);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final p = Palette.of(context);
    final facts = _facts;
    if (facts == null || facts.isEmpty) return const SizedBox.shrink();
    final fact = factFor(facts, DateTime.now(), _offset);
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.s, Space.s),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(Radii.panel),
        border: Border.all(color: p.separator, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSwitcher(
            duration: Timing.fade,
            child: Row(
              key: ValueKey(fact.text),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    for (final id in fact.ids.take(2))
                      if (scope.place(id) case final c?)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Space.s),
                          child: FlagImage(c, height: 32, width: 48, radius: 3),
                        ),
                  ],
                ),
                const SizedBox(width: Space.l),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: Space.s),
                    child: Text(
                      fact.text,
                      style: TextStyles.body.copyWith(color: p.label),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Pressable(
              onTap: () => setState(() => _offset++),
              semanticLabel: 'Another fact',
              child: Padding(
                padding: const EdgeInsets.all(Space.s),
                child: Text(
                  'Another fact',
                  style: TextStyles.callout.copyWith(
                    color: p.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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

/// The Daily has its own card at the top of Home.
final _games = [for (final m in QuizMode.of(QuizTab.games)) if (m != QuizMode.daily) m];
