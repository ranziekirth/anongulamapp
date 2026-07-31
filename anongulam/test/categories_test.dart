import 'package:flutter_test/flutter_test.dart';

import 'package:anongulam/data/categories.dart';
import 'package:anongulam/models/dish_model.dart';

void main() {
  group('normalize', () {
    test('repairs casing and stray whitespace', () {
      expect(Categories.normalizeDishTypes(['steamed', ' SABAW ']),
          ['Sabaw', 'Steamed']);
    });

    test('drops tags that are not ours', () {
      // Nothing can ever match these — the selection screen only offers
      // tags from our lists — and keeping them would lower the dish's score
      // by inflating how many tags it is measured against.
      expect(
        Categories.normalizeIngredients(['Manok', 'Tofu', '', 'Kambing']),
        ['Manok'],
      );
    });

    test('removes duplicates however they were spelled', () {
      expect(Categories.normalizeFlavors(['Maalat', 'maalat', 'MAALAT']),
          ['Maalat']);
    });

    test('orders by the category list, not by insertion', () {
      // Ranking uses a dish's first main ingredient to spread out similar
      // results, so the order has to come from the data rather than from the
      // order the admin happened to tap.
      final tappedOneWay = Categories.normalizeIngredients(['Gulay', 'Manok']);
      final tappedTheOther =
          Categories.normalizeIngredients(['Manok', 'Gulay']);

      expect(tappedOneWay, tappedTheOther);
      expect(tappedOneWay.first, 'Manok');
    });

    test('an unrecognised price range falls back to the default', () {
      expect(Categories.normalizePriceRange('free'),
          Categories.defaultPriceRange);
      expect(Categories.normalizePriceRange('50-100'), '50-100');
    });
  });

  group('loading a dish', () {
    test('heals tags that drifted in storage', () {
      final dish = Dish.fromJson({
        'id': 'legacy_1',
        'name': 'Sinigang',
        'mainIngredients': ['baboy', 'Baboy', 'Kambing'],
        'dishTypes': ['steamed'],
        'flavors': ['  maasim'],
        'priceRange': 'unknown',
      });

      expect(dish.mainIngredients, ['Baboy']);
      expect(dish.dishTypes, ['Steamed']);
      expect(dish.flavors, ['Maasim']);
      expect(dish.priceRange, Categories.defaultPriceRange);
    });

    test('a dish with no tags at all still loads', () {
      final dish = Dish.fromJson({'id': 'bare', 'name': 'Mystery'});

      expect(dish.mainIngredients, isEmpty);
      expect(dish.priceRange, Categories.defaultPriceRange);
    });
  });
}
