import 'package:material_ui/material_ui.dart';

import '../core/data/country.dart';
import '../core/data/stats_store.dart';
import '../core/data/world_map.dart';
import 'router.dart';
import 'theme/tokens.dart';

/// App-wide data handed down the tree. Loaded once before the first frame.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.countries, required this.worldMap, required this.stats, required super.child});

  final List<Country> countries;
  final WorldMap worldMap;
  final StatsStore stats;

  ValueNotifier<LastPlayed?> get lastPlayed => stats.lastPlayed;

  static AppScope of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope oldWidget) => countries != oldWidget.countries;
}

class GeoQuizApp extends StatelessWidget {
  GeoQuizApp({super.key, required this.countries, required this.worldMap, StatsStore? stats})
      : stats = stats ?? StatsStore();

  final List<Country> countries;
  final WorldMap worldMap;
  final StatsStore stats;
  final _router = buildRouter();

  @override
  Widget build(BuildContext context) {
    return AppScope(
      countries: countries,
      worldMap: worldMap,
      stats: stats,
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
