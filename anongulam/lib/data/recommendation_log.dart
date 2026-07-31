import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/dish_model.dart';
import 'match_engine.dart';

/// Records what the recommender showed and what the user opened afterwards.
///
/// Every dial in [MatchEngine] — the 40/25/20/15 weights,
/// [MatchEngine.anyMatchCredit], [MatchEngine.matchThreshold],
/// [MatchEngine.diversitySlack] — is currently a guess. These rows are what
/// replace the guesses: if users routinely scroll past the top pick to open
/// the fourth result, the weighting is wrong and the data will show it.
///
/// Logging is best-effort by design. It never blocks the UI, never awaits
/// before navigation, and never throws — a lost log line is not worth a
/// slower screen, let alone a crash. Rows that fail to upload wait in local
/// storage and go out on the next launch.
class RecommendationLog {
  static const _table = 'recommendation_events';
  static const _pendingKey = 'pending_recommendation_events';

  /// Cap on locally queued rows. Analytics is never worth unbounded storage
  /// on a user's phone, so the oldest are dropped first.
  static const _maxPending = 200;

  /// Only the visible end of a long result list is worth recording — nobody
  /// scrolls to the 60th dish, so its rank tells us nothing.
  static const _maxLoggedResults = 20;

  static final _random = Random();

  /// Null when signed out, or when Supabase isn't initialised (tests).
  static String? get _userId {
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  /// Records one run of the recommender.
  ///
  /// Returns immediately with the new event's id so the caller can navigate
  /// without waiting on the network; the upload happens in the background.
  /// Pass the id to [dishOpened] to tie a tap back to what produced it.
  static String recommendationShown({
    required Preferences prefs,
    required MatchResult result,
  }) {
    final id = _newId();
    _send(id, 'shown', buildShownPayload(prefs: prefs, result: result));
    return id;
  }

  /// The half that makes the data worth having: which dish the user actually
  /// chose, and where it sat in the list we gave them.
  static void dishOpened({
    required String? recommendationId,
    required Dish dish,
    required int rank,
    required String section,
  }) {
    _send(_newId(), 'opened', {
      'recommendationId': recommendationId,
      'dishId': dish.id,
      'dishName': dish.name,
      'rank': rank,
      'pct': dish.matchPercentage.round(),
      'section': section,
    });
  }

  /// Body of a 'shown' event. Separated out so the shape can be tested
  /// without a live Supabase connection.
  static Map<String, dynamic> buildShownPayload({
    required Preferences prefs,
    required MatchResult result,
  }) {
    final ranked = result.ranked;
    return {
      'selections': {
        for (final category in PreferenceCategory.values)
          if (prefs.selectionsFor(category).isNotEmpty)
            category.name: prefs.selectionsFor(category),
      },
      'hard': [for (final category in prefs.hard) category.name],
      'relaxed': [for (final category in result.relaxed) category.name],
      'catalogSize': result.catalogSize,
      'matchCount': result.matches.length,
      'nearMissCount': result.nearMisses.length,
      'excludedCount': result.excluded.length,
      'topPickId': result.topPick?.id,
      'results': [
        for (var i = 0; i < ranked.length && i < _maxLoggedResults; i++)
          {
            'dishId': ranked[i].id,
            'rank': i,
            'pct': ranked[i].matchPercentage.round(),
          },
      ],
    };
  }

  /// Uploads anything that failed to send earlier. Safe to call on startup —
  /// it does nothing when the queue is empty and gives up quietly otherwise.
  static Future<void> flushPending() async {
    try {
      final store = await SharedPreferences.getInstance();
      final pending = store.getStringList(_pendingKey) ?? const [];
      if (pending.isEmpty) return;

      final rows = [
        for (final raw in pending) jsonDecode(raw) as Map<String, dynamic>,
      ];
      await Supabase.instance.client.from(_table).insert(rows);
      await store.remove(_pendingKey);
    } catch (_) {
      // Still offline, or the table isn't there yet. They keep for next time.
    }
  }

  static void _send(String id, String type, Map<String, dynamic> data) {
    unawaited(_insert({
      'id': id,
      'user_id': _userId,
      'event_type': type,
      'data': data,
    }));
  }

  static Future<void> _insert(Map<String, dynamic> row) async {
    try {
      await Supabase.instance.client.from(_table).insert(row);
    } catch (_) {
      await _queue(row);
    }
  }

  static Future<void> _queue(Map<String, dynamic> row) async {
    try {
      final store = await SharedPreferences.getInstance();
      final pending = List<String>.of(store.getStringList(_pendingKey) ?? []);
      pending.add(jsonEncode(row));
      if (pending.length > _maxPending) {
        pending.removeRange(0, pending.length - _maxPending);
      }
      await store.setStringList(_pendingKey, pending);
    } catch (_) {
      // Out of options. Dropping one analytics row is the right trade.
    }
  }

  static String _newId() {
    final suffix = _random.nextInt(0xFFFFFF).toRadixString(16);
    return 'rec_${DateTime.now().microsecondsSinceEpoch}_$suffix';
  }
}
