import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/dish_model.dart';
import 'notification_store.dart';

/// Holds admin-added dishes. Dishes are stored permanently in the Supabase
/// `dishes` table; a SharedPreferences copy is kept so the app still shows
/// dishes when offline.
class DishStore {
  static const _prefsKey = 'admin_custom_dishes';
  static const _table = 'dishes';

  static final List<Dish> _custom = [];

  static SupabaseClient get _client => Supabase.instance.client;

  /// Loads dishes from Supabase, falling back to the local copy when the
  /// network is unavailable. Call once before runApp.
  static Future<void> init() async {
    try {
      final rows = await _client
          .from(_table)
          .select('data')
          .order('created_at', ascending: true);
      _custom
        ..clear()
        ..addAll(rows.map(
            (row) => Dish.fromJson(Map<String, dynamic>.from(row['data']))));
      await _saveLocal();
    } catch (_) {
      await _loadLocal();
    }
  }

  /// Everything the admin has added.
  static List<Dish> getAllDishes() => List.of(_custom);

  /// How many dishes exist, without copying the list to count them.
  static int get count => _custom.length;

  static Future<void> addDish(Dish dish) async {
    await _client.from(_table).insert({'id': dish.id, 'data': dish.toJson()});
    _custom.add(dish);
    await _saveLocal();
    // Other devices hear about it on their next launch, through
    // NotificationStore.syncNewDishes; this is for the one that added it.
    await NotificationStore.dishAdded(dish);
  }

  /// Replaces the dish with the same id.
  static Future<void> updateDish(Dish dish) async {
    final index = _custom.indexWhere((d) => d.id == dish.id);
    if (index == -1) return;
    await _client.from(_table).update({'data': dish.toJson()}).eq('id', dish.id);
    _custom[index] = dish;
    await _saveLocal();
  }

  /// The stored dish with [id], or null once it has been deleted.
  static Dish? findById(String id) {
    final index = _custom.indexWhere((d) => d.id == id);
    return index == -1 ? null : _custom[index];
  }

  /// Adds [variant] to the dish, or replaces the one with the same id.
  /// Variants live inside the dish's `data` JSON, so this is just an update.
  static Future<void> saveVariant(String dishId, DishVariant variant) async {
    final dish = findById(dishId);
    if (dish == null) return;

    final variants = List<DishVariant>.from(dish.variants);
    final index = variants.indexWhere((v) => v.id == variant.id);
    if (index == -1) {
      variants.add(variant);
    } else {
      variants[index] = variant;
    }
    await updateDish(dish.copyWith(variants: variants));
  }

  static Future<void> deleteVariant(String dishId, String variantId) async {
    final dish = findById(dishId);
    if (dish == null) return;

    final variants =
        dish.variants.where((v) => v.id != variantId).toList();
    await updateDish(dish.copyWith(variants: variants));
  }

  static Future<void> deleteDish(String id) async {
    await _client.from(_table).delete().eq('id', id);
    _custom.removeWhere((d) => d.id == id);
    await _saveLocal();
  }

  static Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as List;
      _custom
        ..clear()
        ..addAll(decoded
            .map((e) => Dish.fromJson(Map<String, dynamic>.from(e as Map))));
    } catch (_) {
      // Corrupted cache — start fresh rather than crash on launch.
      _custom.clear();
    }
  }

  static Future<void> _saveLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode(_custom.map((d) => d.toJson()).toList()),
    );
  }
}
