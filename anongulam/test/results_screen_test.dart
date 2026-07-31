import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anongulam/data/match_engine.dart';
import 'package:anongulam/models/dish_model.dart';
import 'package:anongulam/screens/results_screen.dart';

/// Dishes with no image, so nothing reaches for the network during the test.
List<Dish> tiedDishes(int count) => [
      for (var i = 0; i < count; i++)
        Dish(
          id: 'dish_$i',
          name: 'Dish $i',
          description: 'A dish',
          mainIngredients: const ['Manok'],
          dishTypes: const ['Sabaw'],
          flavors: const ['Maasim'],
        ),
    ];

Future<void> pumpResults(WidgetTester tester, List<Dish> dishes) async {
  // Tall surface so the whole list is on screen and paging is what limits it,
  // not the viewport.
  tester.view.physicalSize = const Size(1200, 6000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  const prefs = Preferences(dishTypes: ['Sabaw']);
  final result =
      MatchEngine.generate(dishes: dishes, prefs: prefs, varietySeed: 20260726);

  await tester.pumpWidget(MaterialApp(
    home: ResultsScreen(result: result, prefs: prefs),
  ));
  await tester.pump();
}

void main() {
  testWidgets('a long result list is capped rather than dumped on screen',
      (tester) async {
    // 20 dishes all scoring the same: one is crowned, 19 fill the list.
    await pumpResults(tester, tiedDishes(20));

    expect(find.text('Show 11 more'), findsOneWidget,
        reason: '19 matches, 8 shown');
  });

  testWidgets('showing more reveals a page at a time', (tester) async {
    await pumpResults(tester, tiedDishes(20));

    await tester.tap(find.text('Show 11 more'));
    await tester.pump();

    expect(find.text('Show 1 more'), findsOneWidget);

    await tester.tap(find.text('Show 1 more'));
    await tester.pump();

    expect(find.textContaining('Show '), findsNothing,
        reason: 'nothing left to reveal');
  });

  testWidgets('a short list has no paging button at all', (tester) async {
    await pumpResults(tester, tiedDishes(4));

    expect(find.textContaining('Show '), findsNothing);
  });
}
