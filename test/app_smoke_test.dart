import 'package:flutter_test/flutter_test.dart';
import 'package:geo_quiz/app/app.dart';
import 'package:geo_quiz/core/data/country.dart';
import 'package:geo_quiz/ui/pressable.dart';

void main() {
  testWidgets('home, flags tab and a multiple-choice answer render without errors', (tester) async {
    final countries = await tester.runAsync(Country.loadAll);
    await tester.pumpWidget(GeoQuizApp(countries: countries!));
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
}
