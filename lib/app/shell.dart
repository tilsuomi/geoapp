import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/pixel.dart';
import '../ui/pressable.dart';
import 'app.dart';
import 'theme/motion.dart';
import 'theme/tokens.dart';

typedef _Destination = ({String label, PixelGlyph icon});

const _destinations = <_Destination>[
  (label: 'Home', icon: PixelGlyph.home),
  (label: 'Maps', icon: PixelGlyph.pin),
  (label: 'Flags', icon: PixelGlyph.flag),
  (label: 'Capitals', icon: PixelGlyph.city),
  (label: 'Stats', icon: PixelGlyph.stats),
];

/// Bottom tab bar on narrow windows (phones), sidebar on wide ones (Mac, Windows, iPad).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const sidebarBreakpoint = 720.0;

  void _select(int i) {
    // Tapping the tab you are on scrolls it back to the top.
    final scroll = tabScrollControllers[i];
    if (i == shell.currentIndex && scroll.hasClients) {
      scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
    shell.goBranch(i, initialLocation: i == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    // Cmd+1 to Cmd+5 (Ctrl on Windows) switch tabs, like a Mac app's windows.
    return CallbackShortcuts(
      bindings: {
        for (final (i, _) in _destinations.indexed) ...{
          SingleActivator(
            LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i),
            meta: true,
          ): () =>
              _select(i),
          SingleActivator(
            LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i),
            control: true,
          ): () =>
              _select(i),
        },
      },
      child: Focus(autofocus: true, child: _layout(context)),
    );
  }

  Widget _layout(BuildContext context) {
    final p = Palette.of(context);
    final wide = MediaQuery.sizeOf(context).width >= sidebarBreakpoint;
    final rule = BorderSide(color: p.frame, width: Px.frame);

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 232,
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(right: rule),
              ),
              child: SafeArea(
                right: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.m,
                    Space.xl,
                    Space.m,
                    Space.m,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Brand(),
                      const SizedBox(height: Space.xl),
                      SizedBox(
                        height: _destinations.length * _SidebarItem.height,
                        child: Stack(
                          children: [
                            // One pill slides between items instead of each item lighting up.
                            AnimatedPositioned(
                              duration: const Duration(milliseconds: 420),
                              curve: reduceMotion(context)
                                  ? Curves.easeOut
                                  : SpringCurve(
                                      AppSprings.snappy,
                                      const Duration(milliseconds: 420),
                                    ),
                              top: shell.currentIndex * _SidebarItem.height,
                              left: 0,
                              right: 0,
                              height: _SidebarItem.height,
                              child: DecoratedBox(
                                decoration: pixelPanel(p, color: p.accent, raised: false, steps: 1, width: 0),
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final (i, d) in _destinations.indexed)
                                  _SidebarItem(
                                    key: ValueKey('nav ${d.label}'),
                                    destination: d,
                                    selected: i == shell.currentIndex,
                                    onTap: () => _select(i),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Space.l),
                      if (AppScope.of(context).extras.byId.isNotEmpty)
                        _SidebarItem(
                          key: const ValueKey('nav Games'),
                          destination: (label: 'Games', icon: PixelGlyph.play),
                          selected: false,
                          onTap: () => context.push('/games'),
                        ),
                      if (AppScope.of(context).us != null)
                        _SidebarItem(
                          key: const ValueKey('nav United States'),
                          destination: (label: 'United States', icon: PixelGlyph.star),
                          selected: false,
                          onTap: () => context.push('/us'),
                        ),
                      const Spacer(),
                      _SidebarItem(
                        key: const ValueKey('nav Settings'),
                        destination: (label: 'Settings', icon: PixelGlyph.gear),
                        selected: false,
                        onTap: () => context.push('/settings'),
                      ),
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
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(top: rule),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 56,
            child: Row(
              children: [
                for (final (i, d) in _destinations.indexed)
                  Expanded(
                    child: _TabItem(
                      key: ValueKey('nav ${d.label}'),
                      destination: d,
                      selected: i == shell.currentIndex,
                      onTap: () => _select(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    super.key,
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final color = selected ? p.accent : p.secondaryLabel;
    return Pressable(
      onTap: onTap,
      semanticLabel: destination.label,
      pressedScale: 0.92,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PixelIcon(destination.icon, size: 22, color: color),
          const SizedBox(height: 4),
          Text(
            destination.label.toUpperCase(),
            style: TextStyles.legend.copyWith(fontSize: 10, height: 1, letterSpacing: 0.6, color: color),
          ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    super.key,
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _Destination destination;
  final bool selected;
  final VoidCallback onTap;

  static const height = 44.0;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Pressable(
      onTap: onTap,
      semanticLabel: destination.label,
      pressedScale: 0.98,
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: Space.m),
        color: Colors.transparent,
        child: Row(
          children: [
            PixelIcon(destination.icon, size: 20, color: selected ? p.onAccent : p.label),
            const SizedBox(width: Space.m),
            Expanded(
              child: Text(
                destination.label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.legend.copyWith(
                  fontSize: 13,
                  color: selected ? p.onAccent : p.label,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The logo and wordmark at the top of the sidebar.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Semantics(
      label: 'Geotopia',
      excludeSemantics: true,
      child: Row(
        children: [
          const SizedBox(width: Space.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset('assets/brand/mark.png', width: 36, height: 36, filterQuality: FilterQuality.medium),
          ),
          const SizedBox(width: Space.m),
          Flexible(
            child: Text('Geotopia', maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: TextStyles.title2.copyWith(color: p.label)),
          ),
        ],
      ),
    );
  }
}

/// One per tab, for scroll-to-top on reselect. The tab pages use it as their
/// primary scroll controller.
final tabScrollControllers = List.generate(
  _destinations.length,
  (_) => ScrollController(),
);

/// Branch container: keeps every tab alive, fades the newly selected one in.
/// Opacity only, short; a tab switch should feel instant, not travel.
class TabFade extends StatefulWidget {
  const TabFade({super.key, required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<TabFade> createState() => _TabFadeState();
}

class _TabFadeState extends State<TabFade> with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: 1,
  );

  @override
  void didUpdateWidget(TabFade old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) _fade.forward(from: 0);
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _fade, curve: Curves.easeOut);
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final (i, child) in widget.children.indexed)
          Offstage(
            offstage: i != widget.index,
            child: TickerMode(
              enabled: i == widget.index,
              // Same wrapper for every branch so switching never rebuilds a tab's state.
              child: FadeTransition(
                opacity: i == widget.index ? curved : kAlwaysCompleteAnimation,
                child: PrimaryScrollController(
                  controller: tabScrollControllers[i],
                  child: child,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
