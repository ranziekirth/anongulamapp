import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/dish_model.dart';
import 'dish_store.dart';

/// A saved dish, resolved back to something the app can show.
class FavoriteEntry {
  /// The dish itself. For a variant this is the [Dish]-shaped view of it, the
  /// same one the detail screen is given.
  final Dish dish;

  /// Name of the parent dish when this favorite is a variant, else null — what
  /// the detail screen's `variantOf` wants.
  final String? variantOf;

  const FavoriteEntry({required this.dish, this.variantOf});

  bool get isVariant => variantOf != null;
}

/// The dishes the signed-in user tapped the heart on.
///
/// Rows live in the Supabase `favorites` table, so favorites follow the account
/// to any device. A per-account copy is kept in SharedPreferences as well, so
/// the list is there immediately on launch and still readable offline.
///
/// Only the id is saved. The dish is read back from [DishStore], which is what
/// makes a favorite always show the dish's current photo and details, and lets
/// a deleted dish simply drop off the list. Variants are saved under the
/// composite `parentId#variantId` that [Dish.asVariant] gives them.
class FavoriteStore {
  FavoriteStore._();

  static const _table = 'favorites';

  /// Cache key per account — signing in as someone else must not show the
  /// previous user's favorites, not even for the moment before the fetch lands.
  static String _cacheKey(String userId) => 'favorites_$userId';

  /// Ids of saved dishes, newest first.
  static final ValueNotifier<List<String>> ids = ValueNotifier(const []);

  static SupabaseClient get _client => Supabase.instance.client;

  static User? get _user {
    try {
      final auth = _client.auth;
      // Falls back to the session's own user: just after a token refresh, or a
      // session restored on launch, the session is there a moment before
      // `currentUser` is filled in.
      return auth.currentUser ?? auth.currentSession?.user;
    } catch (_) {
      return null; // Supabase not initialised (tests).
    }
  }

  /// The account to write as, recovering the session if the app thinks it is
  /// signed out.
  ///
  /// An access token that expired while the app was backgrounded, or while the
  /// phone had no network, reads exactly like being signed out — nothing sends
  /// the user back to the login screen, so the app still looks signed in.
  /// Renewing it silently is far better than telling a signed-in user to sign
  /// in. Only called for an action the user asked for, never on startup, so
  /// this cannot loop with the auth listener in [init].
  static Future<User?> _requireUser() async {
    final user = _user;
    if (user != null) return user;

    try {
      final response = await _client.auth.refreshSession();
      return response.user ?? _user;
    } catch (_) {
      return null; // Genuinely signed out.
    }
  }

  /// Loads the account's favorites and keeps them in step with sign-in and
  /// sign-out. Call once before runApp.
  static Future<void> init() async {
    try {
      _client.auth.onAuthStateChange.listen((_) => refresh());
    } catch (_) {
      // No auth to follow; refresh below still handles the signed-out case.
    }
    await refresh();
  }

  /// Re-reads the current account's favorites: the cached copy first so the
  /// list is on screen immediately, then the server's, which wins.
  static Future<void> refresh() async {
    final user = _user;
    if (user == null) {
      ids.value = const [];
      return;
    }

    ids.value = await _readCache(user.id);

    try {
      final rows = await _client
          .from(_table)
          .select('dish_id')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      final saved = [for (final row in rows) row['dish_id'] as String];
      ids.value = saved;
      await _writeCache(user.id, saved);
    } catch (_) {
      // Offline, or not allowed to read — the cached list stands.
    }
  }

  static bool isFavorite(String dishId) => ids.value.contains(dishId);

  /// Saves or unsaves [dishId]. Returns true when it ended up saved.
  ///
  /// The list is updated before the write so the heart fills in straight away;
  /// if the write fails the change is rolled back and a [FavoritesException] is
  /// thrown, rather than leaving a heart that lies about what was saved.
  static Future<bool> toggle(String dishId) async {
    final user = await _requireUser();
    if (user == null) {
      throw const FavoritesException(
          'Your session has expired. Sign in again to save favorites.');
    }

    final previous = ids.value;
    final saved = !isFavorite(dishId);
    final next = List<String>.from(previous)..remove(dishId);
    if (saved) next.insert(0, dishId);
    ids.value = next;

    try {
      if (saved) {
        // `ignoreDuplicates` makes this "insert if it is not already there":
        // the dish may have been hearted on another device, and re-saving it
        // should do nothing. A plain upsert would instead try to *update* the
        // existing row, which the favorites policies deliberately do not allow.
        await _client.from(_table).upsert(
          {'user_id': user.id, 'dish_id': dishId},
          ignoreDuplicates: true,
        );
      } else {
        await _client
            .from(_table)
            .delete()
            .eq('user_id', user.id)
            .eq('dish_id', dishId);
      }
    } on PostgrestException catch (error) {
      ids.value = previous;
      throw FavoritesException(_databaseMessage(error, saving: saved));
    } catch (_) {
      ids.value = previous;
      throw FavoritesException(
        saved
            ? 'Could not save it to your favorites. Check your connection.'
            : 'Could not remove it from your favorites. Check your connection.',
      );
    }

    await _writeCache(user.id, next);
    return saved;
  }

  /// The saved dishes that still exist, newest first. A favorite whose dish or
  /// variant has since been deleted is left out.
  static List<FavoriteEntry> entries() =>
      ids.value.map(resolve).whereType<FavoriteEntry>().toList();

  /// Reads one saved id back into a dish. Ids are either a dish id or the
  /// `parentId#variantId` of a variant.
  static FavoriteEntry? resolve(String id) {
    final separator = id.indexOf('#');
    if (separator == -1) {
      final dish = DishStore.findById(id);
      return dish == null ? null : FavoriteEntry(dish: dish);
    }

    final parent = DishStore.findById(id.substring(0, separator));
    if (parent == null) return null;

    final variantId = id.substring(separator + 1);
    final index = parent.variants.indexWhere((v) => v.id == variantId);
    if (index == -1) return null;

    return FavoriteEntry(
      dish: parent.asVariant(parent.variants[index]),
      variantOf: parent.name,
    );
  }

  /// Turns a database refusal into something that says what to do about it,
  /// rather than blaming the connection for a setup problem.
  static String _databaseMessage(PostgrestException error,
      {required bool saving}) {
    switch (error.code) {
      case '42P01': // undefined_table
        return 'The favorites table is missing. Run supabase_setup.sql in the '
            'Supabase SQL editor.';
      case '42501': // RLS refused the row
        return 'Supabase would not accept the favorite. Re-run the favorites '
            'policies in supabase_setup.sql.';
      default:
        return '${saving ? 'Could not save' : 'Could not remove'}: '
            '${error.message}';
    }
  }

  static Future<List<String>> _readCache(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_cacheKey(userId)) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _writeCache(String userId, List<String> saved) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_cacheKey(userId), saved);
    } catch (_) {
      // The server copy is the real one; a stale cache costs one fetch.
    }
  }
}

/// A favorite could not be saved or removed, with a message worth showing.
class FavoritesException implements Exception {
  final String message;

  const FavoritesException(this.message);

  @override
  String toString() => message;
}
