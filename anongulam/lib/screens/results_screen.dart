import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/dummy_data.dart';
import '../models/dish_model.dart';
import 'dish_detail_screen.dart';

class ResultsScreen extends StatelessWidget {
  final List<Dish> rankedDishes;
  final List<String> selectedIngredients;
  final List<String> selectedDishTypes;
  final List<String> selectedFlavors;

  const ResultsScreen({
    super.key,
    required this.rankedDishes,
    required this.selectedIngredients,
    required this.selectedDishTypes,
    required this.selectedFlavors,
  });

  /// Dishes with at least 1 point are "matches"; rest are "other dishes".
  List<Dish> get _matches =>
      rankedDishes.where((d) => d.matchScore > 0).toList();
  List<Dish> get _others =>
      rankedDishes.where((d) => d.matchScore == 0).toList();

  @override
  Widget build(BuildContext context) {
    final topMatch =
    rankedDishes.isNotEmpty ? rankedDishes.first : null;

    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      body: CustomScrollView(
        slivers: [
          // ── Sliver App Bar ─────────────────────────────────────
          SliverAppBar(
            pinned: true,
            expandedHeight: 160,
            backgroundColor: AppTheme.primary,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
                child: Stack(
                  children: [
                    Positioned(
                      right: -20,
                      bottom: -20,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.07),
                        ),
                      ),
                    ),
                    // Dark scrim at bottom so text doesn't blend
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.3),
                            ],
                            stops: const [0.4, 1.0],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 70, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            _matches.isEmpty
                                ? 'Hmm, no perfect match...'
                                : 'We found ${_matches.length} match${_matches.length != 1 ? 'es' : ''}! 🎉',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              shadows: [
                                Shadow(
                                  color: Colors.black38,
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Your Recommendations',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              shadows: [
                                Shadow(
                                  color: Colors.black38,
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              title: const Text(
                'Results',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),

          // ── Body ───────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Selected filters summary
                  _buildFiltersSummary(),
                  const SizedBox(height: 20),

                  // Top pick hero card
                  if (topMatch != null && topMatch.matchScore > 0) ...[
                    _buildTopPickLabel(),
                    const SizedBox(height: 10),
                    _TopPickCard(dish: topMatch),
                    const SizedBox(height: 24),
                  ],

                  // All matches list
                  if (_matches.length > 1) ...[
                    _buildSectionLabel(
                      '🎯 Matched Dishes (${_matches.length})',
                    ),
                    const SizedBox(height: 10),
                    ..._matches
                        .skip(topMatch != null && topMatch.matchScore > 0
                        ? 1
                        : 0)
                        .map((d) => _ResultDishCard(dish: d)),
                  ],

                  // Others
                  if (_others.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _buildSectionLabel(
                        '🍽️ Other Dishes You Might Like (${_others.length})'),
                    const SizedBox(height: 6),
                    const Text(
                      'These don\'t match your filters but are still delicious!',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textLight,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._others.map((d) => _ResultDishCard(dish: d, isDim: true)),
                  ],

                  const SizedBox(height: 24),
                  _buildRefineButton(context),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersSummary() {
    final all = [
      ...selectedIngredients.map((i) =>
      ('🥩', DummyData.ingredientEmojis[i] ?? '🍴', _cap(i))),
      ...selectedDishTypes.map((t) =>
      ('🍳', DummyData.dishTypeEmojis[t] ?? '🍴', _cap(t))),
      ...selectedFlavors.map((f) =>
      ('😋', DummyData.flavorEmojis[f] ?? '🍴', _cap(f))),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppTheme.cardShadow,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '🔍 Your Filters',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: all
                .map(
                  (e) => Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.primaryPale,
                  borderRadius: BorderRadius.circular(14),
                  border:
                  Border.all(color: AppTheme.accentPink, width: 1),
                ),
                child: Text(
                  '${e.$2} ${e.$3}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTopPickLabel() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.primaryLight, AppTheme.primary],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🏆', style: TextStyle(fontSize: 14)),
              SizedBox(width: 5),
              Text(
                'Top Pick For You',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: AppTheme.textDark,
      ),
    );
  }

  Widget _buildRefineButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.tune_rounded, size: 18),
        label: const Text(
          'Refine My Preferences',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.primary,
          side: const BorderSide(color: AppTheme.primary, width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
      ),
    );
  }

  String _cap(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

// ─────────────────────────────────────────────────────────────────────────────
// Top Pick Hero Card
// ─────────────────────────────────────────────────────────────────────────────
class _TopPickCard extends StatelessWidget {
  final Dish dish;
  const _TopPickCard({required this.dish});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DishDetailScreen(dish: dish)),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.primary, AppTheme.primaryDark],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Decorative circle
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.07),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Match badge
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.4),
                          ),
                        ),
                        child: Text(
                          dish.matchLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      _buildMatchScore(dish.matchPercentage),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Emoji + title
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(dish.emoji,
                          style: const TextStyle(fontSize: 56)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dish.name,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.timer_outlined,
                                    size: 13, color: Colors.white70),
                                const SizedBox(width: 3),
                                Text(
                                  dish.cookTime,
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 12),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  dish.difficultyEmoji,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  dish.difficulty,
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 12),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    dish.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Tags
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ...dish.mainIngredients.map(
                            (t) => _WhiteTag(
                            label: _cap(t),
                            emoji: DummyData.ingredientEmojis[t] ?? ''),
                      ),
                      ...dish.dishTypes.take(2).map(
                            (t) => _WhiteTag(
                            label: _cap(t),
                            emoji: DummyData.dishTypeEmojis[t] ?? ''),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // CTA
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 9),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View Recipe',
                              style: TextStyle(
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(Icons.arrow_forward_rounded,
                                color: AppTheme.primary, size: 16),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchScore(double pct) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.15),
        border: Border.all(color: Colors.white.withOpacity(0.5), width: 2),
      ),
      child: Center(
        child: Text(
          '${pct.toInt()}%',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  String _cap(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _WhiteTag extends StatelessWidget {
  final String label;
  final String emoji;
  const _WhiteTag({required this.label, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$emoji $label',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Result Dish Card
// ─────────────────────────────────────────────────────────────────────────────
class _ResultDishCard extends StatelessWidget {
  final Dish dish;
  final bool isDim;
  const _ResultDishCard({required this.dish, this.isDim = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DishDetailScreen(dish: dish)),
      ),
      child: Opacity(
        opacity: isDim ? 0.65 : 1.0,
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
              // Emoji box
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: isDim ? const Color(0xFFF5F5F5) : AppTheme.primaryPale,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(dish.emoji,
                      style: const TextStyle(fontSize: 30)),
                ),
              ),
              const SizedBox(width: 12),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            dish.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textDark,
                            ),
                          ),
                        ),
                        if (!isDim)
                          _MatchBadge(percentage: dish.matchPercentage),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.timer_outlined,
                            size: 11, color: AppTheme.textLight),
                        const SizedBox(width: 3),
                        Text(
                          dish.cookTime,
                          style: const TextStyle(
                              fontSize: 11, color: AppTheme.textLight),
                        ),
                        const SizedBox(width: 10),
                        Text(dish.difficultyEmoji,
                            style: const TextStyle(fontSize: 11)),
                        const SizedBox(width: 3),
                        Text(
                          dish.difficulty,
                          style: TextStyle(
                            fontSize: 11,
                            color: dish.difficultyColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (!isDim) ...[
                      // Match score bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: dish.matchPercentage / 100,
                          backgroundColor: AppTheme.chipBg,
                          valueColor: AlwaysStoppedAnimation<Color>(
                              dish.matchColor),
                          minHeight: 4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded,
                  color: AppTheme.primaryLight),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchBadge extends StatelessWidget {
  final double percentage;
  const _MatchBadge({required this.percentage});

  @override
  Widget build(BuildContext context) {
    Color color;
    if (percentage >= 100) {
      color = AppTheme.primary;
    } else if (percentage >= 66) {
      color = const Color(0xFF2ECC71);
    } else {
      color = const Color(0xFFF39C12);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.4), width: 1),
      ),
      child: Text(
        '${percentage.toInt()}%',
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);