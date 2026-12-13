import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/data/country.dart';
import 'core/data/world_map.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (countries, worldMap) = await (Country.loadAll(), WorldMap.load()).wait;
  runApp(GeoQuizApp(countries: countries, worldMap: worldMap));
}
