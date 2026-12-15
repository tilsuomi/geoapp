import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../ui/pixel.dart';
import '../../app/theme/tokens.dart';
import '../../ui/confirm_dialog.dart';
import '../../ui/list_row.dart';
import '../../ui/segmented.dart';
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
          maxWidth: 760,
          atlas: const Offset(-20, 60),
          onBack: () => context.pop(),
          slivers: [
            const SliverToBoxAdapter(child: SectionLabel('Appearance')),
            SliverToBoxAdapter(
              child: Segmented<ThemeMode>(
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
            const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
            const SliverToBoxAdapter(child: SectionLabel('Your data')),
            SliverToBoxAdapter(
              child: ListRow(
                title: 'Erase all progress',
                subtitle: 'Results, best scores, streaks and the Daily, on this device',
                onTap: () async {
                  final stats = AppScope.of(context).stats;
                  final ok = await confirm(
                    context,
                    title: 'Erase all progress?',
                    message:
                        'Every quiz result, best score and Daily streak on this device is deleted. '
                        'Settings stay. This cannot be undone.',
                    action: 'Erase',
                  );
                  if (ok) stats.reset();
                },
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: Space.s)),
            SliverToBoxAdapter(
              child: ListRow(
                title: 'About Geotopia',
                subtitle: 'Privacy, sources, credits and licences',
                onTap: () => context.push('/about'),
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
          decoration: pixelPanel(p),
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
              PixelSwitch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

/// Segmented control: one pill slides to the chosen option.
