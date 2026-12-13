import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/data/country.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final countries = await Country.loadAll();
  runApp(GeoQuizApp(countries: countries));
}
