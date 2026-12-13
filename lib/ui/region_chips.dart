import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import '../core/data/country.dart';
import 'pressable.dart';

/// "All" plus one chip per continent (or per [options]). [selected] null
/// means all; with [allLabel] null there is no "All" chip.
class RegionChips extends StatelessWidget {
  const RegionChips({
    super.key,
    required this.selected,
    required this.onSelect,
    this.allLabel = 'All',
    this.options = Country.continents,
  });

  final String? selected;
  final ValueChanged<String?> onSelect;
  final String? allLabel;
  final List<String> options;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final c in [if (allLabel != null) null, ...options])
            Padding(
              padding: const EdgeInsets.only(right: Space.s),
              child: _Chip(label: c ?? allLabel!, selected: c == selected, onTap: () => onSelect(c)),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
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
        child: Text(
          label,
          style: TextStyles.callout.copyWith(
            color: selected ? p.onAccent : p.label,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
