import 'package:material_ui/material_ui.dart';

import '../core/data/atlas.dart';
import '../core/data/country.dart';
import '../core/data/extras.dart';
import '../core/data/leaderboard.dart';
import '../core/data/settings.dart';
import '../core/data/stats_store.dart';
import '../core/data/world_map.dart';
import '../quiz/mode_spec.dart';
import 'router.dart';
import 'theme/tokens.dart';

/// App-wide data handed down the tree. Loaded once before the first frame.
class AppScope extends InheritedWidget {
  AppScope({
    super.key,
    required this.countries,
    required this.groups,
    required this.worldMap,
    required this.stats,
    required this.settings,
    this.states = const [],
    this.usMap,
    this.extras = Extras.empty,
    this.outlines,
    required this.leaderboard,
    required super.child,
  }) : _unMembersOnly = settings.unMembersOnly {
    final unOnly = _unMembersOnly;
    world = Atlas(
      id: AtlasId.world,
      places: countries,
      map: worldMap,
      regions: Country.continents,
      noun: 'country',
      plural: 'countries',
      groups: groups,
      keep: unOnly ? (c) => c.status == 'member' : null,
    );
    final usMap = this.usMap;
    us = usMap == null || states.isEmpty
        ? null
        : Atlas(id: AtlasId.us, places: states, map: usMap, regions: Atlas.usRegions, noun: 'state', plural: 'states');
  }

  final List<Country> countries;

  /// The 50 US states and their map; empty and null when not loaded (tests).
  final List<Country> states;
  final WorldMap? usMap;

  /// Population, area, neighbours and flag fame per place.
  final Extras extras;

  /// True-shape outlines for the shape quizzes; null when not loaded (tests).
  final WorldMap? outlines;

  /// Best runs per quiz variant; on this device until accounts arrive.
  final Leaderboard leaderboard;

  late final Atlas world;

  /// Null when the US data is not loaded; the United States entry hides.
  late final Atlas? us;

  Atlas atlas(AtlasId id) => switch (id) {
    AtlasId.world => world,
    AtlasId.us => us!,
  };

  /// [mode] in [region] with the player's current difficulty and borders
  /// settings, for the tabs' quiz rows.
  QuizKey quiz(QuizMode mode, String? region, [AtlasId atlas = AtlasId.world]) =>
      quizKey(mode, region, atlas: atlas, difficulty: settings.difficulty, borders: settings.borders);

  /// Every place in either atlas by id; ids never collide (alpha-3 vs postal codes).
  Country? place(String id) => world.byId[id] ?? us?.byId[id];

  /// Curated flag groups, plus "Landlocked" from the country data.
  final Map<String, Set<String>> groups;
  final WorldMap worldMap;
  final StatsStore stats;
  final AppSettings settings;

  // Snapshot, so changing the setting rebuilds every screen that filters.
  final bool _unMembersOnly;

  ValueNotifier<LastPlayed?> get lastPlayed => stats.lastPlayed;

  /// Countries in a region: null for all, a continent, or a group name.
  List<Country> inRegion(String? region) => world.inRegion(region);

  Set<String> idsIn(String? region) => world.idsIn(region);

  static AppScope of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      countries != oldWidget.countries || _unMembersOnly != oldWidget._unMembersOnly;
}

class GeoQuizApp extends StatelessWidget {
  GeoQuizApp({
    super.key,
    required this.countries,
    required this.worldMap,
    this.states = const [],
    this.usMap,
    this.extras = Extras.empty,
    this.outlines,
    Map<String, Set<String>> groups = const {},
    StatsStore? stats,
    AppSettings? settings,
  }) : stats = stats ?? StatsStore(),
       settings = settings ?? AppSettings(),
       groups = {
         ...groups,
         'Landlocked': {
           for (final c in countries)
             if (c.landlocked) c.id,
         },
       };

  final List<Country> countries;
  final List<Country> states;
  final WorldMap? usMap;
  final Extras extras;
  final WorldMap? outlines;
  late final Leaderboard _leaderboard = DeviceLeaderboard(stats);
  final Map<String, Set<String>> groups;
  final WorldMap worldMap;
  final StatsStore stats;
  final AppSettings settings;
  final _router = buildRouter();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => AppScope(
        countries: countries,
        groups: groups,
        worldMap: worldMap,
        states: states,
        usMap: usMap,
        extras: extras,
        outlines: outlines,
        leaderboard: _leaderboard,
        stats: stats,
        settings: settings,
        child: MaterialApp.router(
          title: 'Geography',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: settings.theme,
          routerConfig: _router,
          // The app's Reduce motion switch adds to the system one.
          builder: (context, child) => settings.reduceMotion
              ? MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!)
              : child!,
        ),
      ),
    );
  }
}
