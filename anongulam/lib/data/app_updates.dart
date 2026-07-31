import 'package:supabase_flutter/supabase_flutter.dart';

/// What a version check found.
class UpdateCheck {
  final String currentVersion;
  final String? latestVersion;
  final String? notes;

  /// True when the check could not reach Supabase — offline, usually.
  final bool failed;

  const UpdateCheck({
    required this.currentVersion,
    this.latestVersion,
    this.notes,
    this.failed = false,
  });

  bool get updateAvailable =>
      !failed &&
      latestVersion != null &&
      AppUpdates.isNewer(latestVersion!, currentVersion);
}

/// Checks whether a newer build has been published.
///
/// The latest version is read from the `app_config` table (key
/// `latest_version`), so releasing an update is one row edit in the Supabase
/// dashboard — no new build of this screen needed. A missing row or no network
/// simply means "nothing newer known", never an error the user has to act on.
class AppUpdates {
  AppUpdates._();

  /// Keep in step with `version:` in pubspec.yaml.
  static const String currentVersion = '1.0.0';
  static const String channel = 'Beta';

  static String get versionLabel => 'v$currentVersion — $channel';

  static Future<UpdateCheck> check() async {
    try {
      final row = await Supabase.instance.client
          .from('app_config')
          .select('value')
          .eq('key', 'latest_version')
          .maybeSingle();

      final value = row?['value'];
      if (value is! Map) {
        return const UpdateCheck(currentVersion: currentVersion);
      }

      return UpdateCheck(
        currentVersion: currentVersion,
        latestVersion: value['version'] as String?,
        notes: value['notes'] as String?,
      );
    } catch (_) {
      return const UpdateCheck(currentVersion: currentVersion, failed: true);
    }
  }

  /// Compares dotted version numbers: '1.2.0' is newer than '1.10' is not.
  /// Anything unparseable counts as not newer, so a typo in the dashboard
  /// cannot nag every user to update.
  static bool isNewer(String candidate, String against) {
    final a = _parts(candidate);
    final b = _parts(against);
    if (a.isEmpty || b.isEmpty) return false;

    for (var i = 0; i < (a.length > b.length ? a.length : b.length); i++) {
      final left = i < a.length ? a[i] : 0;
      final right = i < b.length ? b[i] : 0;
      if (left != right) return left > right;
    }
    return false;
  }

  static List<int> _parts(String version) {
    final parts = version.trim().split('.');
    final numbers = <int>[];
    for (final part in parts) {
      final n = int.tryParse(part.split('+').first);
      if (n == null) return const [];
      numbers.add(n);
    }
    return numbers;
  }
}
