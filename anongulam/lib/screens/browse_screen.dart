import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/categories.dart';
import '../data/dish_store.dart';
import '../models/dish_model.dart';
import '../theme/app_theme.dart';
import '../widgets/dish_image.dart';
import 'add_dish_screen.dart';
import 'dish_detail_screen.dart';
import 'dish_variants_screen.dart';

/// Browse tab: search + category filter over all dishes.
/// Admins can swipe a dish right to edit it, or left to delete it.
class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});

  /// Set while the tab is alive — see [showAll].
  static void Function()? _clearFilters;

  /// Clears the search box and category filter, so the tab is showing every
  /// dish. Called before jumping here from a "new dish added" notification:
  /// the filters are kept between visits, and a leftover one would hide the
  /// very dish the notification is about.
  static void showAll() => _clearFilters?.call();

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  static const _allCategory = 'all';

  String _query = '';
  String _category = _allCategory;

  /// Kept so [BrowseScreen.showAll] can empty the search box itself — the field
  /// is otherwise uncontrolled.
  final _searchController = TextEditingController();

  /// Dishes already swiped away, hidden while their delete request is in
  /// flight. See [_deleteDish].
  final Set<String> _deletedIds = {};

  /// 'All' plus the same ingredient tags dishes are actually saved with.
  static const _cats = [_allCategory, ...Categories.allIngredients];

  bool get _isAdmin =>
      Supabase.instance.client.auth.currentUser?.userMetadata?['role'] ==
      'admin';

  @override
  void initState() {
    super.initState();
    BrowseScreen._clearFilters = _showAll;
  }

  @override
  void dispose() {
    if (BrowseScreen._clearFilters == _showAll) {
      BrowseScreen._clearFilters = null;
    }
    _searchController.dispose();
    super.dispose();
  }

  void _showAll() {
    if (!mounted) return;
    _searchController.clear();
    setState(() {
      _query = '';
      _category = _allCategory;
    });
  }

  // Read from the store on every build so newly added dishes show up.
  List<Dish> get _filtered => DishStore.getAllDishes().where((d) {
        if (_deletedIds.contains(d.id)) return false;
        final matchCat = _category == _allCategory ||
            d.mainIngredients.contains(_category);
        final matchQ = _query.isEmpty ||
            d.name.toLowerCase().contains(_query.toLowerCase());
        return matchCat && matchQ;
      }).toList();

  Future<void> _openEditDish(Dish dish) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AddDishScreen(dish: dish)),
    );
    if (updated == true && mounted) {
      setState(() {});
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Dish updated!')));
    }
  }

  Future<bool> _confirmDelete(Dish dish) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Dish',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
            'Are you sure you want to delete "${dish.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.textLight),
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
            child: const Text(
              'Delete',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  /// Drops the card out of the list in the *same frame* it is dismissed —
  /// `DishStore.deleteDish` only removes the dish after its network round trip,
  /// so without this the rebuilt list still contains the dismissed Dismissible
  /// and Flutter throws "A dismissed Dismissible widget is still part of the
  /// tree".
  void _deleteDish(Dish dish) {
    setState(() => _deletedIds.add(dish.id));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('"${dish.name}" deleted')));

    DishStore.deleteDish(dish.id).catchError((_) {
      if (!mounted) return;
      // Delete failed — put the dish back so the list matches the server.
      setState(() => _deletedIds.remove(dish.id));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
            SnackBar(content: Text('Could not delete "${dish.name}".')));
    });
  }

  /// Admins manage a dish's variants straight from Browse.
  Future<void> _openVariants(Dish dish) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DishVariantsScreen(dish: dish)),
    );
    // Variant count may have changed while we were away.
    if (mounted) setState(() {});
  }

  Widget _buildDishItem(Dish dish) {
    final isAdmin = _isAdmin;
    final card = _BrowseDishCard(
      dish: dish,
      isAdmin: isAdmin,
      onManageVariants: () => _openVariants(dish),
    );
    if (!isAdmin) return card;

    return Dismissible(
      key: ValueKey(dish.id),
      // Swipe right → edit (never actually dismisses the card).
      background: _swipeBackground(
        color: Colors.blueAccent,
        icon: Icons.edit_rounded,
        label: 'Edit',
        alignment: Alignment.centerLeft,
      ),
      // Swipe left → delete.
      secondaryBackground: _swipeBackground(
        color: Colors.redAccent,
        icon: Icons.delete_rounded,
        label: 'Delete',
        alignment: Alignment.centerRight,
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await _openEditDish(dish);
          return false;
        }
        return _confirmDelete(dish);
      },
      onDismissed: (_) => _deleteDish(dish),
      child: card,
    );
  }

  Widget _swipeBackground({
    required Color color,
    required IconData icon,
    required String label,
    required Alignment alignment,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      alignment: alignment,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 26),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(
        title: const Text('Browse Dishes'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search dishes…',
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Category chips
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              scrollDirection: Axis.horizontal,
              itemCount: _cats.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final cat = _cats[i];
                final active = _category == cat;
                return GestureDetector(
                  onTap: () => setState(() => _category = cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: active ? AppTheme.primary : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: active
                              ? AppTheme.primary.withOpacity(0.3)
                              : AppTheme.cardShadow,
                          blurRadius: active ? 8 : 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        cat == _allCategory ? 'All' : Categories.label(cat),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color:
                              active ? Colors.white : AppTheme.textMedium,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Result count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${filtered.length} dish${filtered.length != 1 ? 'es' : ''} found',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textLight,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          // List
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off_rounded,
                            size: 48, color: AppTheme.textLight),
                        SizedBox(height: 12),
                        Text(
                          'No dishes found',
                          style: TextStyle(
                            color: AppTheme.textLight,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) => _buildDishItem(filtered[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BrowseDishCard extends StatelessWidget {
  final Dish dish;
  final bool isAdmin;
  final VoidCallback onManageVariants;

  const _BrowseDishCard({
    required this.dish,
    required this.isAdmin,
    required this.onManageVariants,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DishDetailScreen(dish: dish)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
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
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  DishThumb(dish: dish, size: 64),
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
                        const SizedBox(height: 4),
                        Text(
                          dish.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textLight,
                              height: 1.4),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 4,
                          children: [
                            if (dish.mainIngredients.isNotEmpty)
                              _MiniTag(label: dish.mainIngredients.first),
                            if (dish.dishTypes.isNotEmpty)
                              _MiniTag(label: dish.dishTypes.first),
                            if (dish.variants.isNotEmpty)
                              _MiniTag(
                                label:
                                    '${dish.variants.length} variant${dish.variants.length != 1 ? 's' : ''}',
                                highlighted: true,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right_rounded,
                      color: AppTheme.primaryLight),
                ],
              ),
            ),
            // Admins add another version of the dish without leaving Browse.
            if (isAdmin) _AdminVariantsBar(dish: dish, onTap: onManageVariants),
          ],
        ),
      ),
    );
  }
}

/// Footer strip on a Browse card, admins only.
class _AdminVariantsBar extends StatelessWidget {
  final Dish dish;
  final VoidCallback onTap;

  const _AdminVariantsBar({required this.dish, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final count = dish.variants.length;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
        child: Ink(
          decoration: BoxDecoration(
            color: AppTheme.primary.withOpacity(0.06),
            border: Border(
              top: BorderSide(color: AppTheme.primary.withOpacity(0.12)),
            ),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(16),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_motion_rounded,
                  size: 16, color: AppTheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  count == 0
                      ? 'No variants yet'
                      : '$count variant${count != 1 ? 's' : ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMedium,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 13, color: Colors.white),
                    SizedBox(width: 3),
                    Text(
                      'Variant',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String label;

  /// Variant counts stand out from the plain category tags.
  final bool highlighted;

  const _MiniTag({required this.label, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: highlighted
            ? AppTheme.primary.withOpacity(0.12)
            : AppTheme.chipBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        highlighted ? label : Categories.label(label),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: highlighted ? AppTheme.primary : AppTheme.textMedium,
        ),
      ),
    );
  }
}
