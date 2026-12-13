import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size, TextField;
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

  testWidgets('name-them-all fills countries as they are typed', (tester) async {
    // Tall window so the whole Maps tab, including its second mode row, is built.
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final countries = await tester.runAsync(Country.loadAll);
    final worldMap = await tester.runAsync(WorldMap.load);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, worldMap: worldMap!));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maps').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Africa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Name them all'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'DRC');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.text('Give up'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('capitals: typed answer and name-them-all on the map', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final countries = await tester.runAsync(Country.loadAll);
    final worldMap = await tester.runAsync(WorldMap.load);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, worldMap: worldMap!));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Capitals').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Europe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Type the capital'));
    await tester.pumpAndSettle();
    expect(find.text('What is the capital?'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Name them all'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Paris');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Paris, France'), findsOneWidget);
    await tester.tap(find.text('Give up'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stats').last);
    await tester.pumpAndSettle();
    expect(find.text('Capitals · Name them all'), findsOneWidget);
  });
}
