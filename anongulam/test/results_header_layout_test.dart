import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anongulam/data/match_engine.dart';
import 'package:anongulam/models/dish_model.dart';
import 'package:anongulam/screens/results_screen.dart';

Dish _dish(String name, double pct) => Dish(
      id: name,
      name: name,
      description: 'Sample Description',
      mainIngredients: const ['Manok'],
      dishTypes: const ['Prito'],
      flavors: const ['Malasa'],
      priceRange: '100-300',
      matchPercentage: pct,
      matchedTags: const ['Manok', 'Prito', 'Malasa', '100-300'],
    );

void main() {
  const prefs = Preferences(
    ingredients: ['Manok'],
    dishTypes: ['Prito'],
    flavors: ['Malasa'],
    priceRanges: ['100-300'],
  );

  final result = MatchResult(
    matches: [
      _dish('Fried Chicken', 100),
      for (var i = 0; i < 6; i++) _dish('Adobo $i', 75),
    ],
    nearMisses: [_dish('Sinigang', 25)],
    catalogSize: 12,
  );

  Future<void> pump(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = const FakeViewPadding(top: 40);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: ResultsScreen(result: result, prefs: prefs),
    ));
  }

  /// Opacity of the nearest [Opacity] wrapping the header title at [index] —
  /// 0 is the compact toolbar copy, 1 is the big expanded one.
  double titleOpacity(WidgetTester tester, int index) {
    final finder = find.ancestor(
      of: find.text('Your Recommendations').at(index),
      matching: find.byType(Opacity),
    );
    return tester.widget<Opacity>(finder.first).opacity;
  }

  testWidgets('only one header title is ever visible', (tester) async {
    await pump(tester, const Size(411, 800));

    // The bug this guards: [FlexibleSpaceBar] laid its background and its
    // title out independently, so the big title and the compact one were
    // printed through each other at rest.
    expect(titleOpacity(tester, 0), 0.0, reason: 'compact title, expanded');
    expect(titleOpacity(tester, 1), 1.0, reason: 'big title, expanded');

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(titleOpacity(tester, 0), 1.0, reason: 'compact title, collapsed');
    expect(titleOpacity(tester, 1), 0.0, reason: 'big title, collapsed');
  });

  for (final size in const [Size(320, 640), Size(411, 800)]) {
    testWidgets('results lay out cleanly at ${size.width.toInt()}dp',
        (tester) async {
      final errors = <FlutterErrorDetails>[];
      final previous = FlutterError.onError;
      FlutterError.onError = errors.add;

      await pump(tester, size);
      // Part way through the collapse, then all the way.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -120));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pumpAndSettle();

      // Restored before any expect(): a failing expectation with onError
      // still overridden trips an assert in the binding and hangs the run.
      FlutterError.onError = previous;

      expect([for (final e in errors) '${e.exception}'], isEmpty);
    });
  }
}
