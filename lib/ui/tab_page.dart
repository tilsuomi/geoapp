import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';

/// Scrolling page with a large title, content capped at a readable width and
/// kept left-aligned on wide windows.
class TabPage extends StatelessWidget {
  const TabPage({super.key, required this.title, this.subtitle, required this.slivers});

  final String title;
  final String? subtitle;
  final List<Widget> slivers;

  static const maxContentWidth = 720.0;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return SafeArea(
      bottom: false,
      child: LayoutBuilder(builder: (context, constraints) {
        final width = constraints.maxWidth;
        final side = width >= 600 ? Space.xxl : Space.l;
        final extra = (width - side * 2 - maxContentWidth).clamp(0.0, double.infinity);
        return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, Space.xxl, side + extra, Space.xl),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyles.largeTitle.copyWith(color: p.label)),
                  if (subtitle != null) ...[
                    const SizedBox(height: Space.xs),
                    Text(subtitle!, style: TextStyles.callout.copyWith(color: p.secondaryLabel)),
                  ],
                ],
              ),
            ),
          ),
          for (final s in slivers) SliverPadding(padding: EdgeInsets.fromLTRB(side, 0, side + extra, 0), sliver: s),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xxxl)),
        ],
        );
      }),
    );
  }
}
