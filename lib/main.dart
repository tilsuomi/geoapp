import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/data/country.dart';
import 'core/data/settings.dart';
import 'core/data/stats_store.dart';
import 'core/data/world_map.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (countries, groups, worldMap, stats, settings) =
      await (Country.loadAll(), Country.loadGroups(), WorldMap.load(), StatsStore.load(), AppSettings.load()).wait;
  runApp(GeoQuizApp(countries: countries, groups: groups, worldMap: worldMap, stats: stats, settings: settings));
}
