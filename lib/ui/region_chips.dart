import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import '../core/data/country.dart';
import 'pressable.dart';

/// "All" plus one chip per continent (or per [options]). [selected] null
/// means all; with [allLabel] null there is no "All" chip. [more] adds one
/// last chip that opens a menu of further regions (flag groups), so a long
/// list never becomes a wall of chips.
class RegionChips extends StatelessWidget {
  const RegionChips({
    super.key,
    required this.selected,
    required this.onSelect,
    this.allLabel = 'All',
    this.options = Country.continents,
    this.more = const {},
    this.moreLabel = 'Groups',
  });

  /// Menu regions with their country counts.
  final Map<String, int> more;
  final String moreLabel;

  final String? selected;
  final ValueChanged<String?> onSelect;
  final String? allLabel;
  final List<String> options;

  @override
  Widget build(BuildContext context) {
    // Wraps rather than scrolling sideways: a sideways row drew chips past
    // the page edge where they could not be tapped, and mice cannot swipe it.
    return Wrap(
      spacing: Space.s,
      runSpacing: Space.s,
      children: [
        for (final c in [if (allLabel != null) null, ...options])
          _Chip(label: c ?? allLabel!, selected: c == selected, onTap: () => onSelect(c)),
        if (more.isNotEmpty)
          Builder(
            builder: (context) {
              final picked = more.containsKey(selected);
              return _Chip(
                label: picked ? selected! : moreLabel,
                selected: picked,
                menu: true,
                onTap: () => _openMenu(context),
              );
            },
          ),
      ],
    );
  }

  Future<void> _openMenu(BuildContext chip) async {
    final p = Palette.of(chip);
    final box = chip.findRenderObject()! as RenderBox;
    final overlay = Overlay.of(chip).context.findRenderObject()! as RenderBox;
    final rect = Rect.fromPoints(
      box.localToGlobal(box.size.bottomLeft(Offset.zero), ancestor: overlay),
      box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay),
    );
    final choice = await showMenu<String>(
      context: chip,
      position: RelativeRect.fromRect(rect.shift(const Offset(0, Space.xs)), Offset.zero & overlay.size),
      color: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control), side: BorderSide(color: p.separator, width: 0.5)),
      items: [
        for (final e in more.entries)
          PopupMenuItem(
            value: e.key,
            child: Row(
              children: [
                SizedBox(width: 24, child: e.key == selected ? Icon(Icons.check_rounded, size: 18, color: p.accent) : null),
                Expanded(child: Text(e.key, style: TextStyles.body.copyWith(color: p.label))),
                const SizedBox(width: Space.l),
                Text('${e.value}', style: TextStyles.numeric.copyWith(color: p.tertiaryLabel, fontSize: 13)),
              ],
            ),
          ),
      ],
    );
    // Picking the selected group again clears it.
    if (choice != null) onSelect(choice == selected ? null : choice);
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap, this.menu = false});

  final String label;
  final bool selected;

  /// Opens a menu: shows a disclosure arrow.
  final bool menu;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      pressedScale: 0.94,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
        decoration: BoxDecoration(
          color: selected ? p.accent : p.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? p.accent : p.separator, width: 0.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyles.callout.copyWith(
                color: selected ? p.onAccent : p.label,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            if (menu) ...[
              const SizedBox(width: 2),
              Icon(Icons.expand_more_rounded, size: 18, color: selected ? p.onAccent : p.secondaryLabel),
            ],
          ],
        ),
      ),
    );
  }
}
