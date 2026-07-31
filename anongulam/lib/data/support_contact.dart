import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_updates.dart';

/// The one place the support address lives, and the only way screens should
/// open a mail app.
///
/// Not every phone has a mail client set up, and on Android 11+ the launch is
/// refused outright unless the manifest declares the `mailto` query. Either way
/// the user should still end up with the address, so a failed launch falls back
/// to copying it to the clipboard instead of a dead button.
class SupportContact {
  SupportContact._();

  static const String email = 'ranziekirthcahulugan@gmail.com';

  /// Opens the phone's mail app with a pre-filled message to support.
  ///
  /// [subject] is prefixed with the app name so the inbox stays sortable, and
  /// the build version is appended to the body — it costs the user nothing and
  /// saves a round trip asking which version they are on.
  static Future<void> sendEmail(
    BuildContext context, {
    required String subject,
    String body = '',
  }) async {
    final fullBody = body.isEmpty
        ? '\n\n—\nAnong Ulam ${AppUpdates.versionLabel}'
        : '$body\n\n—\nAnong Ulam ${AppUpdates.versionLabel}';

    final uri = Uri.parse(
      'mailto:$email'
      '?subject=${Uri.encodeComponent('[Anong Ulam] $subject')}'
      '&body=${Uri.encodeComponent(fullBody)}',
    );

    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }

    if (opened || !context.mounted) return;
    await copyEmail(
      context,
      message: 'No mail app found — $email copied to clipboard.',
    );
  }

  /// Puts the address on the clipboard and says so.
  static Future<void> copyEmail(BuildContext context, {String? message}) async {
    await Clipboard.setData(const ClipboardData(text: email));
    if (!context.mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message ?? '$email copied to clipboard.'),
          duration: const Duration(seconds: 4),
        ),
      );
  }
}
