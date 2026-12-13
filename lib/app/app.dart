import 'package:material_ui/material_ui.dart';

import '../core/data/country.dart';
import '../core/data/stats_store.dart';
import '../core/data/world_map.dart';
import 'router.dart';
import 'theme/tokens.dart';

/// App-wide data handed down the tree. Loaded once before the first frame.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.countries,
    required this.groups,
    required this.worldMap,
    required this.stats,
    required super.child,
  });

  final List<Country> countries;

  /// Curated flag groups, plus "Landlocked" from the country data.
  final Map<String, Set<String>> groups;
  final WorldMap worldMap;
  final StatsStore stats;

  ValueNotifier<LastPlayed?> get lastPlayed => stats.lastPlayed;

  /// Countries in a region: null for all, a continent, or a group name.
  List<Country> inRegion(String? region) {
    if (region == null) return countries;
    final group = groups[region];
    return [
      for (final c in countries)
        if (group == null ? c.continent == region : group.contains(c.id)) c,
    ];
  }

  Set<String> idsIn(String? region) => {for (final c in inRegion(region)) c.id};

  static AppScope of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope oldWidget) => countries != oldWidget.countries;
}

class GeoQuizApp extends StatelessWidget {
  GeoQuizApp({
    super.key,
    required this.countries,
    required this.worldMap,
    Map<String, Set<String>> groups = const {},
    StatsStore? stats,
  })  : stats = stats ?? StatsStore(),
        groups = {...groups, 'Landlocked': {for (final c in countries) if (c.landlocked) c.id}};

  final List<Country> countries;
  final Map<String, Set<String>> groups;
  final WorldMap worldMap;
  final StatsStore stats;
  final _router = buildRouter();

  @override
  Widget build(BuildContext context) {
    return AppScope(
      countries: countries,
      groups: groups,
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
