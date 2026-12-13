import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/pressable.dart';
import 'theme/tokens.dart';

typedef _Destination = ({String label, IconData icon, IconData selectedIcon});

const _destinations = <_Destination>[
  (label: 'Home', icon: Icons.home_outlined, selectedIcon: Icons.home_rounded),
  (label: 'Maps', icon: Icons.map_outlined, selectedIcon: Icons.map_rounded),
  (label: 'Flags', icon: Icons.flag_outlined, selectedIcon: Icons.flag_rounded),
  (label: 'Capitals', icon: Icons.location_city_outlined, selectedIcon: Icons.location_city_rounded),
  (label: 'Stats', icon: Icons.bar_chart_outlined, selectedIcon: Icons.bar_chart_rounded),
];

/// Bottom tab bar on narrow windows (phones), sidebar on wide ones (Mac, Windows, iPad).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const sidebarBreakpoint = 720.0;

  void _select(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final wide = MediaQuery.sizeOf(context).width >= sidebarBreakpoint;
    final hairline = BorderSide(color: p.separator, width: 0.5);

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 232,
              decoration: BoxDecoration(color: p.surface, border: Border(right: hairline)),
              child: SafeArea(
                right: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Space.m, Space.xxl, Space.m, Space.m),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, d) in _destinations.indexed)
                        _SidebarItem(destination: d, selected: i == shell.currentIndex, onTap: () => _select(i)),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(child: shell),
          ],
        ),
      );
    }

    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(color: p.surface, border: Border(top: hairline)),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 52,
            child: Row(
              children: [
                for (final (i, d) in _destinations.indexed)
                  Expanded(child: _TabItem(destination: d, selected: i == shell.currentIndex, onTap: () => _select(i))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.destination, required this.selected, required this.onTap});

  final _Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final color = selected ? p.accent : p.tertiaryLabel;
    return Pressable(
      onTap: onTap,
      semanticLabel: destination.label,
      pressedScale: 0.92,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(selected ? destination.selectedIcon : destination.icon, size: 24, color: color),
          const SizedBox(height: 2),
          Text(destination.label, style: TextStyles.footnote.copyWith(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({required this.destination, required this.selected, required this.onTap});

  final _Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Pressable(
      onTap: onTap,
      semanticLabel: destination.label,
      pressedScale: 0.98,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s + 1),
        decoration: BoxDecoration(
          color: selected ? p.surfacePressed : Colors.transparent,
          borderRadius: BorderRadius.circular(Radii.control),
        ),
        child: Row(
          children: [
            Icon(selected ? destination.selectedIcon : destination.icon, size: 20, color: selected ? p.accent : p.secondaryLabel),
            const SizedBox(width: Space.m),
            Text(destination.label, style: TextStyles.callout.copyWith(color: p.label, fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}
