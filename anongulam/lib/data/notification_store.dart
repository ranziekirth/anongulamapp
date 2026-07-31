import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/dish_model.dart';
import 'app_settings.dart';

/// What a notification is about. The kind decides its icon, its wording and
/// which screen tapping it opens.
enum AppNotificationKind {
  /// The user saved a dish to their favorites.
  favorite,

  /// A dish this device had not seen before turned up in the dish list.
  newDish;

  static AppNotificationKind fromName(String? name) =>
      values.firstWhere((kind) => kind.name == name, orElse: () => newDish);
}

/// One line in the Recent list.
///
/// The dish name is stored on the notification rather than looked up when it is
/// drawn, so the line still reads correctly after the dish itself is deleted.
class AppNotification {
  final String id;
  final AppNotificationKind kind;
  final String dishId;
  final String dishName;
  final DateTime createdAt;
  final bool read;

  const AppNotification({
    required this.id,
    required this.kind,
    required this.dishId,
    required this.dishName,
    required this.createdAt,
    this.read = false,
  });

  AppNotification copyWith({bool? read}) => AppNotification(
        id: id,
        kind: kind,
        dishId: dishId,
        dishName: dishName,
        createdAt: createdAt,
        read: read ?? this.read,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'dishId': dishId,
        'dishName': dishName,
        'createdAt': createdAt.toIso8601String(),
        'read': read,
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String? ?? '',
      kind: AppNotificationKind.fromName(json['kind'] as String?),
      dishId: json['dishId'] as String? ?? '',
      dishName: json['dishName'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      read: json['read'] as bool? ?? false,
    );
  }

  /// "just now" / "2h ago" — short enough to sit under the message.
  String get relativeTime {
    final gap = DateTime.now().difference(createdAt);
    if (gap.inMinutes < 1) return 'just now';
    if (gap.inMinutes < 60) return '${gap.inMinutes}m ago';
    if (gap.inHours < 24) return '${gap.inHours}h ago';
    if (gap.inDays < 7) return '${gap.inDays}d ago';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }
}

/// The app's own notification feed: what the Menu → Notifications screen shows.
///
/// Two things make a notification — saving a dish to favorites, and a dish
/// being added to the app. Both are kept on the device in SharedPreferences;
/// there is no push service yet, so this is a feed the user reads inside the
/// app rather than something that arrives on the lock screen.
///
/// [AppSettings.notifications] is honoured here: with the master switch off
/// nothing is recorded, though new dishes are still marked as seen so turning
/// it back on does not dump a backlog.
class NotificationStore {
  NotificationStore._();

  static const _itemsKey = 'app_notifications';
  static const _seenDishesKey = 'app_notifications_seen_dishes';

  /// Enough history to scroll through without the saved copy growing forever.
  static const _maxItems = 40;

  /// Newest first — what the Recent list is built from.
  static final ValueNotifier<List<AppNotification>> items =
      ValueNotifier(const []);

  /// How many of [items] have not been opened yet. Drives the badge in Menu.
  static final ValueNotifier<int> unread = ValueNotifier(0);

  /// Reads the saved feed. Call once before runApp.
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_itemsKey);
      if (raw == null || raw.isEmpty) {
        _publish(const []);
        return;
      }
      final decoded = jsonDecode(raw) as List;
      _publish([
        for (final entry in decoded)
          AppNotification.fromJson(Map<String, dynamic>.from(entry as Map))
      ]);
    } catch (_) {
      // Corrupted feed — start empty rather than crash on launch.
      _publish(const []);
    }
  }

  // ── Recording ──────────────────────────────────────────────────────────────

  /// "Saved to favorites" — called when the heart on a dish is turned on.
  static Future<void> dishFavorited(Dish dish) =>
      _add([_entry(AppNotificationKind.favorite, dish)]);

  /// "New dish added" for a dish the admin just added on this device. Also
  /// marks it seen, so [syncNewDishes] does not announce it again next launch.
  static Future<void> dishAdded(Dish dish) async {
    await _rememberSeen([dish.id], append: true);
    await _add([_entry(AppNotificationKind.newDish, dish)]);
  }

  /// Announces dishes that were added to the app since this device last looked
  /// — that is how a normal user hears about what the admin added. Call after
  /// [DishStore.init] with everything the store loaded.
  ///
  /// The very first run only records what is already there: a fresh install
  /// should not open on a notification per existing dish.
  static Future<void> syncNewDishes(List<Dish> dishes) async {
    final ids = [for (final dish in dishes) dish.id];

    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getStringList(_seenDishesKey);
    await _rememberSeen(ids);
    if (seen == null) return;

    final known = seen.toSet();
    final fresh = [
      for (final dish in dishes)
        if (!known.contains(dish.id)) dish
    ];
    if (fresh.isEmpty) return;

    await _add([
      for (final dish in fresh) _entry(AppNotificationKind.newDish, dish)
    ]);
  }

  // ── Reading ────────────────────────────────────────────────────────────────

  static Future<void> markRead(String id) async {
    if (!items.value.any((item) => item.id == id && !item.read)) return;
    _publish([
      for (final item in items.value)
        item.id == id ? item.copyWith(read: true) : item
    ]);
    await _save();
  }

  static Future<void> markAllRead() async {
    if (unread.value == 0) return;
    _publish([for (final item in items.value) item.copyWith(read: true)]);
    await _save();
  }

  // ── Internals ──────────────────────────────────────────────────────────────

  static AppNotification _entry(AppNotificationKind kind, Dish dish) {
    final now = DateTime.now();
    return AppNotification(
      id: '${kind.name}_${dish.id}_${now.microsecondsSinceEpoch}',
      kind: kind,
      dishId: dish.id,
      dishName: dish.name,
      createdAt: now,
    );
  }

  /// Puts [fresh] at the top of the feed, newest first.
  static Future<void> _add(List<AppNotification> fresh) async {
    if (fresh.isEmpty || !AppSettings.notifications.value) return;
    _publish([...fresh.reversed, ...items.value].take(_maxItems).toList());
    await _save();
  }

  static void _publish(List<AppNotification> next) {
    items.value = next;
    unread.value = next.where((item) => !item.read).length;
  }

  static Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _itemsKey,
        jsonEncode([for (final item in items.value) item.toJson()]),
      );
    } catch (_) {
      // Worst case the feed is back to its last saved state after a restart.
    }
  }

  /// Records which dishes this device already knows about. Replaces the list by
  /// default, so deleted dishes drop out of it; [append] adds to it instead.
  static Future<void> _rememberSeen(List<String> ids,
      {bool append = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final next = append
          ? {...?prefs.getStringList(_seenDishesKey), ...ids}.toList()
          : ids;
      await prefs.setStringList(_seenDishesKey, next);
    } catch (_) {
      // Not fatal: at worst a dish is announced twice.
    }
  }
}
