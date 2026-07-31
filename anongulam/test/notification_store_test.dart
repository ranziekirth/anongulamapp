import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anongulam/data/app_settings.dart';
import 'package:anongulam/data/dish_store.dart';
import 'package:anongulam/data/favorite_store.dart';
import 'package:anongulam/data/notification_store.dart';
import 'package:anongulam/models/dish_model.dart';

Dish dish(String name) => Dish(
      id: name.toLowerCase(),
      name: name,
      description: '',
      mainIngredients: const [],
      dishTypes: const [],
      priceRange: '100-300',
      flavors: const [],
    );

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AppSettings.notifications.value = true;
    await NotificationStore.init();
    await FavoriteStore.init();
  });

  group('new dishes', () {
    test('a fresh install is not told about the dishes already there',
        () async {
      await NotificationStore.syncNewDishes([dish('Adobo'), dish('Tinola')]);

      expect(NotificationStore.items.value, isEmpty);
    });

    test('only dishes added since the last look are announced', () async {
      final adobo = dish('Adobo');
      await NotificationStore.syncNewDishes([adobo]);
      await NotificationStore.syncNewDishes([adobo, dish('Sinigang')]);

      expect(
        NotificationStore.items.value.map((item) => item.dishName),
        ['Sinigang'],
      );
      expect(NotificationStore.items.value.single.kind,
          AppNotificationKind.newDish);
    });

    test('the newest dish is at the top of the feed', () async {
      await NotificationStore.syncNewDishes([dish('Adobo')]);
      await NotificationStore.syncNewDishes(
          [dish('Adobo'), dish('Tinola'), dish('Sinigang')]);

      expect(
        NotificationStore.items.value.map((item) => item.dishName),
        ['Sinigang', 'Tinola'],
      );
    });

    test('a dish added on this device is not announced again next launch',
        () async {
      final adobo = dish('Adobo');
      await NotificationStore.syncNewDishes([adobo]);
      await NotificationStore.dishAdded(dish('Kare-Kare'));

      await NotificationStore.syncNewDishes([adobo, dish('Kare-Kare')]);

      expect(NotificationStore.items.value.length, 1);
    });
  });

  group('favorites', () {
    test('saving a dish adds an unread notification', () async {
      await NotificationStore.dishFavorited(dish('Adobo'));

      final item = NotificationStore.items.value.single;
      expect(item.kind, AppNotificationKind.favorite);
      expect(item.dishName, 'Adobo');
      expect(item.read, isFalse);
      expect(NotificationStore.unread.value, 1);
    });

    test('the heart needs an account, since favorites are saved to one',
        () async {
      // No Supabase session in a test, which is the same path a signed-out
      // user would take.
      expect(
        () => FavoriteStore.toggle('adobo'),
        throwsA(isA<FavoritesException>()),
      );
      expect(FavoriteStore.ids.value, isEmpty);
    });
  });

  group('reading a saved id back', () {
    // One dish with one variant, as the offline copy of the dish list.
    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'admin_custom_dishes': jsonEncode([
          {
            'id': 'adobo',
            'name': 'Adobo',
            'variants': [
              {'id': 'puti', 'name': 'Adobong Puti'}
            ],
          }
        ]),
      });
      await DishStore.init();
    });

    test('a plain dish id resolves to the dish', () {
      final entry = FavoriteStore.resolve('adobo');

      expect(entry?.dish.name, 'Adobo');
      expect(entry?.isVariant, isFalse);
    });

    test('a variant id resolves to the variant, naming its parent', () {
      final entry = FavoriteStore.resolve('adobo#puti');

      expect(entry?.dish.name, 'Adobong Puti');
      expect(entry?.variantOf, 'Adobo');
    });

    test('a favorite whose dish or variant is gone is skipped', () {
      expect(FavoriteStore.resolve('sinigang'), isNull);
      expect(FavoriteStore.resolve('adobo#itim'), isNull);
    });
  });

  group('reading', () {
    test('opening one clears only that one', () async {
      await NotificationStore.dishFavorited(dish('Adobo'));
      await NotificationStore.dishFavorited(dish('Tinola'));

      await NotificationStore.markRead(NotificationStore.items.value.first.id);

      expect(NotificationStore.unread.value, 1);
    });

    test('read all leaves nothing unread', () async {
      await NotificationStore.dishFavorited(dish('Adobo'));
      await NotificationStore.dishFavorited(dish('Tinola'));

      await NotificationStore.markAllRead();

      expect(NotificationStore.unread.value, 0);
      expect(NotificationStore.items.value.length, 2);
    });

    test('the feed survives a restart', () async {
      await NotificationStore.dishFavorited(dish('Adobo'));

      await NotificationStore.init();

      expect(NotificationStore.items.value.single.dishName, 'Adobo');
      expect(NotificationStore.unread.value, 1);
    });
  });

  group('the master switch', () {
    test('records nothing while notifications are off', () async {
      AppSettings.notifications.value = false;

      await NotificationStore.dishFavorited(dish('Adobo'));
      await NotificationStore.syncNewDishes([dish('Tinola')]);
      await NotificationStore.syncNewDishes([dish('Tinola'), dish('Sinigang')]);

      expect(NotificationStore.items.value, isEmpty);
    });

    test('turning it back on does not dump the backlog', () async {
      AppSettings.notifications.value = false;
      await NotificationStore.syncNewDishes([dish('Adobo')]);
      await NotificationStore.syncNewDishes([dish('Adobo'), dish('Tinola')]);

      AppSettings.notifications.value = true;
      await NotificationStore.syncNewDishes([dish('Adobo'), dish('Tinola')]);

      expect(NotificationStore.items.value, isEmpty);
    });
  });
}
