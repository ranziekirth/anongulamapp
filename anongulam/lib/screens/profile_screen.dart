import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/app_strings.dart';
import '../data/app_updates.dart';
import '../data/bug_report_store.dart';
import '../data/favorite_store.dart';
import '../data/feedback_store.dart';
import '../data/notification_store.dart';
import '../data/user_profile.dart';
import '../theme/app_theme.dart';
import '../widgets/dish_image.dart';
import '../widgets/menu_widgets.dart';
import '../widgets/user_avatar.dart';
import 'dish_detail_screen.dart';
import 'login_screen.dart';
import 'menu/about_screen.dart';
import 'menu/admin_banners_screen.dart';
import 'menu/admin_bug_reports_screen.dart';
import 'menu/admin_feedback_screen.dart';
import 'menu/favorites_screen.dart';
import 'menu/feedback_screen.dart';
import 'menu/help_faq_screen.dart';
import 'menu/notifications_screen.dart';
import 'menu/privacy_policy_screen.dart';
import 'menu/profile_details_screen.dart';
import 'menu/settings_screen.dart';

/// Menu tab: the signed-in user's profile card, saved dishes and app settings.
///
/// Each row opens its own screen under `screens/menu/` — the layout pieces they
/// share live in `widgets/menu_widgets.dart`.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // The same row leads to two different screens: users write feedback here,
    // admins read it.
    final isAdmin = FeedbackStore.isAdmin;

    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: Text(tr('menu.title'))),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _ProfileCard(),
            Row(
              children: [
                Expanded(child: SectionLabel(tr('menu.favorites'))),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: TextButton(
                    onPressed: () => _open(context, const FavoritesScreen()),
                    child: Text(
                      tr('menu.seeAll'),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const _FavoritesRow(),
            SectionLabel(tr('menu.account')),
            MenuCard(items: [
              MenuItemData(
                icon: Icons.person_outline_rounded,
                label: tr('menu.profile'),
                subtitle: tr('menu.profileSub'),
                onTap: () => _open(context, const ProfileDetailsScreen()),
              ),
              MenuItemData(
                icon: Icons.settings_outlined,
                label: tr('menu.settings'),
                subtitle: tr('menu.settingsSub'),
                onTap: () => _open(context, const SettingsScreen()),
              ),
              MenuItemData(
                icon: Icons.notifications_outlined,
                label: tr('menu.notifications'),
                subtitle: tr('menu.notificationsSub'),
                trailing: _UnreadBadge(source: NotificationStore.unread),
                onTap: () => _open(context, const NotificationsScreen()),
              ),
            ]),
            SectionLabel(tr('menu.info')),
            MenuCard(items: [
              MenuItemData(
                icon: Icons.info_outline_rounded,
                label: tr('menu.about'),
                subtitle: tr('menu.aboutSub'),
                onTap: () => _open(context, const AboutScreen()),
              ),
              MenuItemData(
                icon: Icons.privacy_tip_outlined,
                label: tr('menu.privacy'),
                subtitle: tr('menu.privacySub'),
                onTap: () => _open(context, const PrivacyPolicyScreen()),
              ),
              MenuItemData(
                icon: Icons.help_outline_rounded,
                label: tr('menu.help'),
                subtitle: tr('menu.helpSub'),
                onTap: () => _open(context, const HelpFaqScreen()),
              ),
              MenuItemData(
                icon: Icons.rate_review_outlined,
                label: isAdmin ? 'User Feedback' : tr('menu.feedback'),
                subtitle: isAdmin
                    ? 'Read what users are saying'
                    : tr('menu.feedbackSub'),
                trailing:
                    isAdmin ? _UnreadBadge(source: FeedbackStore.unread) : null,
                onTap: () => _open(
                  context,
                  isAdmin ? const AdminFeedbackScreen() : const FeedbackScreen(),
                ),
              ),
              // Users reach the bug form through Help & FAQ; the admin gets a
              // shortcut straight to the list, with its own unread count.
              if (isAdmin)
                MenuItemData(
                  icon: Icons.bug_report_outlined,
                  label: 'Bug Reports',
                  subtitle: 'See what users have reported',
                  trailing: _UnreadBadge(source: BugReportStore.unread),
                  onTap: () => _open(context, const AdminBugReportsScreen()),
                ),
              if (isAdmin)
                MenuItemData(
                  icon: Icons.photo_library_outlined,
                  label: 'Home Banners',
                  subtitle: 'Change the images that scroll on Home',
                  onTap: () => _open(context, const AdminBannersScreen()),
                ),
            ]),
            const SizedBox(height: 8),
            MenuCard(items: [
              MenuItemData(
                icon: Icons.logout_rounded,
                label: tr('menu.logout'),
                subtitle: tr('menu.logoutSub'),
                color: Colors.redAccent,
                onTap: () => _confirmLogout(context),
              ),
            ]),
            const SizedBox(height: 20),
            Center(
              child: Column(
                children: [
                  Text(
                    tr('menu.tagline'),
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textLight),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Anong Ulam ${AppUpdates.versionLabel}',
                    style: const TextStyle(
                        fontSize: 11, color: AppTheme.textLight),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  static void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  static Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          tr('menu.logout'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(tr('menu.logoutConfirm')),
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
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              tr('menu.logout'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    // Drop the admin subscriptions and their badges before the session goes —
    // the next account to sign in should not inherit either.
    await FeedbackStore.stopAdminWatch();
    await BugReportStore.stopAdminWatch();
    await Supabase.instance.client.auth.signOut();
    if (!context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Unread badge on the Notifications row, and on the admin's Feedback and Bug
// Reports rows: how much has arrived since that list was last read. Hidden
// entirely at zero, so a quiet inbox looks like every other row.
// ─────────────────────────────────────────────────────────────────────────────
class _UnreadBadge extends StatelessWidget {
  /// The store's own counter — [NotificationStore.unread],
  /// [FeedbackStore.unread] or [BugReportStore.unread].
  final ValueListenable<int> source;

  const _UnreadBadge({required this.source});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: source,
      builder: (context, unread, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (unread > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFE53935),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                unread > 99 ? '99+' : '$unread new',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Icon(Icons.chevron_right_rounded, color: Colors.grey[400], size: 20),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Profile card — shows the signed-in Supabase user.
// ─────────────────────────────────────────────────────────────────────────────
class _ProfileCard extends StatelessWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final isAdmin = user?.userMetadata?['role'] == 'admin';

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primary, AppTheme.primaryDark],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          UserAvatar(
            size: 66,
            backgroundColor: Colors.white.withOpacity(0.2),
            border: Border.all(
              color: Colors.white.withOpacity(0.45),
              width: 2,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ValueListenableBuilder<String?>(
                  valueListenable: UserProfile.username,
                  builder: (context, name, _) => Text(
                    name ?? tr('menu.guest'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user?.email ?? tr('menu.notSignedIn'),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                if (isAdmin) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: Colors.white.withOpacity(0.3)),
                    ),
                    child: const Text(
                      'Admin',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Favorites row
// ─────────────────────────────────────────────────────────────────────────────
class _FavoritesRow extends StatelessWidget {
  const _FavoritesRow();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<String>>(
      valueListenable: FavoriteStore.ids,
      builder: (context, _, __) {
        final entries = FavoriteStore.entries();
        if (entries.isEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text(
              tr('menu.noFavorites'),
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppTheme.textLight,
              ),
            ),
          );
        }

        return SizedBox(
          height: 140,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: entries.length,
            itemBuilder: (ctx, i) => _FavoriteCard(entry: entries[i]),
          ),
        );
      },
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  final FavoriteEntry entry;

  const _FavoriteCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final dish = entry.dish;

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              DishDetailScreen(dish: dish, variantOf: entry.variantOf),
        ),
      ),
      child: Container(
        width: 110,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.cardShadow,
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            SizedBox(
              height: 70,
              width: double.infinity,
              child: DishThumb(
                dish: dish,
                size: 70,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  Text(
                    dish.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Icon(Icons.favorite_rounded,
                      color: AppTheme.primary, size: 13),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
