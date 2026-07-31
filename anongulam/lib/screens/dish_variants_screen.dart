import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/categories.dart';
import '../data/dish_store.dart';
import '../models/dish_model.dart';
import '../theme/app_theme.dart';
import '../widgets/dish_image.dart';
import 'add_variant_screen.dart';
import 'dish_detail_screen.dart';

/// All the other versions of one dish.
///
/// Users tap a variant to read it like any other dish; admins get the same
/// list plus add / edit / delete.
class DishVariantsScreen extends StatefulWidget {
  final Dish dish;

  const DishVariantsScreen({super.key, required this.dish});

  @override
  State<DishVariantsScreen> createState() => _DishVariantsScreenState();
}

class _DishVariantsScreenState extends State<DishVariantsScreen> {
  bool get _isAdmin =>
      Supabase.instance.client.auth.currentUser?.userMetadata?['role'] ==
      'admin';

  /// Re-read from the store on every build so a variant added or edited on the
  /// form screen shows up right away.
  Dish get _dish => DishStore.findById(widget.dish.id) ?? widget.dish;

  Future<void> _openForm({DishVariant? variant}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddVariantScreen(parent: _dish, variant: variant),
      ),
    );
    if (saved == true && mounted) {
      setState(() {});
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(variant == null ? 'Variant added!' : 'Variant updated!')));
    }
  }

  Future<void> _deleteVariant(DishVariant variant) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Variant',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
            'Are you sure you want to delete "${variant.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textLight)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Delete',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await DishStore.deleteVariant(_dish.id, variant.id);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('"${variant.name}" deleted')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
            const SnackBar(content: Text('Could not delete the variant.')));
    }
  }

  void _openVariant(DishVariant variant) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DishDetailScreen(
          dish: _dish.asVariant(variant),
          variantOf: _dish.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dish = _dish;
    final variants = dish.variants;
    final isAdmin = _isAdmin;

    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: const Text('Other Variants')),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Add Variant',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _ParentDishHeader(dish: dish, variantCount: variants.length),
            Expanded(
              child: variants.isEmpty
                  ? _EmptyVariants(isAdmin: isAdmin)
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                      itemCount: variants.length,
                      itemBuilder: (_, i) => _VariantCard(
                        parent: dish,
                        variant: variants[i],
                        index: i,
                        isAdmin: isAdmin,
                        onTap: () => _openVariant(variants[i]),
                        onEdit: () => _openForm(variant: variants[i]),
                        onDelete: () => _deleteVariant(variants[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Header: which dish these variants belong to ──────────────────────────────

class _ParentDishHeader extends StatelessWidget {
  final Dish dish;
  final int variantCount;

  const _ParentDishHeader({required this.dish, required this.variantCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primary, AppTheme.primaryLight],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Row(
        children: [
          DishThumb(dish: dish, size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dish.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    variantCount == 0
                        ? 'No variants yet'
                        : '$variantCount variant${variantCount != 1 ? 's' : ''}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── One variant ──────────────────────────────────────────────────────────────

class _VariantCard extends StatelessWidget {
  final Dish parent;
  final DishVariant variant;
  final int index;
  final bool isAdmin;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _VariantCard({
    required this.parent,
    required this.variant,
    required this.index,
    required this.isAdmin,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    // Falls back to the parent's photo, matching what the detail screen shows.
    final asDish = parent.asVariant(variant);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppTheme.cardShadow,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: DishThumb(
                    dish: asDish,
                    size: 88,
                    borderRadius:
                        const BorderRadius.all(Radius.circular(14)),
                  ),
                ),
                // Variant number badge
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(2, 14, 4, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            variant.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textDark,
                            ),
                          ),
                        ),
                        if (isAdmin)
                          _VariantMenu(onEdit: onEdit, onDelete: onDelete)
                        else
                          const Padding(
                            padding: EdgeInsets.only(right: 10),
                            child: Icon(Icons.chevron_right_rounded,
                                color: AppTheme.primaryLight),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      variant.description.isEmpty
                          ? parent.description
                          : variant.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textLight,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _VariantTag(
                          icon: Icons.payments_outlined,
                          label: Categories.label(variant.priceRange),
                        ),
                        if (variant.videoUrl.isNotEmpty)
                          const _VariantTag(
                            icon: Icons.play_circle_outline,
                            label: 'Video',
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VariantMenu extends StatelessWidget {
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _VariantMenu({required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert_rounded,
          size: 20, color: AppTheme.textLight),
      padding: EdgeInsets.zero,
      splashRadius: 18,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_rounded, size: 18, color: Colors.blueAccent),
              SizedBox(width: 10),
              Text('Edit'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_rounded, size: 18, color: Colors.redAccent),
              SizedBox(width: 10),
              Text('Delete'),
            ],
          ),
        ),
      ],
    );
  }
}

class _VariantTag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _VariantTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.chipBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppTheme.textMedium),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMedium,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Empty state ──────────────────────────────────────────────────────────────

class _EmptyVariants extends StatelessWidget {
  final bool isAdmin;

  const _EmptyVariants({required this.isAdmin});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_motion_outlined,
                size: 52, color: AppTheme.primary.withOpacity(0.45)),
            const SizedBox(height: 14),
            const Text(
              'No variants yet',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppTheme.textMedium,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isAdmin
                  ? 'Tap "Add Variant" to add another way of cooking this dish.'
                  : 'This dish only has one version for now. Check back soon!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textLight,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
