import 'package:flutter/material.dart';

import '../../data/app_settings.dart';
import '../../data/app_strings.dart';
import '../../data/notification_store.dart';
import '../../data/sound_effects.dart';
import '../../theme/app_theme.dart';
import '../../widgets/menu_widgets.dart';
import '../browse_screen.dart';
import '../main_screen.dart';
import 'favorites_screen.dart';

/// Menu → Notifications: what the app has to tell the user about.
///
/// The feed itself lives in [NotificationStore] — a dish saved to favorites, or
/// a dish added to the app. Tapping one marks it read and opens where it points:
/// favorites for a saved dish, the Browse tab for a new one.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(
        title: Text(tr('notif.title')),
        actions: [
          TextButton(
            onPressed: () {
              SoundEffects.tap();
              NotificationStore.markAllRead();
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(tr('notif.allRead'))));
            },
            child: Text(
              tr('notif.readAll'),
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      body: ValueListenableBuilder<bool>(
        valueListenable: AppSettings.notifications,
        builder: (context, notificationsOn, _) {
          return ValueListenableBuilder<List<AppNotification>>(
            valueListenable: NotificationStore.items,
            builder: (context, items, __) {
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!notificationsOn)
                      ComingSoonNote(message: tr('notif.offNote')),
                    SectionLabel(tr('notif.recent')),
                    if (items.isEmpty)
                      const _EmptyFeed()
                    else
                      for (final item in items)
                        _NotificationTile(
                          data: item,
                          onTap: () => _open(context, item),
                        ),
                    const SizedBox(height: 30),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// Marks the notification read and goes where it points.
  void _open(BuildContext context, AppNotification item) {
    SoundEffects.tap();
    NotificationStore.markRead(item.id);

    switch (item.kind) {
      case AppNotificationKind.favorite:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const FavoritesScreen()),
        );
      case AppNotificationKind.newDish:
        // Drop any filter left over from an earlier visit first, so Browse
        // really does open on every dish.
        BrowseScreen.showAll();
        MainScreen.openTab(context, MainScreen.browseTab);
    }
  }
}

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 30, 16, 30),
      child: Column(
        children: [
          const Icon(Icons.notifications_none_rounded,
              size: 46, color: AppTheme.textLight),
          const SizedBox(height: 12),
          Text(
            tr('notif.empty'),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppTheme.textMedium,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr('notif.emptySub'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppTheme.textLight,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification data;
  final VoidCallback onTap;

  const _NotificationTile({required this.data, required this.onTap});

  bool get _isFavorite => data.kind == AppNotificationKind.favorite;

  IconData get _icon =>
      _isFavorite ? Icons.favorite_rounded : Icons.new_releases_rounded;

  String get _title =>
      tr(_isFavorite ? 'notif.savedTitle' : 'notif.newDishTitle');

  String get _body => trFill(
        _isFavorite ? 'notif.savedBody' : 'notif.newDishBody',
        {'dish': data.dishName},
      );

  @override
  Widget build(BuildContext context) {
    final unread = !data.read;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: unread
              ? Border.all(color: AppTheme.accentSoft, width: 1.5)
              : null,
          boxShadow: [
            BoxShadow(
              color: AppTheme.cardShadow,
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(_icon, color: AppTheme.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ),
                      if (unread)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppTheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _body,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppTheme.textMedium,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    data.relativeTime,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppTheme.textLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
