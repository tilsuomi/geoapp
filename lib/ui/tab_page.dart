import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import 'atlas_background.dart';
import 'pressable.dart';

/// Scrolling page with a large title, content capped at a readable width and
/// kept left-aligned on wide windows.
class TabPage extends StatelessWidget {
  const TabPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.atlas,
    required this.slivers,
    this.trailing,
    this.onBack,
  });

  /// Beside the title, e.g. a settings button.
  final Widget? trailing;

  /// Shows a back button above the title (pages pushed over the tabs).
  final VoidCallback? onBack;

  final String title;
  final String? subtitle;

  /// Where the atlas plate behind the page is centred: (longitude, latitude).
  final Offset atlas;
  final List<Widget> slivers;

  static const maxContentWidth = 720.0;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Stack(
      children: [
        Positioned.fill(child: AtlasBackground(focus: atlas)),
        SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final side = width >= 600 ? Space.xxl : Space.l;
              final extra = (width - side * 2 - maxContentWidth).clamp(
                0.0,
                double.infinity,
              );
              return CustomScrollView(
                primary: true,
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      side,
                      Space.xxl,
                      side + extra,
                      Space.xl,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (onBack != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: Space.s),
                              child: Pressable(
                                onTap: onBack,
                                semanticLabel: 'Back',
                                pressedScale: 0.9,
                                child: Icon(Icons.arrow_back_rounded, size: 24, color: p.accent),
                              ),
                            ),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: TextStyles.largeTitle.copyWith(color: p.label),
                                ),
                              ),
                              ?trailing,
                            ],
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: Space.xs),
                            Text(
                              subtitle!,
                              style: TextStyles.callout.copyWith(
                                color: p.secondaryLabel,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  for (final s in slivers)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(side, 0, side + extra, 0),
                      sliver: s,
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: Space.xxxl)),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
