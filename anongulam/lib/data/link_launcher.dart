import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';

/// The one place the app opens a link an admin typed in — video references and
/// anything else pasted into a dish.
///
/// Admins paste links in whatever shape they copied them ("youtu.be/…",
/// "www.tiktok.com/…"), so the raw text is normalised to a real https URL
/// before anything is launched. Leaving the app is a surprise worth asking
/// about first, so the user always gets a confirmation dialog naming the app
/// they are about to be sent to. If no app can take the link, the URL lands on
/// the clipboard instead of the tap doing nothing.
class LinkLauncher {
  LinkLauncher._();

  /// Turns admin-typed text into a launchable URL, or null if it can't be one.
  static Uri? _normalize(String raw) {
    var value = raw.trim();
    if (value.isEmpty) return null;

    // No scheme typed ("www.youtube.com/…") — assume https rather than
    // handing url_launcher a relative URI it will refuse.
    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*:').hasMatch(value)) {
      value = 'https://$value';
    }

    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) return null;
    return uri;
  }

  /// Friendly name for the confirmation dialog — the app the link belongs to
  /// when we recognise it, the bare domain otherwise.
  static String _targetName(Uri uri) {
    final host = uri.host.toLowerCase().replaceFirst('www.', '');

    if (host.contains('youtube') || host.contains('youtu.be')) return 'YouTube';
    if (host.contains('tiktok')) return 'TikTok';
    if (host.contains('facebook') ||
        host.contains('fb.watch') ||
        host.contains('fb.me')) {
      return 'Facebook';
    }
    if (host.contains('instagram')) return 'Instagram';
    return host;
  }

  /// Asks first, then hands the link to the phone.
  static Future<void> open(BuildContext context, String rawUrl) async {
    final uri = _normalize(rawUrl);
    if (uri == null) {
      _snack(context, "That link doesn't look valid.");
      return;
    }

    final target = _targetName(uri);
    final confirmed = await _confirm(context, uri, target);
    if (confirmed != true || !context.mounted) return;

    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }

    // Some devices have no app registered for the link but do have a browser
    // the platform can pick on its own.
    if (!opened) {
      try {
        opened = await launchUrl(uri, mode: LaunchMode.platformDefault);
      } catch (_) {
        opened = false;
      }
    }

    if (opened || !context.mounted) return;

    await Clipboard.setData(ClipboardData(text: uri.toString()));
    if (!context.mounted) return;
    _snack(context, 'Could not open $target — link copied to clipboard.');
  }

  static Future<bool?> _confirm(BuildContext context, Uri uri, String target) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.open_in_new_rounded, color: AppTheme.primary, size: 22),
            SizedBox(width: 10),
            Text('Leaving the app',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This link opens $target outside Anong Ulam. Continue?',
              style: const TextStyle(
                color: AppTheme.textMedium,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                uri.toString(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textLight,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textLight)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Okay',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  static void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppTheme.primary,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
  }
}
