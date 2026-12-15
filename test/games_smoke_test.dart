import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/app/app.dart';
import 'package:geo_quiz/core/data/country.dart';
import 'package:geo_quiz/core/data/extras.dart';
import 'package:geo_quiz/core/data/stats_store.dart';
import 'package:geo_quiz/core/data/world_map.dart';
import 'package:geo_quiz/core/update/update_check.dart';
import 'package:geo_quiz/features/flags/flag_quiz_screen.dart' show formatDuration;
import 'package:geo_quiz/features/maps/map_view.dart';
import 'package:geo_quiz/quiz/daily.dart';
import 'package:geo_quiz/quiz/mode_spec.dart';
import 'package:material_ui/material_ui.dart' show Axis, Scrollable, Size, ValueKey;

Future<StatsStore> _app(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1280, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final countries = await tester.runAsync(Country.loadAll);
  final worldMap = await tester.runAsync(WorldMap.load);
  final extras = await tester.runAsync(Extras.load);
  final stats = StatsStore();
  await tester.pumpWidget(GeoQuizApp(countries: countries!, worldMap: worldMap!, extras: extras!, stats: stats));
  await tester.pumpAndSettle();
  return stats;
}

Future<void> _open(WidgetTester tester, String title) async {
  final page = find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical).last;
  await tester.scrollUntilVisible(find.text(title), 300, scrollable: page);
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Home shows a fact of the day; higher or lower ends on a wrong guess and saves the streak', (
    tester,
  ) async {
    final stats = await _app(tester);
    expect(find.text('Another fact'), findsOneWidget);
    // A newer release shows on Home until dismissed.
    newerRelease.value = '9.9.9';
    await tester.pumpAndSettle();
    expect(find.text('Geotopia 9.9.9 is out'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('Geotopia 9.9.9 is out'), findsNothing);
    newerRelease.value = null;
    await _open(tester, 'Games');
    await _open(tester, 'Higher or lower: people');
    // Guess until one is wrong; each right guess shows the next pair.
    for (var i = 0; i < 300 && find.text('Play again').evaluate().isEmpty; i++) {
      await tester.sendKeyEvent(i.isEven ? LogicalKeyboardKey.arrowUp : LogicalKeyboardKey.arrowDown);
      await tester.pump(const Duration(seconds: 2));
    }
    await tester.pumpAndSettle();
    expect(find.text(' in a row'), findsOneWidget);
    final run = stats.records.single;
    expect(run.mode, QuizMode.higherPopulation);
    expect(stats.best(quizKey(QuizMode.higherPopulation, null)), same(run));
  });

  testWidgets('the Daily: 15 questions once, then today’s result and no second try', (tester) async {
    final stats = await _app(tester);
    await _open(tester, 'Play today');
    expect(find.text('Daily Geotopia'), findsWidgets);
    await tester.tap(find.text('Today’s 15 questions'));
    await tester.pumpAndSettle();
    expect(find.text('EASY'), findsOneWidget);
    for (var i = 0; i < 15; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.pump(const Duration(seconds: 2));
    }
    await tester.pumpAndSettle();
    expect(find.text(' / 15'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    final run = stats.daily(Daily.today)!;
    expect(find.text('${run.score} / 15 in ${formatDuration(run.elapsed)}'), findsOneWidget);
    expect(find.text('Back tomorrow for a new one'), findsOneWidget);
    expect(stats.dailyStarted, Daily.today);
  });

  testWidgets('hidden borders reach the map quiz and its saved result', (tester) async {
    final stats = await _app(tester);
    await tester.tap(find.byKey(const ValueKey('nav Maps')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oceania'));
    await tester.tap(find.text('Borderless'));
    await tester.pumpAndSettle();
    await _open(tester, 'Find the flag');
    final map = tester.widget<MapView>(find.byType(MapView));
    expect(map.borders, isFalse);
    expect(find.text('Find this flag’s country'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(stats.lastPlayed.value, quizKey(QuizMode.mapFlagFind, 'Oceania', borders: false));
  });

  testWidgets('a shape quiz draws outlines and picks flags', (tester) async {
    await _app(tester);
    await tester.tap(find.byKey(const ValueKey('nav Maps')));
    await tester.pumpAndSettle();
    await _open(tester, 'Flag of the shape');
    expect(find.text('Which flag belongs to this country?'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });
}
