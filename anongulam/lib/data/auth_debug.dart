import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Debug-only window into what the sign-in session is actually doing.
///
/// The app can look signed in while Supabase has already dropped the session,
/// and nothing on screen says why. This prints every auth event, when the
/// session expires, and — the important one — how far this device's clock is
/// from the server's.
///
/// That last number matters more than it sounds: Supabase decides a session is
/// expired by comparing `DateTime.now()` on *this device* against the expiry
/// the server stamped on the token. A clock that is ahead by more than the
/// token's lifetime (an hour by default) makes every freshly issued session
/// look expired the moment it arrives, so the app signs itself out seconds
/// after a successful sign-in — on any account, every time.
///
/// Nothing here runs in a release build.
class AuthDebug {
  AuthDebug._();

  /// Anything further off than this is a clock problem, not latency.
  static const _tolerance = Duration(minutes: 2);

  static void start() {
    if (!kDebugMode) return;

    // Supabase's own logs: "Session from recovery is expired", refresh
    // failures, storage errors. Normally silent.
    Logger.root.level = Level.ALL;
    Logger.root.onRecord.listen((record) {
      if (!record.loggerName.startsWith('supabase') &&
          !record.loggerName.startsWith('gotrue')) {
        return;
      }
      debugPrint('[${record.loggerName}] ${record.level.name}: '
          '${record.message}${record.error == null ? '' : ' — ${record.error}'}');
    });

    final auth = Supabase.instance.client.auth;
    auth.onAuthStateChange.listen(
      (state) => _report(state.event.name, state.session),
      // A failed token refresh arrives here rather than as an event.
      onError: (Object error) => debugPrint('[auth] stream error: $error'),
    );

    _report('startup', auth.currentSession);
  }

  static void _report(String event, Session? session) {
    if (session == null) {
      debugPrint('[auth] $event — no session');
      return;
    }

    final now = DateTime.now();
    final expiresAt = session.expiresAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(session.expiresAt! * 1000);
    final skew = _clockSkew(session.accessToken, now);

    debugPrint('[auth] $event user=${session.user.email} '
        'expires=${expiresAt?.toLocal()} now=$now '
        'expiredNow=${session.isExpired} '
        'clockOffBy=${skew == null ? 'unknown' : _describe(skew)}');

    if (skew != null && skew.abs() > _tolerance) {
      debugPrint('[auth] ⚠ This device\'s clock is ${_describe(skew)} away from '
          'the server\'s. Fix the system clock (Windows: Settings → Time & '
          'language → "Sync now"), otherwise Supabase treats every new session '
          'as already expired and signs the app out moments after sign-in.');
    }
  }

  /// How far this device's clock is from the server's, read from the token's
  /// own `iat` — the moment the server signed it, which is "now" as the server
  /// sees it. Positive means this device is running ahead.
  static Duration? _clockSkew(String accessToken, DateTime now) {
    try {
      final parts = accessToken.split('.');
      if (parts.length != 3) return null;

      final payload = jsonDecode(
              utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))))
          as Map<String, dynamic>;
      final issuedAt = (payload['iat'] as num?)?.toInt();
      if (issuedAt == null) return null;

      return now.toUtc().difference(
          DateTime.fromMillisecondsSinceEpoch(issuedAt * 1000, isUtc: true));
    } catch (_) {
      return null; // Not a JWT we can read; the other fields still help.
    }
  }

  static String _describe(Duration skew) {
    final ahead = !skew.isNegative;
    final gap = skew.abs();
    final text = gap.inMinutes < 1
        ? '${gap.inSeconds}s'
        : gap.inHours < 1
            ? '${gap.inMinutes}m'
            : '${gap.inHours}h ${gap.inMinutes % 60}m';
    return '$text ${ahead ? 'ahead' : 'behind'}';
  }
}
