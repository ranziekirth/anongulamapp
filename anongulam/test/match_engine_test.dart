import 'package:flutter_test/flutter_test.dart';

import 'package:anongulam/data/match_engine.dart';
import 'package:anongulam/models/dish_model.dart';

Dish dish(
  String name, {
  List<String> ingredients = const [],
  List<String> types = const [],
  List<String> flavors = const [],
  String price = '100-300',
}) {
  return Dish(
    id: name.toLowerCase(),
    name: name,
    description: '',
    mainIngredients: ingredients,
    dishTypes: types,
    flavors: flavors,
    priceRange: price,
  );
}

/// Convenience for asserting on which dishes landed in a bucket.
List<String> names(List<Dish> dishes) => [for (final d in dishes) d.name];

void main() {
  group('classification', () {
    // User wants: Manok · Sabaw · Maasim · ₱50–100. All four answered, so the
    // maximum score is the full 100 points.
    final prefs = const Preferences(
      ingredients: ['Manok'],
      dishTypes: ['Sabaw'],
      flavors: ['Maasim'],
      priceRanges: ['50-100'],
    );

    final tinola =
        dish('Tinola', ingredients: ['Manok'], types: ['Sabaw'],
            flavors: ['mild'], price: '50-100'); // 40+25+0+15 = 80
    final sinigang =
        dish('Sinigang', ingredients: ['Baboy'], types: ['Sabaw'],
            flavors: ['Maasim'], price: '100-300'); // 0+25+20+0 = 45
    final adobo =
        dish('Adobo', ingredients: ['Manok'], types: ['Ma Sauce'],
            flavors: ['Maalat'], price: '100-300'); // 40+0+0+0 = 40
    final lechon =
        dish('Lechon Kawali', ingredients: ['Baboy'], types: ['Prito'],
            flavors: ['Maalat'], price: '50-100'); // 0+0+0+15 = 15

    test('a price-only accident is never a match or a top pick', () {
      final result = MatchEngine.generate(
        dishes: [lechon, tinola, sinigang, adobo],
        prefs: prefs,
      );

      expect(names(result.nearMisses), ['Lechon Kawali']);
      expect(result.nearMisses.single.matchPercentage, 15);
      expect(names(result.matches), isNot(contains('Lechon Kawali')));
    });

    test('matches are ranked best first and the strongest is crowned', () {
      final result = MatchEngine.generate(
        dishes: [lechon, tinola, sinigang, adobo],
        prefs: prefs,
      );

      expect(names(result.matches), ['Tinola', 'Sinigang', 'Adobo']);
      expect(result.topPick?.name, 'Tinola');
      expect(result.topPick!.matchPercentage, 80);
    });

    test('no hero card when nothing clears the top-pick bar', () {
      // Best available is Sinigang at 45% — a match, but not headline-worthy.
      final result = MatchEngine.generate(
        dishes: [lechon, sinigang, adobo],
        prefs: prefs,
      );

      expect(result.matches, isNotEmpty);
      expect(result.topPick, isNull);
    });
  });

  group('scoring semantics', () {
    test('one of several picked flavors earns most of the category', () {
      // Old behaviour scored this 1/3 of the flavor points (33%), punishing a
      // user simply for being open to more than one flavor.
      final result = MatchEngine.generate(
        dishes: [
          dish('Bicol Express',
              flavors: ['Maalat', 'Matamis', 'mild'], ingredients: ['Baboy']),
        ],
        prefs: const Preferences(
          flavors: ['Maasim', 'Maalat', 'Maanghang'],
        ),
      );

      expect(result.ranked.single.matchPercentage, closeTo(80, 0.01));
    });

    test('a single-valued category is not capped by picking two options', () {
      // A dish has exactly one price range, so it can never match both
      // brackets. Measuring it against the user's selection count would cap
      // it at 50% no matter how well it fits.
      final result = MatchEngine.generate(
        dishes: [dish('Tinola', ingredients: ['Manok'], price: '50-100')],
        prefs: const Preferences(priceRanges: ['50-100', '100-300']),
      );

      expect(result.ranked.single.matchPercentage, 100);
    });

    test('satisfying one option from every list is a perfect match', () {
      // The user said chicken *or* pork, soup *or* boiled, sour *or* salty,
      // any of two budgets. This dish answers all four — that is 100%, not
      // the 57.5% the old proportional math gave it.
      final result = MatchEngine.generate(
        dishes: [
          dish('Sinigang na Baboy',
              ingredients: ['Baboy'],
              types: ['Sabaw'],
              flavors: ['Maasim'],
              price: '100-300'),
        ],
        prefs: const Preferences(
          ingredients: ['Manok', 'Baboy'],
          dishTypes: ['Sabaw', 'Nilaga'],
          flavors: ['Maasim', 'Maalat'],
          priceRanges: ['50-100', '100-300'],
        ),
      );

      expect(result.matches.single.matchPercentage, 100);
      expect(result.topPick?.name, 'Sinigang na Baboy');
      expect(result.topPick?.matchLabel, 'Perfect Match');
    });
  });

  group('explanation', () {
    test('records which picks were met and which were not', () {
      final result = MatchEngine.generate(
        dishes: [
          dish('Sinigang na Baboy',
              ingredients: ['Baboy'],
              types: ['Sabaw'],
              flavors: ['Maasim'],
              price: '300-1000'),
        ],
        prefs: const Preferences(
          ingredients: ['Manok', 'Baboy'],
          dishTypes: ['Sabaw'],
          flavors: ['Maasim'],
          priceRanges: ['50-100'],
        ),
      );

      final scored = result.ranked.single;
      // Category order, so the card always reads the same way round.
      expect(scored.matchedTags, ['Baboy', 'Sabaw', 'Maasim']);
      expect(scored.missedTags, ['Manok', '50-100']);
    });

    test('an unrelated dish has nothing to explain', () {
      final result = MatchEngine.generate(
        dishes: [dish('Lechon', ingredients: ['Baboy'], price: '300-1000')],
        prefs: const Preferences(ingredients: ['Manok']),
      );

      expect(result.ranked.single.matchedTags, isEmpty);
      expect(result.ranked.single.missedTags, ['Manok']);
    });
  });

  group('catalog size', () {
    const prefs = Preferences(ingredients: ['Manok']);

    test('an empty cookbook is not reported as a failed search', () {
      final result = MatchEngine.generate(dishes: const [], prefs: prefs);

      expect(result.catalogEmpty, isTrue);
      expect(result.blockedByMustHaves, isFalse,
          reason: 'nothing was ruled out — there was nothing to rule out');
    });

    test('a handful of dishes is flagged as thin', () {
      final result = MatchEngine.generate(
        dishes: [
          for (var i = 0; i < 3; i++)
            dish('Dish $i', ingredients: ['Manok'], types: ['Sabaw']),
        ],
        prefs: prefs,
      );

      expect(result.catalogSize, 3);
      expect(result.catalogThin, isTrue);
      expect(result.catalogEmpty, isFalse);
    });

    test('a full cookbook is neither empty nor thin', () {
      final result = MatchEngine.generate(
        dishes: [
          for (var i = 0; i < 12; i++)
            dish('Dish $i', ingredients: ['Manok'], types: ['Sabaw']),
        ],
        prefs: prefs,
      );

      expect(result.catalogThin, isFalse);
      expect(result.catalogSize, 12);
    });

    test('dishes ruled out by must-haves still count towards the catalog', () {
      // Otherwise a strict filter would make a healthy cookbook look thin.
      final result = MatchEngine.generate(
        dishes: [
          for (var i = 0; i < 12; i++)
            dish('Pork $i', ingredients: ['Baboy'], price: '50-100'),
          for (var i = 0; i < 2; i++)
            dish('Chicken $i', ingredients: ['Manok'], price: '50-100'),
        ],
        prefs: const Preferences(
          ingredients: ['Manok'],
          hard: {PreferenceCategory.ingredient},
        ),
      );

      expect(result.catalogSize, 14);
      expect(result.catalogThin, isFalse);
      expect(result.excluded.length, 12);
    });
  });

  group('variety', () {
    // Four dishes that all score identically, so only the tie-break decides.
    List<Dish> tiedDishes() => [
          dish('Adobo', ingredients: ['Manok'], types: ['Sabaw']),
          dish('Bulalo', ingredients: ['Manok'], types: ['Sabaw']),
          dish('Caldereta', ingredients: ['Manok'], types: ['Sabaw']),
          dish('Dinuguan', ingredients: ['Manok'], types: ['Sabaw']),
        ];
    const prefs = Preferences(dishTypes: ['Sabaw']);

    test('the same day gives the same order', () {
      final first =
          MatchEngine.generate(dishes: tiedDishes(), prefs: prefs, varietySeed: 20260726);
      final second =
          MatchEngine.generate(dishes: tiedDishes(), prefs: prefs, varietySeed: 20260726);

      expect(names(first.ranked), names(second.ranked));
    });

    test('a different day reshuffles the tie', () {
      final base = names(MatchEngine.generate(
              dishes: tiedDishes(), prefs: prefs, varietySeed: 20260726)
          .ranked).join(',');

      // Not every seed has to differ, but the alphabet must stop deciding.
      final moved = List.generate(30, (i) => 20260727 + i).any((seed) {
        final other = names(MatchEngine.generate(
                dishes: tiedDishes(), prefs: prefs, varietySeed: seed)
            .ranked).join(',');
        return other != base;
      });

      expect(moved, isTrue);
    });
  });

  group('diversity', () {
    test('a repeated main ingredient does not monopolise the top', () {
      // All four tie at 100%, three of them pork.
      final result = MatchEngine.generate(
        dishes: [
          dish('Sinigang na Baboy', ingredients: ['Baboy'], types: ['Sabaw']),
          dish('Nilagang Baboy', ingredients: ['Baboy'], types: ['Sabaw']),
          dish('Bulalo', ingredients: ['Baboy'], types: ['Sabaw']),
          dish('Tinola', ingredients: ['Manok'], types: ['Sabaw']),
        ],
        prefs: const Preferences(dishTypes: ['Sabaw']),
        varietySeed: 20260726,
      );

      final top = result.ranked.take(2).toList();
      expect(top.first.mainIngredients, isNot(top.last.mainIngredients),
          reason: 'the second slot should switch ingredient');
    });

    test('a clearly worse dish is never promoted for variety', () {
      // Pork dishes score 100%, the chicken one 38% — far outside the slack
      // window, so variety must not float it up the list.
      final result = MatchEngine.generate(
        dishes: [
          dish('Sinigang na Baboy', ingredients: ['Baboy'], types: ['Sabaw']),
          dish('Nilagang Baboy', ingredients: ['Baboy'], types: ['Sabaw']),
          dish('Bulalo', ingredients: ['Baboy'], types: ['Sabaw']),
          dish('Tinola', ingredients: ['Manok'], types: ['Sabaw']),
        ],
        prefs: const Preferences(
          ingredients: ['Baboy'],
          dishTypes: ['Sabaw'],
        ),
        varietySeed: 20260726,
      );

      expect(names(result.ranked).last, 'Tinola');
    });

    test('the top pick is the best dish, not the most varied one', () {
      final result = MatchEngine.generate(
        dishes: [
          dish('Sinigang na Baboy',
              ingredients: ['Baboy'], types: ['Sabaw'], flavors: ['Maasim']),
          dish('Nilagang Baboy', ingredients: ['Baboy'], types: ['Sabaw']),
          dish('Tinola', ingredients: ['Manok'], types: ['Sabaw']),
        ],
        prefs: const Preferences(
          ingredients: ['Baboy'],
          dishTypes: ['Sabaw'],
          flavors: ['Maasim'],
        ),
        varietySeed: 20260726,
      );

      expect(result.topPick?.name, 'Sinigang na Baboy');
    });
  });

  group('relaxation', () {
    test('sets aside budget to reach enough matches, and reports it', () {
      final prefs = const Preferences(
        ingredients: ['Manok', 'Baboy', 'Isda'],
        dishTypes: ['Sabaw'],
        flavors: ['Maasim'],
        priceRanges: ['50-100'],
      );
      // Each dish matches 2 of 3 possible ingredients and nothing else:
      // 40 * (0.7 + 0.3 * 2/3) = 36 out of 100, below the bar. Drop the
      // 15-point price category and the same 36 becomes 36/85 = 42%.
      final dishes = [
        dish('Menudo', ingredients: ['Manok', 'Baboy', 'Gulay'],
            types: ['Prito'], flavors: ['Maalat'], price: '300-1000'),
        dish('Afritada', ingredients: ['Manok', 'Baboy', 'Gulay'],
            types: ['Prito'], flavors: ['Maalat'], price: '300-1000'),
        dish('Caldereta', ingredients: ['Manok', 'Baboy', 'Gulay'],
            types: ['Prito'], flavors: ['Maalat'], price: '300-1000'),
      ];

      final result = MatchEngine.generate(dishes: dishes, prefs: prefs);

      expect(result.matches.length, 3);
      expect(result.relaxed, [PreferenceCategory.price]);
      expect(result.wasRelaxed, isTrue);
      expect(result.matches.first.matchPercentage, closeTo(42.4, 0.1));
    });

    test('does not relax when loosening would not help', () {
      final prefs = const Preferences(
        ingredients: ['Manok'],
        dishTypes: ['Sabaw'],
        flavors: ['Maasim'],
        priceRanges: ['50-100'],
      );
      // Only one dish can ever match; giving up categories wins nothing.
      final result = MatchEngine.generate(
        dishes: [
          dish('Tinola', ingredients: ['Manok'], types: ['Sabaw'],
              flavors: ['mild'], price: '50-100'),
          dish('Bistek', ingredients: ['Baka'], types: ['Prito'],
              flavors: ['Maasim'], price: '100-300'),
        ],
        prefs: prefs,
      );

      expect(result.matches.length, 1);
      expect(result.relaxed, isEmpty,
          reason: 'no point advertising a widened search that found nothing');
    });
  });

  group('hard filters', () {
    const prefs = Preferences(
      ingredients: ['Manok'],
      priceRanges: ['50-100'],
      hard: {PreferenceCategory.price},
    );

    test('over-budget dishes are excluded, not merely ranked lower', () {
      final result = MatchEngine.generate(
        dishes: [
          dish('Tinola', ingredients: ['Manok'], types: ['Sabaw'],
              price: '50-100'),
          dish('Lechon', ingredients: ['Baboy'], types: ['Inihaw'],
              price: '300-1000'),
        ],
        prefs: prefs,
      );

      expect(names(result.excluded), ['Lechon']);
      expect(names(result.ranked), ['Tinola']);
    });

    test('a must-have is never relaxed to pad out thin results', () {
      final result = MatchEngine.generate(
        dishes: [
          dish('Tinola', ingredients: ['Manok'], types: ['Sabaw'],
              price: '50-100'),
        ],
        prefs: prefs,
      );

      // One match is under minResults, but price is off-limits to relaxation.
      expect(result.matches.length, 1);
      expect(result.relaxed, isEmpty);
    });

    test('a locked category is skipped but softer ones still relax', () {
      // Budget is locked, flavor is not. Each dish scores 20 (one of three
      // cooking styles) + 15 (price) = 35/100, under the bar. Relaxation must
      // skip the locked budget and reach the flavor instead: 35/80 = 44%.
      const veg = ['Gulay'];
      const styles = ['Sabaw', 'Inihaw', 'steamed'];
      final result = MatchEngine.generate(
        dishes: [
          dish('Utan Bisaya', ingredients: veg, types: styles,
              flavors: ['Maalat'], price: '50-100'),
          dish('Chopsuey', ingredients: veg, types: styles,
              flavors: ['Maalat'], price: '50-100'),
          dish('Pinakbet', ingredients: veg, types: styles,
              flavors: ['Maalat'], price: '50-100'),
        ],
        prefs: const Preferences(
          ingredients: ['Manok'],
          dishTypes: ['Sabaw', 'Nilaga', 'Prito'],
          flavors: ['Maasim'],
          priceRanges: ['50-100'],
          hard: {PreferenceCategory.price},
        ),
      );

      expect(result.matches.length, 3);
      expect(result.relaxed, [PreferenceCategory.flavor]);
      expect(result.relaxed, isNot(contains(PreferenceCategory.price)));
      expect(result.excluded, isEmpty);
    });

    test('ruling out the whole catalog is reported, not shown as no results',
        () {
      final result = MatchEngine.generate(
        dishes: [
          dish('Lechon', ingredients: ['Baboy'], price: '300-1000'),
          dish('Kare-Kare', ingredients: ['Baka'], price: '300-1000'),
        ],
        prefs: prefs,
      );

      expect(result.blockedByMustHaves, isTrue);
      expect(result.excluded.length, 2);
      expect(result.hasNothing, isTrue);
    });
  });
}
