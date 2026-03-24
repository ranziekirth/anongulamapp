import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/dummy_data.dart';
import '../models/dish_model.dart';
import 'selection_screen.dart';
import 'dish_detail_screen.dart';
import 'roulette_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// MainScreen
// ─────────────────────────────────────────────────────────────────────────────
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  void _goToFindUlam() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SelectionScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _HomeTab(onFindUlam: _goToFindUlam),
      const _BrowseTab(),
      const RouletteTab(),
      const _MenuTab(),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: tabs),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_outlined),
            activeIcon: Icon(Icons.menu_book_rounded),
            label: 'Browse',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.casino_outlined),
            activeIcon: Icon(Icons.casino_rounded),
            label: 'Roulette',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_rounded),
            activeIcon: Icon(Icons.menu_rounded),
            label: 'Menu',
          ),
        ],
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
        onPressed: _goToFindUlam,
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        elevation: 6,
        label: const Text(
          'Find My Ulam',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        icon: const Text('🔍', style: TextStyle(fontSize: 18)),
      )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Home Tab
// Title lives on SliverAppBar only (not FlexibleSpaceBar) to avoid overlap.
// ─────────────────────────────────────────────────────────────────────────────
class _HomeTab extends StatelessWidget {
  final VoidCallback onFindUlam;
  const _HomeTab({required this.onFindUlam});

  @override
  Widget build(BuildContext context) {
    final featured = (DummyData.getAllDishes()..shuffle()).take(4).toList();

    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            centerTitle: true,
            backgroundColor: AppTheme.primary,
            surfaceTintColor: Colors.transparent,
            // ✅ Title ONLY here — renders only when bar is collapsed
            title: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('🍽️', style: TextStyle(fontSize: 20)),
                SizedBox(width: 6),
                Text(
                  'Anong Ulam',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            flexibleSpace: FlexibleSpaceBar(
              // ✅ NO title here — avoids the overlap bug
              background: _buildHeroBackground(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatsRow(),
                  const SizedBox(height: 24),
                  _buildSectionHeader('🍳 Quick Filter by Ingredient'),
                  const SizedBox(height: 12),
                  _buildQuickFilters(context),
                  const SizedBox(height: 28),
                  _buildSectionHeader('⭐ Featured Dishes'),
                  const SizedBox(height: 4),
                  const Text(
                    'Tap a dish to see its full recipe!',
                    style: TextStyle(color: AppTheme.textLight, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  ...featured.map((d) => _FeaturedDishCard(dish: d)),
                  const SizedBox(height: 28),
                  _buildHowItWorksCard(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBackground() {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Gradient base
        Container(
          decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                top: -30,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.06),
                  ),
                ),
              ),
              Positioned(
                right: 30,
                top: 10,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.08),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Bottom scrim
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.32),
                ],
                stops: const [0.45, 1.0],
              ),
            ),
          ),
        ),
        // Text content
        Positioned(
          left: 20,
          right: 20,
          bottom: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text(
                'Kumusta! 👋',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  shadows: [Shadow(color: Colors.black38, blurRadius: 4)],
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Anong ulam\nngayon? 🍽️',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                  shadows: [
                    Shadow(
                      color: Colors.black38,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    )
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsRow() {
    final stats = [
      ('🍽️', '15', 'Dishes'),
      ('🥘', '7', 'Categories'),
      ('🌟', '100%', 'Pinoy'),
    ];
    return Row(
      children: stats.map((s) {
        return Expanded(
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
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
                Text(s.$1, style: const TextStyle(fontSize: 24)),
                const SizedBox(height: 4),
                Text(
                  s.$2,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                ),
                Text(
                  s.$3,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppTheme.textDark,
      ),
    );
  }

  Widget _buildQuickFilters(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: DummyData.ingredientEmojis.entries.map((e) {
        return InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  SelectionScreen(preselectedIngredient: e.key),
            ),
          ),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.accentPink, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.cardShadow,
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(e.value, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 6),
                Text(
                  _cap(e.key),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMedium,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHowItWorksCard() {
    const steps = [
      ('1', '🥩', 'Choose your main ingredient'),
      ('2', '🍳', 'Pick your preferred cooking style'),
      ('3', '😋', 'Select your flavor profile'),
      ('4', '✨', 'Get ranked dish recommendations!'),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE4EF), Color(0xFFFFF0F5)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.accentPink, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How It Works 💡',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 14),
          ...steps.map((s) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: AppTheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        s.$1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(s.$2, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.$3,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.textMedium,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  String _cap(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

// ─────────────────────────────────────────────────────────────────────────────
// Browse Tab
// ─────────────────────────────────────────────────────────────────────────────
class _BrowseTab extends StatefulWidget {
  const _BrowseTab();

  @override
  State<_BrowseTab> createState() => _BrowseTabState();
}

class _BrowseTabState extends State<_BrowseTab> {
  String _query = '';
  String _category = 'all';
  late List<Dish> _all;

  static const _cats = [
    ('all', 'All', '🍽️'),
    ('chicken', 'Chicken', '🐔'),
    ('pork', 'Pork', '🐷'),
    ('beef', 'Beef', '🥩'),
    ('fish', 'Fish', '🐟'),
    ('vegetable', 'Veggies', '🥦'),
  ];

  @override
  void initState() {
    super.initState();
    _all = DummyData.getAllDishes();
  }

  List<Dish> get _filtered => _all.where((d) {
    final matchCat =
        _category == 'all' || d.mainIngredients.contains(_category);
    final matchQ = _query.isEmpty ||
        d.name.toLowerCase().contains(_query.toLowerCase());
    return matchCat && matchQ;
  }).toList();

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
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 10),
              scrollDirection: Axis.horizontal,
              itemCount: _cats.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final cat = _cats[i];
                final active = _category == cat.$1;
                return GestureDetector(
                  onTap: () => setState(() => _category = cat.$1),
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(cat.$3,
                            style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 5),
                        Text(
                          cat.$2,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: active
                                ? Colors.white
                                : AppTheme.textMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Result count
          Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
                  Text('😅', style: TextStyle(fontSize: 48)),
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
              padding:
              const EdgeInsets.fromLTRB(16, 4, 16, 90),
              itemCount: filtered.length,
              itemBuilder: (ctx, i) =>
                  _BrowseDishCard(dish: filtered[i]),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Menu Tab
// ─────────────────────────────────────────────────────────────────────────────
class _MenuTab extends StatelessWidget {
  const _MenuTab();

  @override
  Widget build(BuildContext context) {
    final favDishes = DummyData.getAllDishes().take(3).toList();

    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: const Text('Menu')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileCard(context),
            _buildSectionLabel('My Favorites ❤️'),
            _buildFavoritesRow(context, favDishes),
            _buildSectionLabel('Recent Searches 🕐'),
            _buildRecentSearches(context),
            _buildSectionLabel("Today's Pick 🌟"),
            _buildTodaysPick(),
            _buildSectionLabel('Account'),
            _buildMenuCard(context, [
              _MenuItemData(
                icon: Icons.person_outline_rounded,
                label: 'Profile',
                subtitle: 'Edit your info & avatar',
                onTap: () => _snack(context, 'Profile — Phase 2 🚀'),
              ),
              _MenuItemData(
                icon: Icons.settings_outlined,
                label: 'Settings',
                subtitle: 'Notifications, theme & more',
                onTap: () => _snack(context, 'Settings — Phase 2 🚀'),
              ),
              _MenuItemData(
                icon: Icons.notifications_outlined,
                label: 'Notifications',
                subtitle: 'Daily ulam reminders',
                onTap: () => _snack(context, 'Notifications — Phase 2 🚀'),
              ),
            ]),
            _buildSectionLabel('Info'),
            _buildMenuCard(context, [
              _MenuItemData(
                icon: Icons.info_outline_rounded,
                label: 'About',
                subtitle: 'Version 1.0.0 — Beta',
                onTap: () => _showAboutDialog(context),
              ),
              _MenuItemData(
                icon: Icons.privacy_tip_outlined,
                label: 'Privacy Policy',
                subtitle: 'How we handle your data',
                onTap: () => _snack(context, 'Privacy Policy — Phase 2 🚀'),
              ),
              _MenuItemData(
                icon: Icons.help_outline_rounded,
                label: 'Help & FAQ',
                subtitle: 'Got questions? We got you.',
                onTap: () => _snack(context, 'Help — Phase 2 🚀'),
              ),
            ]),
            const SizedBox(height: 8),
            _buildMenuCard(context, [
              _MenuItemData(
                icon: Icons.logout_rounded,
                label: 'Log Out',
                subtitle: 'See you next meal time!',
                color: Colors.redAccent,
                onTap: () => _showLogoutDialog(context),
              ),
            ]),
            const SizedBox(height: 20),
            const Center(
              child: Column(
                children: [
                  Text(
                    'Made with ❤️ for Filipino food lovers',
                    style: TextStyle(fontSize: 12, color: AppTheme.textLight),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Anong Ulam v1.0.0 — Beta',
                    style: TextStyle(fontSize: 11, color: AppTheme.textLight),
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

  // ── Section builders ────────────────────────────────────────────────────────

  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: AppTheme.textDark,
        ),
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context) {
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
      child: Column(
        children: [
          // Avatar row
          Row(
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.2),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.45),
                    width: 2,
                  ),
                ),
                child: const Center(
                  child: Text('👤', style: TextStyle(fontSize: 30)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Juan Dela Cruz',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'juan.delacruz@email.com',
                      style:
                      TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: () =>
                          _snack(context, 'Edit Profile — Phase 2 🚀'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: Colors.white.withOpacity(0.3)),
                        ),
                        child: const Text(
                          'Edit Profile',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Stats row
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _profileStat('12', 'Dishes\nTried'),
                _profileStatDivider(),
                _profileStat('5', 'Favorites\nSaved'),
                _profileStatDivider(),
                _profileStat('7', 'Day\nStreak 🔥'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileStat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 10,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileStatDivider() {
    return Container(
      width: 1,
      height: 36,
      color: Colors.white.withOpacity(0.25),
    );
  }

  Widget _buildFavoritesRow(BuildContext context, List<Dish> dishes) {
    return SizedBox(
      height: 140,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: dishes.length + 1,
        itemBuilder: (ctx, i) {
          if (i == dishes.length) {
            return GestureDetector(
              onTap: () => _snack(context, 'Browse more dishes!'),
              child: Container(
                width: 110,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: AppTheme.accentPink, width: 1.5),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_circle_outline,
                        color: AppTheme.primary, size: 28),
                    SizedBox(height: 8),
                    Text(
                      'Browse\nMore',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final dish = dishes[i];
          return GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DishDetailScreen(dish: dish),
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
                  Container(
                    height: 70,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppTheme.primaryPale, Color(0xFFFFD6E7)],
                      ),
                      borderRadius: BorderRadius.vertical(
                          top: Radius.circular(16)),
                    ),
                    child: Center(
                      child: Text(dish.emoji,
                          style: const TextStyle(fontSize: 34)),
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
        },
      ),
    );
  }

  Widget _buildRecentSearches(BuildContext context) {
    const searches = [
      'Chicken Adobo',
      'Pork Sinigang',
      'Fried Dishes',
      'Beef Stew',
      'Sour Flavor',
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: searches.map((q) {
          return GestureDetector(
            onTap: () => _snack(context, 'Searching: $q'),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.accentPink),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.cardShadow,
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.history_rounded,
                      size: 13, color: AppTheme.textLight),
                  const SizedBox(width: 5),
                  Text(
                    q,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMedium,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTodaysPick() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF3CD), Color(0xFFFFF8E7)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Color(0xFFFFD700).withOpacity(0.5),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: const Color(0xFFFFD700).withOpacity(0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Center(
              child: Text('🍗', style: TextStyle(fontSize: 30)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Chicken Adobo',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Classic Filipino comfort food — soy, vinegar, garlic.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textLight,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (int i = 0; i < 4; i++)
                      const Icon(Icons.star_rounded,
                          color: Color(0xFFFFD700), size: 14),
                    const Icon(Icons.star_half_rounded,
                        color: Color(0xFFFFD700), size: 14),
                    const SizedBox(width: 5),
                    const Text(
                      '4.5 (243 reviews)',
                      style: TextStyle(
                          fontSize: 10, color: AppTheme.textLight),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(
      BuildContext context, List<_MenuItemData> items) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.cardShadow,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: List.generate(items.length, (i) {
          final item = items[i];
          final isLast = i == items.length - 1;
          return Column(
            children: [
              InkWell(
                onTap: item.onTap,
                borderRadius: BorderRadius.vertical(
                  top: i == 0 ? const Radius.circular(16) : Radius.zero,
                  bottom:
                  isLast ? const Radius.circular(16) : Radius.zero,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: (item.color ?? AppTheme.primary)
                              .withOpacity(0.1),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          item.icon,
                          color: item.color ?? AppTheme.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: item.color ?? AppTheme.textDark,
                              ),
                            ),
                            if (item.subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                item.subtitle!,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textLight,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded,
                          color: Colors.grey[400], size: 20),
                    ],
                  ),
                ),
              ),
              if (!isLast)
                Divider(
                  height: 1,
                  indent: 70,
                  color: Colors.grey.withOpacity(0.12),
                ),
            ],
          );
        }),
      ),
    );
  }

  // ── Dialogs & snackbar ───────────────────────────────────────────────────────

  static void _snack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppTheme.primary,
        behavior: SnackBarBehavior.floating,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Text('🍽️', style: TextStyle(fontSize: 26)),
            SizedBox(width: 10),
            Text(
              'Anong Ulam',
              style: TextStyle(
                  fontWeight: FontWeight.w800, color: AppTheme.primary),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Version 1.0.0 — Beta',
              style: TextStyle(color: AppTheme.textLight, fontSize: 12),
            ),
            SizedBox(height: 12),
            Text(
              'Anong Ulam helps you discover the perfect Filipino dish for every craving, powered by a smart ranking system.',
              style: TextStyle(fontSize: 13, height: 1.5),
            ),
            SizedBox(height: 10),
            Text(
              '🇵🇭 Proudly Filipino\n⭐ Smart Ranking\n📖 Full Recipes\n🎡 Roulette\n🚀 Firebase in Phase 2',
              style: TextStyle(fontSize: 13, height: 1.7),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Close',
              style: TextStyle(
                  color: AppTheme.primary, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  static void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Log Out',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
            'Saan ka na pupunta? Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.textLight),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text(
              'Log Out',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Menu item data model ──────────────────────────────────────────────────────

class _MenuItemData {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final Color? color;

  const _MenuItemData({
    required this.icon,
    required this.label,
    this.subtitle,
    required this.onTap,
    this.color,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared Dish Cards
// ─────────────────────────────────────────────────────────────────────────────
class _FeaturedDishCard extends StatelessWidget {
  final Dish dish;
  const _FeaturedDishCard({required this.dish});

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
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryPale,
                    AppTheme.accentPink.withOpacity(0.4),
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
              ),
              child: Center(
                child: Text(dish.emoji,
                    style: const TextStyle(fontSize: 38)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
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
                    Row(
                      children: [
                        const Icon(Icons.timer_outlined,
                            size: 12, color: AppTheme.textLight),
                        const SizedBox(width: 3),
                        Text(dish.cookTime,
                            style: const TextStyle(
                                fontSize: 11, color: AppTheme.textLight)),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: dish.difficultyColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            dish.difficulty,
                            style: TextStyle(
                              fontSize: 10,
                              color: dish.difficultyColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppTheme.primaryLight),
          ],
        ),
      ),
    );
  }
}

class _BrowseDishCard extends StatelessWidget {
  final Dish dish;
  const _BrowseDishCard({required this.dish});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DishDetailScreen(dish: dish)),
      ),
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
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryPale, Color(0xFFFFD6E7)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(dish.emoji,
                    style: const TextStyle(fontSize: 32)),
              ),
            ),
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
                      _MiniTag(
                          label: dish.mainIngredients.first, emoji: '🥩'),
                      if (dish.dishTypes.isNotEmpty)
                        _MiniTag(
                            label: dish.dishTypes.first, emoji: '🍳'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              children: [
                const Icon(Icons.chevron_right_rounded,
                    color: AppTheme.primaryLight),
                const SizedBox(height: 4),
                Text(
                  dish.cookTime,
                  style: const TextStyle(
                      fontSize: 10, color: AppTheme.textLight),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String label;
  final String emoji;
  const _MiniTag({required this.label, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.chipBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$emoji ${label[0].toUpperCase()}${label.substring(1)}',
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: AppTheme.textMedium,
        ),
      ),
    );
  }
}