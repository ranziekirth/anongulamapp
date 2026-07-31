
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/app_strings.dart';
import '../data/categories.dart';
import '../data/dish_store.dart';
import '../data/favorite_store.dart';
import '../data/link_launcher.dart';
import '../data/notification_store.dart';
import '../models/dish_model.dart';
import '../theme/app_theme.dart';
import '../widgets/dish_image.dart';
import 'dish_variants_screen.dart';

class DishDetailScreen extends StatefulWidget {
  final Dish dish;

  /// Name of the parent dish when this screen is showing one of its variants.
  /// Null for a normal dish — that's what turns the variants section on.
  final String? variantOf;

  const DishDetailScreen({super.key, required this.dish, this.variantOf});

  @override
  State<DishDetailScreen> createState() => _DishDetailScreenState();
}

class _DishDetailScreenState extends State<DishDetailScreen> {
  bool get _isVariant => widget.variantOf != null;

  bool get _isAdmin =>
      Supabase.instance.client.auth.currentUser?.userMetadata?['role'] ==
      'admin';

  /// Variants are edited on another screen, so read the live dish back from the
  /// store to keep the count right after adding or deleting one.
  int get _variantCount =>
      (DishStore.findById(widget.dish.id) ?? widget.dish).variants.length;

  Future<void> _openVariants() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DishVariantsScreen(dish: widget.dish),
      ),
    );
    if (mounted) setState(() {});
  }

  /// Saves or unsaves the dish — a variant included, under its own id.
  ///
  /// Saving is one of the two things that write to the notification feed; see
  /// [NotificationStore].
  Future<void> _toggleFavorite() async {
    String message;
    try {
      final saved = await FavoriteStore.toggle(widget.dish.id);
      if (saved) await NotificationStore.dishFavorited(widget.dish);
      message = tr(saved ? 'fav.saved' : 'fav.removed');
    } on FavoritesException catch (error) {
      // The store already put the heart back; say why it did not stick.
      message = error.message;
    }
    if (!mounted) return;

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

  /// Confirms first, then hands the link to whichever app owns it — see
  /// [LinkLauncher].
  void _launchUrl(String url) => LinkLauncher.open(context, url);

  @override
  Widget build(BuildContext context) {
    final dish = widget.dish;

    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      body: CustomScrollView(
        slivers: [
          // ── Hero Header ───────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: AppTheme.primary,
            leading: _OverImageButton(
              icon: Icons.arrow_back_ios_new,
              onTap: () => Navigator.pop(context),
            ),
            actions: [
              // Variants get their own heart: a variant is saved under its own
              // id (`parentId#variantId`), so it is a favorite in its own right.
              ValueListenableBuilder<List<String>>(
                valueListenable: FavoriteStore.ids,
                builder: (context, _, __) {
                  final saved = FavoriteStore.isFavorite(dish.id);
                  return _OverImageButton(
                    icon: saved ? Icons.favorite : Icons.favorite_border,
                    color: saved ? const Color(0xFFFF6B6B) : Colors.white,
                    onTap: _toggleFavorite,
                  );
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // ── Image area — dish photo when available ──
                  if (storedImageExists(dish.imagePath))
                    buildStoredImage(dish.imagePath)
                  else
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppTheme.primaryDark,
                            AppTheme.primary,
                            AppTheme.primaryLight,
                          ],
                        ),
                      ),
                      // Decorative background circles
                      child: Stack(
                        children: [
                          Positioned(
                            top: -40,
                            right: -40,
                            child: Container(
                              width: 200,
                              height: 200,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.06),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 60,
                            left: -30,
                            child: Container(
                              width: 140,
                              height: 140,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.05),
                              ),
                            ),
                          ),
                          // Placeholder shown when the dish has no photo
                          Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(height: 30),
                                Icon(Icons.restaurant_rounded,
                                    size: 90,
                                    color: Colors.white.withOpacity(0.6)),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Text(
                                    'Photo coming soon',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Dark gradient overlay at bottom — ensures text is always readable
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.65),
                          ],
                          stops: const [0.45, 1.0],
                        ),
                      ),
                    ),
                  ),

                  // Text content pinned at bottom
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Badges row
                          Row(
                            children: [
                              if (_isVariant) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                          Icons.auto_awesome_motion_rounded,
                                          size: 13,
                                          color: AppTheme.primary),
                                      const SizedBox(width: 5),
                                      Text(
                                        'Variant of ${widget.variantOf}',
                                        style: const TextStyle(
                                          color: AppTheme.primary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              if (dish.matchPercentage > 0) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.25),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    dish.matchLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '💰 ${Categories.label(dish.priceRange)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            dish.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              shadows: [
                                Shadow(
                                  color: Colors.black45,
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            dish.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 13,
                              height: 1.4,
                              shadows: const [
                                Shadow(
                                  color: Colors.black38,
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Category Tags ─────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ...dish.mainIngredients.map((t) => _TagChip(
                      label: Categories.label(t), color: AppTheme.primary)),
                  ...dish.dishTypes.map((t) => _TagChip(
                      label: Categories.label(t),
                      color: const Color(0xFF9B59B6))),
                  ...dish.flavors.map((t) => _TagChip(
                      label: Categories.label(t),
                      color: const Color(0xFF2980B9))),
                ],
              ),
            ),
          ),

          // ── Other variants of this dish ───────────────────────────────
          // Hidden on a variant's own page, and for users when there is
          // nothing to see yet.
          if (!_isVariant && (_variantCount > 0 || _isAdmin))
            SliverToBoxAdapter(
              child: _VariantsBanner(
                count: _variantCount,
                isAdmin: _isAdmin,
                dishName: dish.name,
                onTap: _openVariants,
              ),
            ),

          // ── Ingredients + Video ───────────────────────────────────────
          SliverFillRemaining(
            hasScrollBody: true,
            child: SafeArea(
              top: false,
              child: _IngredientsContent(dish: dish, onLaunchUrl: _launchUrl),
            ),
          ),
        ],
      ),
    );
  }
}

// ── "See Other Variants" banner ──────────────────────────────────────────────

class _VariantsBanner extends StatelessWidget {
  final int count;
  final bool isAdmin;
  final String dishName;
  final VoidCallback onTap;

  const _VariantsBanner({
    required this.count,
    required this.isAdmin,
    required this.dishName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasVariants = count > 0;
    final title = hasVariants ? 'See Other Variants' : 'Add a Variant';
    final subtitle = hasVariants
        ? '$count other way${count != 1 ? 's' : ''} to cook $dishName'
        : 'Add another way of cooking this dish';

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primary.withOpacity(0.10),
                  AppTheme.primaryLight.withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.primary.withOpacity(0.22)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withOpacity(0.35),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    hasVariants
                        ? Icons.auto_awesome_motion_rounded
                        : Icons.add_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                          if (hasVariants) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 1),
                              decoration: BoxDecoration(
                                color: AppTheme.primary,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '$count',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textLight,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppTheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Ingredients + Video Content ──────────────────────────────────────────────

class _IngredientsContent extends StatelessWidget {
  final Dish dish;
  final void Function(String) onLaunchUrl;

  const _IngredientsContent({required this.dish, required this.onLaunchUrl});

  @override
  Widget build(BuildContext context) {
    final hasIngredientsImage = storedImageExists(dish.ingredientsImagePath);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // ── Section header ──────────────────────────────────────────
        Row(
          children: [
            Icon(Icons.shopping_basket_outlined,
                color: AppTheme.primary, size: 20),
            const SizedBox(width: 8),
            Text(
              'Ingredients',
              style: TextStyle(
                color: AppTheme.primary,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // ── Ingredients image (tap for full view) ───────────────────
        if (hasIngredientsImage) ...[
          GestureDetector(
            onTap: () => FullScreenImageViewer.open(
              context,
              dish.ingredientsImagePath,
              title: 'Ingredients',
            ),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: buildStoredImage(
                    dish.ingredientsImagePath,
                    width: double.infinity,
                  ),
                ),
                Positioned(
                  bottom: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.zoom_out_map,
                            size: 14, color: Colors.white),
                        SizedBox(width: 5),
                        Text(
                          'Tap to view',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        // ── No ingredients image uploaded ───────────────────────────
        if (!hasIngredientsImage)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.accentSoft, width: 1.5),
            ),
            child: Column(
              children: [
                Icon(Icons.image_not_supported_outlined,
                    size: 36, color: AppTheme.primary.withOpacity(0.5)),
                const SizedBox(height: 8),
                const Text(
                  'No ingredients image yet',
                  style: TextStyle(
                    color: AppTheme.textLight,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

        // ── Video link ──────────────────────────────────────────────
        const SizedBox(height: 12),
        _VideoReferenceCard(dish: dish, onLaunchUrl: onLaunchUrl),
        const SizedBox(height: 30),
      ],
    );
  }
}

// ── Video Reference Card ─────────────────────────────────────────────────────

class _VideoReferenceCard extends StatelessWidget {
  final Dish dish;
  final void Function(String) onLaunchUrl;

  const _VideoReferenceCard({required this.dish, required this.onLaunchUrl});

  @override
  Widget build(BuildContext context) {
    if (dish.videoUrl.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primary.withOpacity(0.07),
            AppTheme.primaryLight.withOpacity(0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.primary.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.play_circle_fill,
                  color: AppTheme.primary, size: 22),
              const SizedBox(width: 8),
              Text(
                'Video Reference',
                style: TextStyle(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => onLaunchUrl(dish.videoUrl),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Watch Video'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.info_outline, color: Colors.grey[400], size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'URL: ${dish.videoUrl}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Helper Widgets ────────────────────────────────────────────────────────────

/// Round button floating over the dish photo — back, and the heart.
///
/// The photo behind it can be anything, including a white studio shot, so the
/// translucent-white pill these used to sit in made them disappear. A dark
/// scrim under a light icon reads on any image, whatever it happens to be.
class _OverImageButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const _OverImageButton({
    required this.icon,
    required this.onTap,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.42),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.28),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(icon, color: color, size: 19),
          ),
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  final Color color;

  const _TagChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
