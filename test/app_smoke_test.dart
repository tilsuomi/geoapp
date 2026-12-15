import 'dart:io';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/features/about/about_screen.dart';
import 'package:material_ui/material_ui.dart' show Axis, Scrollable, Size, TextField, TextInputAction, ValueKey;
import 'package:geo_quiz/app/app.dart';
import 'package:geo_quiz/core/data/country.dart';
import 'package:geo_quiz/core/data/world_map.dart';
import 'package:geo_quiz/features/maps/map_view.dart';
import 'package:geo_quiz/ui/pressable.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('home, flags tab and a multiple-choice answer render without errors', (tester) async {
    final countries = await tester.runAsync(Country.loadAll);
    final worldMap = await tester.runAsync(WorldMap.load);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, worldMap: worldMap!));
    await tester.pumpAndSettle();
    expect(find.text('Geotopia'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('nav Flags')));
    await tester.pumpAndSettle();
    expect(find.text('Multiple choice'), findsOneWidget);

    await tester.tap(find.text('Multiple choice'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Pressable).last);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });

  testWidgets('maps tab opens a find-on-map quiz', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final countries = await tester.runAsync(Country.loadAll);
    final worldMap = await tester.runAsync(WorldMap.load);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, worldMap: worldMap!));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav Maps')));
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
    await tester.tap(find.byKey(const ValueKey('nav Maps')));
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
    await tester.tap(find.byKey(const ValueKey('nav Capitals')));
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
    await tester.tap(find.byKey(const ValueKey('nav Stats')));
    await tester.pumpAndSettle();
    expect(find.text('Capitals · Name them all'), findsOneWidget);
  });

  testWidgets('a flag group filters the flags quiz, and results map the misses', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final countries = await tester.runAsync(Country.loadAll);
    final groups = await tester.runAsync(Country.loadGroups);
    final worldMap = await tester.runAsync(WorldMap.load);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, groups: groups!, worldMap: worldMap!));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav Flags')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Groups'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nordic cross').last);
    await tester.pumpAndSettle();
    expect(find.text('QUIZ · 5 FLAGS'), findsOneWidget);
    await tester.tap(find.text('Type the name'));
    await tester.pumpAndSettle();
    expect(find.textContaining('to skip'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      // Enter skips the flag; it advances on its own after the reveal.
      await tester.enterText(find.byType(TextField), 'x');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    }
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(MapView), findsOneWidget);
  });

  testWidgets('every group chip is tappable, settings switch theme and UN-only', (tester) async {
    tester.view.physicalSize = const Size(1280, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final countries = await tester.runAsync(Country.loadAll);
    final groups = await tester.runAsync(Country.loadGroups);
    final worldMap = await tester.runAsync(WorldMap.load);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, groups: groups!, worldMap: worldMap!));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav Flags')));
    await tester.pumpAndSettle();
    // The last chips used to sit past the page edge, drawn but not tappable.
    await tester.tap(find.text('Groups'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Landlocked').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('QUIZ · 45 FLAGS'), findsOneWidget);
    // The menu chip now reads as the group picked.
    await tester.tap(find.text('Landlocked').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pan-Arab colours').last);
    await tester.pumpAndSettle();
    expect(find.text('QUIZ · 9 FLAGS'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav Settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.tap(find.text('UN member states only'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About Geotopia'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Open Database License'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('QUIZ · 8 FLAGS'), findsOneWidget); // Palestine left out
  });

  testWidgets('study search filters by name or capital, accents ignored', (tester) async {
    tester.view.physicalSize = const Size(1280, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final countries = await tester.runAsync(Country.loadAll);
    final worldMap = await tester.runAsync(WorldMap.load);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, worldMap: worldMap!));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav Capitals')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'bogota');
    await tester.pumpAndSettle();
    expect(find.text('Colombia'), findsOneWidget);
    expect(find.text('Peru'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.textContaining('No country matches'), findsOneWidget);
  });

  testWidgets('leaving a quiz in progress asks first', (tester) async {
    final countries = await tester.runAsync(Country.loadAll);
    final worldMap = await tester.runAsync(WorldMap.load);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, worldMap: worldMap!));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav Flags')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Multiple choice'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('End quiz?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('End quiz?'), findsNothing);
  });

  testWidgets('maps preview names the country under the pointer', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final countries = await tester.runAsync(Country.loadAll);
    final worldMap = await tester.runAsync(WorldMap.load);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, worldMap: worldMap!));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav Maps')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('South America'));
    await tester.pumpAndSettle();
    // Bolivia sits in the middle of South America's frame.
    await tester.tapAt(tester.getCenter(find.byType(MapView)));
    await tester.pumpAndSettle();
    expect(find.text('Bolivia'), findsOneWidget);
  });

  testWidgets('first launch offers a starting quiz; Cmd+3 opens Flags', (tester) async {
    tester.view.physicalSize = const Size(1280, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final countries = await tester.runAsync(Country.loadAll);
    final worldMap = await tester.runAsync(WorldMap.load);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, worldMap: worldMap!));
    await tester.pumpAndSettle();
    expect(find.text('Start here'), findsOneWidget);
    expect(find.text('197 not asked yet'), findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();
    expect(find.text('Which country is this?'), findsNothing);
    expect(find.textContaining('QUIZ · 197 FLAGS'), findsOneWidget);
  });

  testWidgets('United States: study map, state flag quiz and results', (tester) async {
    tester.view.physicalSize = const Size(1280, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final countries = await tester.runAsync(Country.loadAll);
    final worldMap = await tester.runAsync(WorldMap.load);
    final states = await tester.runAsync(Country.loadStates);
    final usMap = await tester.runAsync(WorldMap.loadUs);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, worldMap: worldMap!, states: states!, usMap: usMap));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav United States')));
    await tester.pumpAndSettle();
    expect(find.text('MAP · 50 STATES'), findsOneWidget);
    // The page's own list, not the region chips' horizontal one.
    final page = find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical).last;
    await tester.scrollUntilVisible(find.text('Sacramento'), 400, scrollable: page);
    expect(find.text('Sacramento'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('West'), -400, scrollable: page);
    await tester.tap(find.text('West'));
    await tester.pumpAndSettle();
    expect(find.text('MAP · 13 STATES'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Type the name'), 400, scrollable: page);
    await tester.tap(find.text('Type the name'));
    await tester.pumpAndSettle();
    expect(find.text('Name this state'), findsOneWidget);
    for (var i = 0; i < 13; i++) {
      // .last: the US page's search field stays mounted under the quiz.
      await tester.enterText(find.byType(TextField).last, 'x');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(seconds: 2));
    }
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget);
    expect(find.text(' / 13'), findsOneWidget);
  });

  test('the version in About matches pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line.split(' ')[1].split('+').first, appVersion);
  });

  testWidgets('unknown pages and quiz links show Lost at sea, with a way home', (tester) async {
    final countries = await tester.runAsync(Country.loadAll);
    final worldMap = await tester.runAsync(WorldMap.load);
    await tester.pumpWidget(GeoQuizApp(countries: countries!, worldMap: worldMap!));
    await tester.pumpAndSettle();
    for (final link in ['/quiz/nonsense', '/no-such-page']) {
      GoRouter.of(tester.element(find.text('Geotopia').first)).go(link);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Lost at sea'), findsOneWidget);
      await tester.tap(find.text('Back to Geotopia'));
      await tester.pumpAndSettle();
      expect(find.text('Lost at sea'), findsNothing);
    }
  });
}
