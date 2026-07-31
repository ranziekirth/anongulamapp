import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'user_profile.dart';

/// One row of the `app_feedback` table — a rating plus an optional comment,
/// with enough of the sender's details for the admin list to be readable
/// without a second lookup.
class FeedbackEntry {
  final String id;
  final String? userName;
  final String? userEmail;
  final int rating;
  final String comment;
  final DateTime createdAt;

  const FeedbackEntry({
    required this.id,
    required this.userName,
    required this.userEmail,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory FeedbackEntry.fromRow(Map<String, dynamic> row) {
    return FeedbackEntry(
      id: row['id'].toString(),
      userName: _text(row['user_name']),
      userEmail: _text(row['user_email']),
      rating: (row['rating'] as num?)?.toInt() ?? 0,
      comment: _text(row['comment']) ?? '',
      createdAt:
          DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }

  /// Best name we have for whoever sent this.
  String get displayName => userName ?? userEmail ?? 'Anonymous';

  /// First letter for the avatar circle in the admin list. [displayName] is
  /// never blank — blank fields are read as missing — so this is always safe.
  String get initial => displayName[0].toUpperCase();

  /// "2h ago" / "3d ago" — short enough to sit next to the name.
  String get relativeTime {
    final gap = DateTime.now().difference(createdAt);
    if (gap.inMinutes < 1) return 'just now';
    if (gap.inMinutes < 60) return '${gap.inMinutes}m ago';
    if (gap.inHours < 24) return '${gap.inHours}h ago';
    if (gap.inDays < 7) return '${gap.inDays}d ago';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }

  static String? _text(Object? value) {
    final text = value?.toString().trim();
    return (text == null || text.isEmpty) ? null : text;
  }
}

/// Reading and writing app feedback.
///
/// Users get one row each — the unique index on `user_id` is what enforces
/// that, so a second submission fails at the database even if the app's own
/// check was somehow skipped (see supabase_setup.sql).
///
/// For admins this also keeps a live count of feedback that arrived since they
/// last opened the list. [unread] drives the red dot in the Menu, and
/// [incoming] fires once per new row so the shell can show its popup.
class FeedbackStore {
  FeedbackStore._();

  static const _table = 'app_feedback';
  static const _lastSeenKey = 'feedback_last_seen';

  /// Cached "this account already sent feedback" flag, so the form does not
  /// flash into view before the network answers.
  static String _submittedKey(String userId) => 'feedback_sent_$userId';

  /// How many rows arrived since the admin last opened the feedback list.
  static final ValueNotifier<int> unread = ValueNotifier(0);

  /// The newest row that arrived while the admin was using the app. Set to
  /// null again once the popup announcing it has been dismissed.
  static final ValueNotifier<FeedbackEntry?> incoming = ValueNotifier(null);

  static RealtimeChannel? _channel;

  static SupabaseClient get _client => Supabase.instance.client;

  static User? get _user {
    try {
      return _client.auth.currentUser;
    } catch (_) {
      return null; // Supabase not initialised (tests).
    }
  }

  static bool get isAdmin => _user?.userMetadata?['role'] == 'admin';

  // ── Sending ────────────────────────────────────────────────────────────────

  /// Saves the signed-in user's one piece of feedback.
  ///
  /// Throws [FeedbackAlreadySentException] when the account already has a row —
  /// either because this device remembered it, or because the database refused
  /// the duplicate.
  static Future<FeedbackEntry> submit({
    required int rating,
    required String comment,
  }) async {
    final user = _user;
    if (user == null) {
      throw const FeedbackException('You need to be signed in to send feedback.');
    }

    try {
      final row = await _client
          .from(_table)
          .insert({
            'user_id': user.id,
            'user_name': UserProfile.username.value,
            'user_email': user.email,
            'rating': rating,
            'comment': comment.trim(),
          })
          .select()
          .single();

      await _rememberSubmitted(user.id, true);
      return FeedbackEntry.fromRow(row);
    } on PostgrestException catch (error) {
      // 23505 = unique violation, i.e. this account already sent feedback.
      if (error.code == '23505') {
        await _rememberSubmitted(user.id, true);
        throw const FeedbackAlreadySentException();
      }
      throw FeedbackException(error.message);
    }
  }

  /// The signed-in user's own feedback, or null when they have not sent any.
  static Future<FeedbackEntry?> mine() async {
    final user = _user;
    if (user == null) return null;

    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', user.id)
        .limit(1);

    final entry = rows.isEmpty ? null : FeedbackEntry.fromRow(rows.first);
    await _rememberSubmitted(user.id, entry != null);
    return entry;
  }

  /// What this device last knew about whether the account has sent feedback.
  /// Used only to pick the first screen to draw — [mine] is the real answer.
  static Future<bool> cachedSubmitted() async {
    final user = _user;
    if (user == null) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_submittedKey(user.id)) ?? false;
  }

  static Future<void> _rememberSubmitted(String userId, bool sent) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_submittedKey(userId), sent);
    } catch (_) {
      // A missing cache only costs one extra query next time.
    }
  }

  // ── Reading (admin) ────────────────────────────────────────────────────────

  /// Every user's feedback, newest first. Only admins are allowed to read
  /// past their own row, so this returns a single entry for anyone else.
  static Future<List<FeedbackEntry>> fetchAll() async {
    final rows =
        await _client.from(_table).select().order('created_at', ascending: false);
    return [for (final row in rows) FeedbackEntry.fromRow(row)];
  }

  // ── Unread tracking ────────────────────────────────────────────────────────

  /// Starts listening for new feedback and counts what is already unread.
  /// Does nothing for non-admin accounts. Safe to call more than once.
  static Future<void> startAdminWatch() async {
    if (!isAdmin || _channel != null) return;

    await refreshUnread();

    try {
      _channel = _client
          .channel('public:$_table')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: _table,
            callback: (payload) => _onInserted(payload.newRecord),
          )
          .subscribe();
    } catch (_) {
      // Realtime unavailable — the count still refreshes when the Menu tab is
      // opened, so the dot is late rather than missing.
      _channel = null;
    }
  }

  /// Drops the realtime subscription and clears the badge — called on sign-out.
  static Future<void> stopAdminWatch() async {
    final channel = _channel;
    _channel = null;
    unread.value = 0;
    incoming.value = null;
    if (channel == null) return;
    try {
      await _client.removeChannel(channel);
    } catch (_) {
      // Already gone.
    }
  }

  static void _onInserted(Map<String, dynamic> row) {
    try {
      final entry = FeedbackEntry.fromRow(row);
      unread.value = unread.value + 1;
      incoming.value = entry;
    } catch (_) {
      // Malformed payload — the count is refreshed on the next open anyway.
    }
  }

  /// Re-counts feedback newer than the last time the admin opened the list.
  /// This is the fallback for whenever the realtime message never arrived.
  static Future<void> refreshUnread() async {
    if (!isAdmin) return;
    try {
      final since = await _lastSeen();
      var query = _client.from(_table).select('id');
      if (since != null) {
        query = query.gt('created_at', since.toUtc().toIso8601String());
      }
      final rows = await query;
      unread.value = rows.length;
    } catch (_) {
      // Offline: keep whatever count we had rather than wrongly clearing it.
    }
  }

  /// Called when the admin opens the feedback list — everything up to now has
  /// been seen.
  static Future<void> markAllRead() async {
    unread.value = 0;
    incoming.value = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastSeenKey, DateTime.now().toUtc().toIso8601String());
    } catch (_) {
      // Worst case the badge comes back after a restart.
    }
  }

  static Future<DateTime?> _lastSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_lastSeenKey);
      return raw == null ? null : DateTime.tryParse(raw);
    } catch (_) {
      return null;
    }
  }
}

/// Something went wrong sending feedback, with a message worth showing.
class FeedbackException implements Exception {
  final String message;

  const FeedbackException(this.message);

  @override
  String toString() => message;
}

/// The account already has feedback on file.
class FeedbackAlreadySentException extends FeedbackException {
  const FeedbackAlreadySentException()
      : super('You have already sent your feedback. Salamat!');
}
