import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/motion.dart';
import '../../app/theme/tokens.dart';
import '../maps/map_view.dart';
import '../../ui/list_row.dart';
import '../../ui/pixel.dart';
import '../../ui/pressable.dart';
import '../../quiz/daily.dart';
import '../../ui/tab_page.dart';
import '../../core/data/atlas.dart';
import '../../core/facts.dart';
import '../daily/daily_screen.dart' show DailyCard;
import '../../ui/flag_image.dart';
import '../../quiz/mode_spec.dart';
import '../flags/flags_screen.dart';
import '../stats/knowledge_atlas.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/update/update_check.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final countries = scope.countries;
    final p = Palette.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 980;
    final hasExtras = scope.extras.byId.isNotEmpty;

    Widget row(String title, String subtitle, PixelGlyph icon, VoidCallback onTap) => ListRow(
      title: title,
      subtitle: subtitle,
      leading: SizedBox(width: 32, child: PixelIcon(icon, size: 24, color: p.accent)),
      onTap: onTap,
    );

    final practice = [
      row('Maps', 'Find every country, continent by continent', PixelGlyph.pin, () => context.go('/maps')),
      row('Flags', 'Multiple choice or typed, by continent', PixelGlyph.flag, () => context.go('/flags')),
      row('Capitals', 'Type, pick or find every capital', PixelGlyph.city, () => context.go('/capitals')),
      if (scope.us != null)
        row('United States', 'The 50 states: map, flags and capitals', PixelGlyph.star, () => context.push('/us')),
      if (hasExtras)
        row('Games', 'The Daily and Higher or lower', PixelGlyph.play, () => context.push('/games')),
    ];

    final continueCard = ValueListenableBuilder(
      valueListenable: scope.lastPlayed,
      // First launch: one clear place to begin instead of a menu.
      builder: (context, last, _) => last == null
          ? _ContinueCard(
              label: 'Start here',
              title: 'Flags of Europe',
              detail: '20 flags, four options each',
              continent: 'Europe',
              onTap: () => context.push(quizLocation(quizKey(QuizMode.flagChoice, 'Europe'))),
            )
          : _ContinueCard(
              label: 'Continue',
              title: last.heading,
              detail: last.detail.isEmpty ? 'Beat your best streak' : last.detail,
              continent: last.continent,
              atlas: last.atlas,
              onTap: () => context.push(quizLocation(last)),
            ),
    );

    // Wide: the Daily and the way back in side by side, then the atlas
    // beside the fact, then every quiz in columns. Narrow: one column.
    // Maps measure themselves with LayoutBuilder, so no IntrinsicHeight here.
    Widget pair(Widget a, Widget b, {int flexA = 1, int flexB = 1}) => wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: flexA, child: a),
              const SizedBox(width: Space.xl),
              Expanded(flex: flexB, child: b),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [a, const SizedBox(height: Space.xl), b],
          );

    return TabPage(
      atlas: const Offset(15, 45),
      title: 'Geotopia',
      loud: true,
      trailing: wide
          ? null
          : Pressable(
              onTap: () => context.push('/settings'),
              semanticLabel: 'Settings',
              pressedScale: 0.9,
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: pixelPanel(p, steps: 1),
                child: PixelIcon(PixelGlyph.gear, size: 22, color: p.label),
              ),
            ),
      header: _Hud(countries: countries.length),
      slivers: [
        const SliverToBoxAdapter(child: _UpdateBanner()),
        SliverToBoxAdapter(
          child: hasExtras
              ? pair(const DailyCard(), continueCard, flexA: 3, flexB: 2)
              : continueCard,
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
        SliverToBoxAdapter(
          child: pair(
            const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [SectionLabel('Your atlas'), KnowledgeAtlas()],
            ),
            hasExtras
                ? const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [SectionLabel('Fact of the day'), _FactCard()],
                  )
                : const SizedBox.shrink(),
            flexA: 3,
            flexB: 2,
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
        const SliverToBoxAdapter(child: SectionLabel('Practice')),
        SliverToBoxAdapter(child: TileGrid(children: practice)),
      ],
    );
  }
}

/// The readouts under the title, like a game's HUD.
class _Hud extends StatelessWidget {
  const _Hud({required this.countries});

  final int countries;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: scope.stats,
      builder: (context, _) {
        final streak = scope.stats.dailyStreak(Daily.today);
        final played = scope.stats.dailyHistory.length;
        return Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            _Readout(label: 'Streak', value: '$streak', icon: PixelGlyph.fire, lit: streak > 0),
            _Readout(label: 'Dailies', value: '$played'),
            _Readout(label: 'Countries', value: '$countries'),
          ],
        );
      },
    );
  }
}

class _Readout extends StatelessWidget {
  const _Readout({required this.label, required this.value, this.icon, this.lit = false});

  final String label;
  final String value;
  final PixelGlyph? icon;

  /// Gold: a streak is alive.
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    const navy = Color(0xFF062C68);
    return Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
        decoration: pixelPanel(p, color: navy, frame: Colors.white, steps: 1, width: 2, raised: false),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon case final icon?) ...[
              PixelIcon(icon, size: 14, color: lit ? p.gold : Colors.white70),
              const SizedBox(width: Space.s),
            ],
            Text(label.toUpperCase(), style: TextStyles.legend.copyWith(color: Colors.white, fontSize: 12)),
            const SizedBox(width: Space.s),
            Text(value, style: TextStyles.legend.copyWith(color: p.gold, fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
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
      decoration: pixelPanel(p),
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
                          child: FlagImage(c, height: 32, width: 48),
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
            child: Padding(
              padding: const EdgeInsets.only(top: Space.s, right: Space.s, bottom: Space.s),
              child: PixelButton(
                label: 'Another fact',
                kind: PixelButtonKind.secondary,
                height: 40,
                onTap: () => setState(() => _offset++),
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
        padding: const EdgeInsets.all(Space.l),
        decoration: pixelPanel(p),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RegionInset(continent: continent, atlas: atlas),
            const SizedBox(height: Space.l),
            Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyles.legend.copyWith(color: p.accent),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    title,
                    style: TextStyles.title2.copyWith(color: p.label),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: TextStyles.callout.copyWith(color: p.secondaryLabel),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.l),
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: pixelPanel(p, color: p.accent, steps: 1),
              child: PixelIcon(PixelGlyph.play, size: 20, color: p.onAccent),
            ),
          ],
        ),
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
    return PixelFrame(
      raised: false,
      child: SizedBox(
        height: 132,
        child: IgnorePointer(
          child: MapView(
            map: map,
            focus: continent == null ? map.worldFrame : map.frame(ids),
            active: ids,
            fills: {for (final id in ids) id: Palette.of(context).gold},
            interactive: false,
          ),
        ),
      ),
    );
  }
}


/// On Mac and Windows, when a newer release is out: where to get it.
class _UpdateBanner extends StatefulWidget {
  const _UpdateBanner();

  @override
  State<_UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<_UpdateBanner> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return ValueListenableBuilder(
      valueListenable: newerRelease,
      builder: (context, version, _) {
        if (version == null || _dismissed) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: Space.xl),
          child: Container(
            padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.s, Space.m),
            decoration: pixelPanel(p),
            child: Row(
              children: [
                PixelIcon(PixelGlyph.down, size: 22, color: p.accent),
                const SizedBox(width: Space.l),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Geotopia $version is out', style: TextStyles.bodyStrong.copyWith(color: p.label)),
                      Text(
                        'Download it and replace this copy. Your progress stays.',
                        style: TextStyles.callout.copyWith(color: p.secondaryLabel),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.m),
                PixelButton(
                  label: 'Download',
                  height: 40,
                  onTap: () => launchUrl(Uri.parse(releasesUrl), mode: LaunchMode.externalApplication),
                ),
                Pressable(
                  onTap: () => setState(() => _dismissed = true),
                  semanticLabel: 'Not now',
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(child: PixelIcon(PixelGlyph.cross, size: 14, color: p.secondaryLabel)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
