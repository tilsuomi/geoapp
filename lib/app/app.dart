import 'package:material_ui/material_ui.dart';

import '../core/data/country.dart';
import '../core/data/world_map.dart';
import '../quiz/mode_spec.dart';
import 'router.dart';
import 'theme/tokens.dart';

/// The last quiz started, for Home's "Continue" card.
typedef LastPlayed = ({QuizMode mode, String? continent});

/// App-wide data handed down the tree. Loaded once before the first frame.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.countries, required this.worldMap, required this.lastPlayed, required super.child});

  final List<Country> countries;
  final WorldMap worldMap;
  final ValueNotifier<LastPlayed?> lastPlayed;

  static AppScope of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope oldWidget) => countries != oldWidget.countries;
}

class GeoQuizApp extends StatelessWidget {
  GeoQuizApp({super.key, required this.countries, required this.worldMap});

  final List<Country> countries;
  final WorldMap worldMap;
  final _router = buildRouter();
  // shortcut: in memory only, persist with the stats store in Phase 5.
  final _lastPlayed = ValueNotifier<LastPlayed?>(null);

  @override
  Widget build(BuildContext context) {
    return AppScope(
      countries: countries,
      worldMap: worldMap,
      lastPlayed: _lastPlayed,
      child: MaterialApp.router(
        title: 'Geography',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        routerConfig: _router,
      ),
    );
  }
}
