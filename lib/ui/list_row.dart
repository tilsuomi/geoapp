import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import 'pixel.dart';
import 'pressable.dart';

/// One row in a grouped list: title, secondary line, trailing chevron.
class ListRow extends StatelessWidget {
  const ListRow({super.key, required this.title, this.subtitle, this.leading, this.onTap});

  final String title;
  final String? subtitle;
  final Widget? leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Pressable(
      onTap: onTap,
      semanticLabel: title,
      pressedScale: 0.985,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.m + 2),
        decoration: pixelPanel(p),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: Space.m)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyles.bodyStrong.copyWith(color: p.label)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: TextStyles.footnote.copyWith(color: p.secondaryLabel)),
                  ],
                ],
              ),
            ),
            PixelIcon(PixelGlyph.chevron, size: 18, color: p.label),
          ],
        ),
      ),
    );
  }
}

/// Group label in tracked capitals, like an atlas legend.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Space.m),
        child: Semantics(
          header: true,
          child: Text(text.toUpperCase(), style: TextStyles.legend.copyWith(color: Palette.of(context).label, fontSize: 13)),
        ),
      );
}

/// Tiles side by side on wide windows, one per row on narrow ones; tiles in
/// a row share the tallest one's height. Keeps wide windows full.
class TileGrid extends StatelessWidget {
  const TileGrid({super.key, required this.children, this.minTileWidth = 320, this.maxColumns = 3, this.gap = Space.m});

  final List<Widget> children;
  final double minTileWidth;
  final int maxColumns;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final columns = ((c.maxWidth + gap) / (minTileWidth + gap)).floor().clamp(1, maxColumns);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i += columns) ...[
            if (i > 0) SizedBox(height: gap + Px.lift),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = i; j < i + columns; j++) ...[
                    if (j > i) SizedBox(width: gap),
                    Expanded(child: j < children.length ? children[j] : const SizedBox.shrink()),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}
