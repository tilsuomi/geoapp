import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../quiz/mode_spec.dart';
import '../../ui/list_row.dart';
import '../../ui/pixel.dart';
import '../../ui/tab_page.dart';
import '../daily/daily_screen.dart' show DailyCard;
import '../flags/flags_screen.dart' show quizLocation;

/// Every game in one place: today's Daily, then the streak games.
class GamesScreen extends StatelessWidget {
  const GamesScreen({super.key});

  /// The games after the Daily, which has its own card.
  static final modes = [for (final m in QuizMode.of(QuizTab.games)) if (m != QuizMode.daily) m];

  static PixelGlyph glyph(QuizMode mode) => switch (mode) {
    QuizMode.higherPopulation => PixelGlyph.people,
    QuizMode.higherArea => PixelGlyph.ruler,
    _ => PixelGlyph.play,
  };

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      body: TabPage(
        atlas: const Offset(100, 20),
        title: 'Games',
        maxWidth: 760,
        onBack: () => context.pop(),
        slivers: [
          const SliverToBoxAdapter(child: SectionLabel('Daily')),
          const SliverToBoxAdapter(child: DailyCard()),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
          const SliverToBoxAdapter(child: SectionLabel('Higher or lower')),
          SliverToBoxAdapter(
            child: TileGrid(
              children: [
                for (final mode in modes)
                  ListRow(
                    title: mode.title,
                    subtitle: mode.subtitle,
                    leading: SizedBox(width: 32, child: PixelIcon(glyph(mode), size: 24, color: p.accent)),
                    onTap: () => context.push(quizLocation(quizKey(mode, null))),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
