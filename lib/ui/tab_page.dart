import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import 'pixel.dart';
import 'pressable.dart';

/// Scrolling page under a pixel sky: the title sits in the sky, the content
/// below it uses the window's width (up to [maxContentWidth]).
class TabPage extends StatelessWidget {
  const TabPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.atlas,
    required this.slivers,
    this.trailing,
    this.onBack,
    this.loud = false,
    this.header,
    this.maxWidth = maxContentWidth,
  });

  /// Content width cap: [maxContentWidth] for browsing pages, narrower for
  /// pages people read or set (About, Settings, the Daily).
  final double maxWidth;

  /// Beside the title, e.g. a settings button.
  final Widget? trailing;

  /// Shows a back button above the title (pages pushed over the tabs).
  final VoidCallback? onBack;

  final String title;
  final String? subtitle;

  /// Seeds this page's sky, so each page has its own clouds.
  final Offset atlas;
  final List<Widget> slivers;

  /// The game-logo treatment for the title (Home only).
  final bool loud;

  /// Extra content in the sky under the title (Home's HUD).
  final Widget? header;

  static const maxContentWidth = 1160.0;

  /// Horizontal padding for a page [width] wide: (left, right).
  static (double, double) sides(double width, [double max = maxContentWidth]) {
    final side = width >= 600 ? Space.xxl : Space.l;
    final extra = (width - side * 2 - max).clamp(0.0, double.infinity);
    return (side, side + extra);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final (left, right) = sides(constraints.maxWidth, maxWidth);
        final top = MediaQuery.paddingOf(context).top;
        final narrow = constraints.maxWidth < 600;
        return CustomScrollView(
          primary: true,
          slivers: [
            SliverToBoxAdapter(
              child: CustomPaint(
                painter: SkyPainter(p, Object.hash(atlas.dx, atlas.dy), dark: dark),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(left, top + Space.xl, right, Space.xxl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (onBack != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Space.m),
                          child: Pressable(
                            onTap: onBack,
                            semanticLabel: 'Back',
                            pressedScale: 0.9,
                            child: Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: pixelPanel(p, steps: 1),
                              child: PixelIcon(PixelGlyph.back, size: 20, color: p.label),
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: PixelTitle(
                                title,
                                loud: loud,
                                style: (loud && !narrow
                                        ? TextStyles.largeTitle.copyWith(fontSize: 64, height: 1)
                                        : TextStyles.largeTitle)
                                    .copyWith(color: loud ? p.gold : Colors.white),
                              ),
                            ),
                          ),
                          ?trailing,
                        ],
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: Space.s),
                        Text(
                          subtitle!.toUpperCase(),
                          style: TextStyles.legend.copyWith(color: dark ? p.secondaryLabel : p.label, fontSize: 13),
                        ),
                      ],
                      if (header != null) ...[const SizedBox(height: Space.l), header!],
                    ],
                  ),
                ),
              ),
            ),
            for (final s in slivers)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(left, 0, right, 0),
                sliver: s,
              ),
            const SliverToBoxAdapter(child: SizedBox(height: Space.xxxl)),
          ],
        );
      },
    );
  }
}
