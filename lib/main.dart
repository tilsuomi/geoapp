import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/theme/tokens.dart';
import 'core/data/country.dart';
import 'core/data/extras.dart';
import 'features/about/about_screen.dart';
import 'core/data/settings.dart';
import 'core/data/stats_store.dart';
import 'core/data/world_map.dart';
import 'core/update/update_check.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicence();
  await _start();
}

Future<void> _start() async {
  try {
    final (countries, groups, worldMap, states, usMap, extras, outlines, stats, settings) = await (
      Country.loadAll(),
      Country.loadGroups(),
      WorldMap.load(),
      Country.loadStates(),
      WorldMap.loadUs(),
      Extras.load(),
      WorldMap.loadOutlines(),
      StatsStore.load(),
      AppSettings.load(),
    ).wait;
    runApp(
      GeoQuizApp(
        countries: countries,
        groups: groups,
        worldMap: worldMap,
        states: states,
        usMap: usMap,
        extras: extras,
        outlines: outlines,
        stats: stats,
        settings: settings,
      ),
    );
    checkForUpdate(appVersion);
  } on Object catch (e) {
    // Bundled data failed to load: say so plainly instead of a blank window.
    debugPrint('startup failed: $e');
    runApp(StartupError(onRetry: _start));
  }
}

class StartupError extends StatelessWidget {
  const StartupError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: Builder(
        builder: (context) {
          final p = Palette.of(context);
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(Space.xxl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('The atlas did not open', style: TextStyles.title.copyWith(color: p.label)),
                    const SizedBox(height: Space.s),
                    Text(
                      'The country data could not be read. Try again, or reinstall the app if this keeps happening.',
                      textAlign: TextAlign.center,
                      style: TextStyles.body.copyWith(color: p.secondaryLabel),
                    ),
                    const SizedBox(height: Space.xl),
                    TextButton(
                      onPressed: onRetry,
                      child: Text('Try again', style: TextStyles.bodyStrong.copyWith(color: p.accent)),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
