import 'package:flutter_test/flutter_test.dart';

import 'package:anongulam/data/match_engine.dart';
import 'package:anongulam/data/recommendation_log.dart';
import 'package:anongulam/models/dish_model.dart';

Dish dish(
  String name, {
  List<String> ingredients = const [],
  List<String> types = const [],
  String price = '100-300',
}) {
  return Dish(
    id: name.toLowerCase(),
    name: name,
    description: '',
    mainIngredients: ingredients,
    dishTypes: types,
    priceRange: price,
    flavors: const [],
  );
}

void main() {
  group('shown payload', () {
    test('captures the preferences and the ranked list behind them', () {
      const prefs = Preferences(
        ingredients: ['Manok'],
        dishTypes: ['Sabaw'],
        hard: {PreferenceCategory.ingredient},
      );
      final result = MatchEngine.generate(
        dishes: [
          dish('Tinola', ingredients: ['Manok'], types: ['Sabaw']),
          dish('Adobo', ingredients: ['Manok'], types: ['Prito']),
          dish('Lechon', ingredients: ['Baboy'], types: ['Inihaw']),
        ],
        prefs: prefs,
        varietySeed: 20260726,
      );

      final payload =
          RecommendationLog.buildShownPayload(prefs: prefs, result: result);

      expect(payload['selections'], {
        'ingredient': ['Manok'],
        'dishType': ['Sabaw'],
      });
      expect(payload['hard'], ['ingredient']);
      expect(payload['catalogSize'], 3);
      expect(payload['excludedCount'], 1, reason: 'Lechon is not chicken');
      expect(payload['topPickId'], 'tinola');

      // Rank and score are the whole point — without them a tap tells us
      // nothing about whether the ordering was any good.
      final results = payload['results'] as List;
      expect(results.first, {'dishId': 'tinola', 'rank': 0, 'pct': 100});
    });

    test('skipped categories are left out rather than logged empty', () {
      final payload = RecommendationLog.buildShownPayload(
        prefs: const Preferences(ingredients: ['Manok']),
        result: const MatchResult(),
      );

      expect(payload['selections'], {
        'ingredient': ['Manok'],
      });
    });

    test('records what was set aside to produce the results', () {
      const prefs = Preferences(
        ingredients: ['Manok', 'Baboy', 'Isda'],
        dishTypes: ['Sabaw'],
        flavors: ['Maasim'],
        priceRanges: ['50-100'],
      );
      final dishes = [
        for (final name in ['Menudo', 'Afritada', 'Caldereta'])
          dish(name,
              ingredients: ['Manok', 'Baboy', 'Gulay'],
              types: ['Prito'],
              price: '300-1000'),
      ];

      final result = MatchEngine.generate(dishes: dishes, prefs: prefs);
      final payload =
          RecommendationLog.buildShownPayload(prefs: prefs, result: result);

      expect(payload['relaxed'], ['price']);
    });
  });
}
