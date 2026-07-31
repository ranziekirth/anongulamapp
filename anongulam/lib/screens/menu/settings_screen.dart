import 'package:flutter/material.dart';

import '../../data/app_cache.dart';
import '../../data/app_settings.dart';
import '../../data/app_strings.dart';
import '../../data/app_updates.dart';
import '../../data/sound_effects.dart';
import '../../theme/app_theme.dart';
import '../../widgets/menu_widgets.dart';
import 'change_password_screen.dart';
import 'delete_account_screen.dart';

/// Menu → Settings. Everything here is saved: the toggles persist across
/// launches, and the app-level rows do the work they describe.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // The language row changes every other line on this screen, so the screen
    // listens for it: this is a pushed route, and a pushed route does not
    // rebuild on its own when the app above it does.
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: AppSettings.language,
      builder: (context, language, _) => Scaffold(
        backgroundColor: AppTheme.primaryPale,
        appBar: AppBar(title: Text(tr('settings.title'))),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              SectionLabel(tr('menu.account')),
              MenuCard(items: [
                MenuItemData(
                  icon: Icons.lock_outline_rounded,
                  label: tr('settings.changePassword'),
                  subtitle: tr('settings.changePasswordSub'),
                  onTap: () {
                    SoundEffects.tap();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ChangePasswordScreen(),
                      ),
                    );
                  },
                ),
                MenuItemData(
                  icon: Icons.person_off_outlined,
                  label: tr('settings.deleteAccount'),
                  subtitle: tr('settings.deleteAccountSub'),
                  color: Colors.redAccent,
                  onTap: () {
                    SoundEffects.tap();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const DeleteAccountScreen(),
                      ),
                    );
                  },
                ),
              ]),
              SectionLabel(tr('settings.preferences')),
              ContentCard(
                children: [
                  ValueListenableBuilder<bool>(
                    valueListenable: AppSettings.notifications,
                    builder: (context, value, _) => SwitchTile(
                      icon: Icons.notifications_active_outlined,
                      label: tr('settings.pushNotifications'),
                      subtitle: tr('settings.pushNotificationsSub'),
                      value: value,
                      onChanged: (v) {
                        SoundEffects.tap();
                        AppSettings.notifications.set(v);
                      },
                    ),
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: AppSettings.soundEffects,
                    builder: (context, value, _) => SwitchTile(
                      icon: Icons.volume_up_outlined,
                      label: tr('settings.soundEffects'),
                      subtitle: tr('settings.soundEffectsSub'),
                      value: value,
                      onChanged: (v) async {
                        await AppSettings.soundEffects.set(v);
                        // Play it after saving, so switching on is audible
                        // straight away and switching off is silent.
                        SoundEffects.tap();
                      },
                    ),
                  ),
                ],
              ),
              SectionLabel(tr('settings.app')),
              MenuCard(items: [
                MenuItemData(
                  icon: Icons.language_rounded,
                  label: tr('settings.language'),
                  subtitle: language.label,
                  onTap: () => _pickLanguage(context),
                ),
                MenuItemData(
                  icon: Icons.cleaning_services_outlined,
                  label: tr('settings.clearCache'),
                  subtitle: tr('settings.clearCacheSub'),
                  onTap: () => _clearCache(context),
                ),
                MenuItemData(
                  icon: Icons.system_update_outlined,
                  label: tr('settings.checkUpdates'),
                  subtitle: 'You are on ${AppUpdates.versionLabel}',
                  onTap: () => _checkForUpdates(context),
                ),
              ]),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // ── Language ─────────────────────────────────────────────────────────────
  static Future<void> _pickLanguage(BuildContext context) async {
    SoundEffects.tap();
    final chosen = await showModalBottomSheet<AppLanguage>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            Text(
              tr('settings.language'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            for (final language in AppLanguage.values)
              RadioListTile<AppLanguage>(
                value: language,
                groupValue: AppSettings.language.value,
                activeColor: AppTheme.primary,
                title: Row(
                  children: [
                    Text(
                      language.label,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                    if (language == AppLanguage.taglish) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Default',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                subtitle: Text(
                  language.description,
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.textLight),
                ),
                onChanged: (value) => Navigator.of(sheetContext).pop(value),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );

    if (chosen == null || !context.mounted) return;
    SoundEffects.tap();
    // Picking the language already in use is not a change — say nothing.
    if (chosen == AppSettings.language.value) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);

    // Swapping the language redraws every screen, so hold the tap under a
    // spinner instead of letting the text change with nothing said about it.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  tr('settings.languageChanging'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await AppSettings.language.set(chosen);
    // Saving is near-instant; hold the spinner long enough to be read as work
    // being done rather than as a flicker.
    await Future<void>.delayed(const Duration(milliseconds: 600));

    navigator.pop(); // close the spinner
    SoundEffects.success();

    // Looked up after the change, so the confirmation itself is already in the
    // language that was just picked.
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                trFill('settings.languageChanged', {'language': chosen.label}),
              ),
            ),
          ],
        ),
      ));
  }

  // ── Clear cache ──────────────────────────────────────────────────────────
  static Future<void> _clearCache(BuildContext context) async {
    SoundEffects.tap();
    final size = await AppCache.size();
    if (!context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          tr('settings.clearCache'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'This frees about ${AppCache.formatBytes(size)} of temporary files '
          'and saved images.\n\nNothing you created is lost — the dish list is '
          'downloaded again right after.',
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              tr('common.cancel'),
              style: const TextStyle(color: AppTheme.textLight),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(tr('settings.clearCache')),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Clearing cache…')));

    try {
      final freed = await AppCache.clear();
      SoundEffects.success();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Cache cleared — ${AppCache.formatBytes(freed)} freed.'),
        ));
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(tr('common.tryAgain'))));
    }
  }

  // ── Check for updates ────────────────────────────────────────────────────
  static Future<void> _checkForUpdates(BuildContext context) async {
    SoundEffects.tap();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      ),
    );

    final result = await AppUpdates.check();
    if (!context.mounted) return;
    Navigator.of(context).pop(); // close the spinner

    final String title;
    final String message;
    if (result.failed) {
      title = 'Could not check';
      message = 'The update list could not be reached — you may be offline, '
          'or the app_config row has not been set up yet.\n\nYou are running '
          '${AppUpdates.versionLabel}.';
    } else if (result.updateAvailable) {
      title = 'Update available';
      message = 'Version ${result.latestVersion} is out — you are on '
          '${AppUpdates.currentVersion}.'
          '${result.notes != null ? '\n\n${result.notes}' : ''}';
    } else {
      title = 'You are up to date';
      message = 'You are running ${AppUpdates.versionLabel}, the latest '
          'version available.';
    }

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Text(message, style: const TextStyle(height: 1.5)),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(tr('common.close')),
          ),
        ],
      ),
    );
  }
}
