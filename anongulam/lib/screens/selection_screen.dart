import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/dummy_data.dart';
import '../models/dish_model.dart';
import 'results_screen.dart';

class SelectionScreen extends StatefulWidget {
  /// Optional pre-selected ingredient from quick filter on home screen.
  final String? preselectedIngredient;

  const SelectionScreen({super.key, this.preselectedIngredient});

  @override
  State<SelectionScreen> createState() => _SelectionScreenState();
}

class _SelectionScreenState extends State<SelectionScreen>
    with SingleTickerProviderStateMixin {
  final Set<String> _selectedIngredients = {};
  final Set<String> _selectedDishTypes = {};
  final Set<String> _selectedFlavors = {};

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    if (widget.preselectedIngredient != null) {
      _selectedIngredients.add(widget.preselectedIngredient!);
    }

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  bool get _canGenerate =>
      _selectedIngredients.isNotEmpty ||
          _selectedDishTypes.isNotEmpty ||
          _selectedFlavors.isNotEmpty;

  void _generateRecommendations() {
    final ranked = DummyData.rankDishes(
      dishes: DummyData.getAllDishes(),
      selectedIngredients: _selectedIngredients.toList(),
      selectedDishTypes: _selectedDishTypes.toList(),
      selectedFlavors: _selectedFlavors.toList(),
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          rankedDishes: ranked,
          selectedIngredients: _selectedIngredients.toList(),
          selectedDishTypes: _selectedDishTypes.toList(),
          selectedFlavors: _selectedFlavors.toList(),
        ),
      ),
    );
  }

  void _clearAll() {
    setState(() {
      _selectedIngredients.clear();
      _selectedDishTypes.clear();
      _selectedFlavors.clear();
    });
  }

  int get _totalSelected =>
      _selectedIngredients.length +
          _selectedDishTypes.length +
          _selectedFlavors.length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text('🔍', style: TextStyle(fontSize: 18)),
            SizedBox(width: 8),
            Text('Find My Ulam'),
          ],
        ),
        actions: [
          if (_totalSelected > 0)
            TextButton(
              onPressed: _clearAll,
              child: const Text(
                'Clear',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: Column(
          children: [
            // Progress indicator
            _buildProgressBar(),

            // Scrollable selections
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildIntroCard(),
                    const SizedBox(height: 20),
                    _buildSection(
                      stepNumber: '1',
                      emoji: '🥩',
                      title: 'Main Ingredient',
                      subtitle: 'What\'s your protein of choice?',
                      items: DummyData.allIngredients,
                      emojis: DummyData.ingredientEmojis,
                      selected: _selectedIngredients,
                      onTap: (item) => setState(() {
                        if (_selectedIngredients.contains(item)) {
                          _selectedIngredients.remove(item);
                        } else {
                          _selectedIngredients.add(item);
                        }
                      }),
                    ),
                    const SizedBox(height: 20),
                    _buildSection(
                      stepNumber: '2',
                      emoji: '🍳',
                      title: 'Cooking Style',
                      subtitle: 'How do you like it cooked?',
                      items: DummyData.allDishTypes,
                      emojis: DummyData.dishTypeEmojis,
                      selected: _selectedDishTypes,
                      onTap: (item) => setState(() {
                        if (_selectedDishTypes.contains(item)) {
                          _selectedDishTypes.remove(item);
                        } else {
                          _selectedDishTypes.add(item);
                        }
                      }),
                    ),
                    const SizedBox(height: 20),
                    _buildSection(
                      stepNumber: '3',
                      emoji: '😋',
                      title: 'Flavor Profile',
                      subtitle: 'What taste are you craving?',
                      items: DummyData.allFlavors,
                      emojis: DummyData.flavorEmojis,
                      selected: _selectedFlavors,
                      onTap: (item) => setState(() {
                        if (_selectedFlavors.contains(item)) {
                          _selectedFlavors.remove(item);
                        } else {
                          _selectedFlavors.add(item);
                        }
                      }),
                    ),
                    const SizedBox(height: 30),

                    // Summary
                    if (_totalSelected > 0) ...[
                      _buildSelectionSummary(),
                      const SizedBox(height: 20),
                    ],

                    // Generate Button
                    SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: ElevatedButton(
                        onPressed: _canGenerate ? _generateRecommendations : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _canGenerate
                              ? AppTheme.primary
                              : AppTheme.accentPink,
                          disabledBackgroundColor: AppTheme.accentPink,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('✨',
                                style: TextStyle(fontSize: 20)),
                            const SizedBox(width: 10),
                            Text(
                              _canGenerate
                                  ? 'Find My Ulam!'
                                  : 'Select at least one option',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: _canGenerate
                                    ? Colors.white
                                    : Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),
                    const Center(
                      child: Text(
                        'You can select multiple options in each category',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textLight,
                        ),
                      ),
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

  Widget _buildProgressBar() {
    final double progress = _totalSelected > 0
        ? (_totalSelected / 6).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      color: AppTheme.primary,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$_totalSelected selection${_totalSelected != 1 ? 's' : ''} made',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                _totalSelected == 0 ? 'Pick your preferences 👆' : 'Looking good! 🎯',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntroCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryLight, AppTheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Text('🍽️', style: TextStyle(fontSize: 40)),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Customize Your Ulam',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Select your preferences below and we\'ll rank the best dishes for you!',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String stepNumber,
    required String emoji,
    required String title,
    required String subtitle,
    required List<String> items,
    required Map<String, String> emojis,
    required Set<String> selected,
    required void Function(String) onTap,
  }) {
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              color: AppTheme.primaryPale,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                    color: AppTheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      stepNumber,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(emoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textLight,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                if (selected.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${selected.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Options grid
          Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: items.map((item) {
                final isSelected = selected.contains(item);
                return GestureDetector(
                  onTap: () => onTap(item),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primary
                          : AppTheme.chipBg,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.primary
                            : AppTheme.divider,
                        width: 1.5,
                      ),
                      boxShadow: isSelected
                          ? [
                        BoxShadow(
                          color: AppTheme.primary.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                          : [],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          emojis[item] ?? '🍴',
                          style: const TextStyle(fontSize: 18),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _capitalize(item),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : AppTheme.textMedium,
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.check_circle,
                              color: Colors.white, size: 14),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text('📋', style: TextStyle(fontSize: 18)),
              SizedBox(width: 8),
              Text(
                'Your Preferences',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_selectedIngredients.isNotEmpty)
            _buildSummaryRow('🥩 Ingredient', _selectedIngredients.toList()),
          if (_selectedDishTypes.isNotEmpty)
            _buildSummaryRow('🍳 Style', _selectedDishTypes.toList()),
          if (_selectedFlavors.isNotEmpty)
            _buildSummaryRow('😋 Flavor', _selectedFlavors.toList()),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, List<String> values) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children: values
                  .map(
                    (v) => Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryPale,
                    borderRadius: BorderRadius.circular(8),
                    border:
                    Border.all(color: AppTheme.accentPink, width: 1),
                  ),
                  child: Text(
                    _capitalize(v),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}