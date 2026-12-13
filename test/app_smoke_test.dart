import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/app/app.dart';
import 'package:geo_quiz/core/data/country.dart';
import 'package:geo_quiz/core/data/world_map.dart';
import 'package:geo_quiz/features/maps/map_view.dart';
import 'package:geo_quiz/ui/pressable.dart';

void main() {
  testWidgets('home, flags tab and a multiple-choice answer render without errors', (tester) async {
    final countries = await tester.runAsync(Country.loadAll);
    final worldMap = await tester.runAsync(WorldMap.load);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, worldMap: worldMap!));
    await tester.pumpAndSettle();
    expect(find.text('Geography'), findsOneWidget);

    await tester.tap(find.text('Flags').last);
    await tester.pumpAndSettle();
    expect(find.text('Multiple choice'), findsOneWidget);

    await tester.tap(find.text('Multiple choice'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Pressable).last);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });

  testWidgets('maps tab opens a find-on-map quiz', (tester) async {
    final countries = await tester.runAsync(Country.loadAll);
    final worldMap = await tester.runAsync(WorldMap.load);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, worldMap: worldMap!));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maps').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Europe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find on map'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 46'), findsOneWidget);
    await tester.tapAt(tester.getCenter(find.byType(MapView)));
    await tester.pump(const Duration(seconds: 2));
  });
}
