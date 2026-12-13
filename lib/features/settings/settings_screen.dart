import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/theme/tokens.dart';
import '../../ui/list_row.dart';
import '../../ui/pressable.dart';
import '../../ui/tab_page.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    return Scaffold(
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => TabPage(
          title: 'Settings',
          atlas: const Offset(-20, 60),
          onBack: () => context.pop(),
          slivers: [
            const SliverToBoxAdapter(child: SectionLabel('Appearance')),
            SliverToBoxAdapter(
              child: _Segmented<ThemeMode>(
                value: settings.theme,
                options: const {
                  ThemeMode.system: 'System',
                  ThemeMode.light: 'Light',
                  ThemeMode.dark: 'Dark',
                },
                onChanged: (m) => settings.theme = m,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: Space.s)),
            SliverToBoxAdapter(
              child: _SwitchRow(
                title: 'Reduce motion',
                subtitle: 'Fade instead of sliding and spreading. Also follows the system setting.',
                value: settings.reduceMotion,
                onChanged: (v) => settings.reduceMotion = v,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
            const SliverToBoxAdapter(child: SectionLabel('Countries')),
            SliverToBoxAdapter(
              child: _SwitchRow(
                title: 'UN member states only',
                subtitle:
                    'Leaves out Kosovo, Taiwan, Palestine and Vatican City.',
                value: settings.unMembersOnly,
                onChanged: (v) => settings.unMembersOnly = v,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    // The whole row toggles, not only the switch.
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            Space.l,
            Space.m,
            Space.m,
            Space.m,
          ),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(Radii.row),
            border: Border.all(color: p.separator, width: 0.5),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyles.bodyStrong.copyWith(color: p.label),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyles.footnote.copyWith(
                        color: p.secondaryLabel,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.m),
              Switch.adaptive(
                value: value,
                onChanged: onChanged,
                activeTrackColor: p.accent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Segmented control: one pill slides to the chosen option.
class _Segmented<T> extends StatelessWidget {
  const _Segmented({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final keys = options.keys.toList();
    final index = keys.indexOf(value);
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.surfacePressed,
        borderRadius: BorderRadius.circular(Radii.control),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth / keys.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: index * w,
                width: w,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(Radii.control - 3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final k in keys)
                    Expanded(
                      child: Pressable(
                        onTap: () => onChanged(k),
                        semanticLabel: options[k]!,
                        pressedScale: 0.96,
                        child: Center(
                          child: Text(
                            options[k]!,
                            style: TextStyles.callout.copyWith(
                              color: p.label,
                              fontWeight: k == value
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
