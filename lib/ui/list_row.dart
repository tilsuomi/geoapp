import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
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
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(Radii.row)),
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
            Icon(Icons.chevron_right_rounded, size: 22, color: p.tertiaryLabel),
          ],
        ),
      ),
    );
  }
}

/// Small uppercase-free section label above a group.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: Space.xs, bottom: Space.s),
        child: Text(text, style: TextStyles.footnote.copyWith(color: Palette.of(context).secondaryLabel, fontWeight: FontWeight.w600)),
      );
}
