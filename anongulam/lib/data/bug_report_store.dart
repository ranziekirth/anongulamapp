import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_updates.dart';
import 'user_profile.dart';

/// One row of the `bug_reports` table.
///
/// Deliberately close to [FeedbackEntry] in shape — same reporter details, same
/// relative-time helper — because the admin lists for the two read alike. What
/// is different is that a bug carries the technical context (which phone, which
/// build) and a status the admin can move, and that a user may file as many as
/// they run into.
class BugReport {
  final String id;
  final String? userName;
  final String? userEmail;
  final String category;
  final String description;
  final String steps;
  final String device;
  final String appVersion;
  final String status;
  final DateTime createdAt;

  const BugReport({
    required this.id,
    required this.userName,
    required this.userEmail,
    required this.category,
    required this.description,
    required this.steps,
    required this.device,
    required this.appVersion,
    required this.status,
    required this.createdAt,
  });

  factory BugReport.fromRow(Map<String, dynamic> row) {
    return BugReport(
      id: row['id'].toString(),
      userName: _text(row['user_name']),
      userEmail: _text(row['user_email']),
      category: _text(row['category']) ?? 'Something else',
      description: _text(row['description']) ?? '',
      steps: _text(row['steps']) ?? '',
      device: _text(row['device']) ?? 'Unknown',
      appVersion: _text(row['app_version']) ?? '—',
      status: _text(row['status']) ?? BugReportStore.statusNew,
      createdAt:
          DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }

  bool get isResolved => status == BugReportStore.statusResolved;

  /// Best name we have for whoever reported this.
  String get displayName => userName ?? userEmail ?? 'Anonymous';

  /// First letter for the avatar circle in the admin list.
  String get initial => displayName[0].toUpperCase();

  /// Short id shown back to the reporter so they can quote it in an email.
  String get shortId => id.length <= 8 ? id : id.substring(0, 8);

  /// "2h ago" / "3d ago" — short enough to sit next to the name.
  String get relativeTime {
    final gap = DateTime.now().difference(createdAt);
    if (gap.inMinutes < 1) return 'just now';
    if (gap.inMinutes < 60) return '${gap.inMinutes}m ago';
    if (gap.inHours < 24) return '${gap.inHours}h ago';
    if (gap.inDays < 7) return '${gap.inDays}d ago';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }

  /// The whole report as plain text — used for the "send it by email instead"
  /// fallback and for copying a report out of the admin list.
  String get asText => [
        'Category: $category',
        '',
        'What happened:',
        description,
        if (steps.isNotEmpty) ...['', 'Steps to reproduce:', steps],
        '',
        'Device: $device',
        'App: $appVersion',
      ].join('\n');

  static String? _text(Object? value) {
    final text = value?.toString().trim();
    return (text == null || text.isEmpty) ? null : text;
  }
}

/// Reading and writing bug reports.
///
/// A report goes into Supabase so it survives the phone it was written on and
/// shows up in the admin's list. When that write fails — no signal, or the
/// table has not been created yet — the screen falls back to mailing it to
/// support, so a bug is never lost just because the database was unreachable.
///
/// Unlike feedback there is no one-per-account rule: someone who hits three
/// bugs should be able to report three bugs.
class BugReportStore {
  BugReportStore._();

  static const _table = 'bug_reports';
  static const _lastSeenKey = 'bug_reports_last_seen';

  static const String statusNew = 'new';
  static const String statusResolved = 'resolved';

  /// The buckets offered on the form. Free text is still where the detail
  /// lives; these only exist so the admin list can be skimmed.
  static const List<String> categories = [
    'App crashes or freezes',
    'Wrong or missing recommendations',
    'Photos not loading',
    'Login or account problem',
    'Layout looks broken',
    'Something else',
  ];

  /// How many reports arrived since the admin last opened the list.
  static final ValueNotifier<int> unread = ValueNotifier(0);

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

  /// Which phone the report came from. Kept to what `foundation` already knows
  /// so no extra plugin is needed — the platform is the part that actually
  /// splits bug reports apart.
  static String get device {
    if (kIsWeb) return 'Web browser';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.iOS:
        return 'iOS';
      case TargetPlatform.windows:
        return 'Windows';
      case TargetPlatform.macOS:
        return 'macOS';
      case TargetPlatform.linux:
        return 'Linux';
      default:
        return 'Unknown';
    }
  }

  static String get appVersion => AppUpdates.versionLabel;

  // ── Sending ────────────────────────────────────────────────────────────────

  /// Files a bug report for the signed-in user.
  ///
  /// Throws [BugReportException] with a message worth showing when the row
  /// cannot be written — the caller is expected to offer the email fallback at
  /// that point.
  static Future<BugReport> submit({
    required String category,
    required String description,
    String steps = '',
  }) async {
    final user = _user;
    if (user == null) {
      throw const BugReportException(
        'You need to be signed in to send a bug report.',
      );
    }

    try {
      final row = await _client
          .from(_table)
          .insert({
            'user_id': user.id,
            'user_name': UserProfile.username.value,
            'user_email': user.email,
            'category': category,
            'description': description.trim(),
            'steps': steps.trim(),
            'device': device,
            'app_version': appVersion,
            'status': statusNew,
          })
          .select()
          .single();

      return BugReport.fromRow(row);
    } on PostgrestException catch (error) {
      throw BugReportException(error.message);
    } catch (_) {
      throw const BugReportException(
        'Could not send your report. Check your connection and try again.',
      );
    }
  }

  /// Everything the signed-in user has reported, newest first. Non-admins only
  /// ever get their own rows back — that is enforced by the table's policies,
  /// not here.
  static Future<List<BugReport>> mine() async {
    final user = _user;
    if (user == null) return const [];

    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return [for (final row in rows) BugReport.fromRow(row)];
  }

  // ── Reading (admin) ────────────────────────────────────────────────────────

  /// Every user's reports, newest first.
  static Future<List<BugReport>> fetchAll() async {
    final rows =
        await _client.from(_table).select().order('created_at', ascending: false);
    return [for (final row in rows) BugReport.fromRow(row)];
  }

  /// Moves a report between "new" and "resolved". Admin-only at the database.
  static Future<BugReport> setStatus(String id, String status) async {
    try {
      final row = await _client
          .from(_table)
          .update({'status': status})
          .eq('id', id)
          .select()
          .single();
      return BugReport.fromRow(row);
    } on PostgrestException catch (error) {
      throw BugReportException(error.message);
    } catch (_) {
      throw const BugReportException('Could not update this report.');
    }
  }

  // ── Unread tracking ────────────────────────────────────────────────────────

  /// Starts counting reports the admin has not read yet, and listens for new
  /// ones. Does nothing for a normal account. Safe to call more than once.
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
            callback: (_) => unread.value = unread.value + 1,
          )
          .subscribe();
    } catch (_) {
      // Realtime unavailable — the count still refreshes when the Menu tab is
      // opened, so the badge is late rather than missing.
      _channel = null;
    }
  }

  /// Drops the subscription and clears the badge — called on sign-out.
  static Future<void> stopAdminWatch() async {
    final channel = _channel;
    _channel = null;
    unread.value = 0;
    if (channel == null) return;
    try {
      await _client.removeChannel(channel);
    } catch (_) {
      // Already gone.
    }
  }

  /// Re-counts reports newer than the last time the admin opened the list.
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

  /// Called when the admin opens the list — everything up to now has been seen.
  static Future<void> markAllRead() async {
    unread.value = 0;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _lastSeenKey, DateTime.now().toUtc().toIso8601String());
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

/// Something went wrong filing a bug report, with a message worth showing.
class BugReportException implements Exception {
  final String message;

  const BugReportException(this.message);

  @override
  String toString() => message;
}
