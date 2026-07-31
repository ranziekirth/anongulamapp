import 'package:flutter/material.dart';

import '../../data/app_strings.dart';
import '../../data/favorite_store.dart';
import '../../data/sound_effects.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dish_image.dart';
import '../dish_detail_screen.dart';

/// Every dish the user has hearted, newest first. Where a "Saved to favorites"
/// notification lands.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: Text(tr('menu.favorites'))),
      // Rebuilds as soon as a dish is un-hearted from the detail screen.
      body: ValueListenableBuilder<List<String>>(
        valueListenable: FavoriteStore.ids,
        builder: (context, _, __) {
          final entries = FavoriteStore.entries();
          if (entries.isEmpty) return const _EmptyFavorites();

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
            itemCount: entries.length,
            itemBuilder: (ctx, i) => _FavoriteTile(entry: entries[i]),
          );
        },
      ),
    );
  }
}

class _EmptyFavorites extends StatelessWidget {
  const _EmptyFavorites();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.favorite_border_rounded,
                size: 48, color: AppTheme.textLight),
            const SizedBox(height: 12),
            Text(
              tr('menu.noFavorites'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppTheme.textLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  final FavoriteEntry entry;

  const _FavoriteTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final dish = entry.dish;

    return GestureDetector(
      onTap: () {
        SoundEffects.tap();
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                DishDetailScreen(dish: dish, variantOf: entry.variantOf),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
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
        child: Row(
          children: [
            DishThumb(dish: dish, size: 60),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dish.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                  // A variant's name on its own ("Adobong Puti") does not say
                  // which dish it belongs to.
                  if (entry.isVariant) ...[
                    const SizedBox(height: 2),
                    Text(
                      trFill('fav.variantOf', {'dish': entry.variantOf!}),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    dish.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppTheme.textLight,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.favorite_rounded,
                color: AppTheme.primary, size: 18),
          ],
        ),
      ),
    );
  }
}
