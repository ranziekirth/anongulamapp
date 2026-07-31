import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../data/categories.dart';
import '../data/dish_store.dart';
import '../data/match_engine.dart';
import '../data/recommendation_log.dart';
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
  /// What the user picked, per category. One map rather than four parallel
  /// sets, so a section can be built and toggled generically.
  final Map<PreferenceCategory, Set<String>> _selections = {
    for (final category in PreferenceCategory.values) category: <String>{},
  };

  /// Categories the user marked as must-haves.
  final Set<PreferenceCategory> _hard = {};

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  Set<String> _selectedIn(PreferenceCategory category) =>
      _selections[category]!;

  @override
  void initState() {
    super.initState();
    if (widget.preselectedIngredient != null) {
      _selectedIn(PreferenceCategory.ingredient)
          .add(widget.preselectedIngredient!);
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

  bool get _canGenerate => _selections.values.any((s) => s.isNotEmpty);

  void _generateRecommendations() {
    final prefs = Preferences(
      ingredients: _selectedIn(PreferenceCategory.ingredient).toList(),
      dishTypes: _selectedIn(PreferenceCategory.dishType).toList(),
      flavors: _selectedIn(PreferenceCategory.flavor).toList(),
      priceRanges: _selectedIn(PreferenceCategory.price).toList(),
      hard: Set.of(_hard),
    );

    final result = MatchEngine.generate(
      dishes: DishStore.getAllDishes(),
      prefs: prefs,
    );

    // Returns straight away — the upload happens in the background so it
    // can't delay the results screen.
    final recommendationId = RecommendationLog.recommendationShown(
      prefs: prefs,
      result: result,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          result: result,
          prefs: prefs,
          recommendationId: recommendationId,
        ),
      ),
    );
  }

  void _clearAll() {
    setState(() {
      for (final selected in _selections.values) {
        selected.clear();
      }
      _hard.clear();
    });
  }

  int get _totalSelected =>
      _selections.values.fold(0, (sum, s) => sum + s.length);

  void _toggle(PreferenceCategory category, String item) {
    setState(() {
      final selected = _selectedIn(category);
      if (selected.contains(item)) {
        selected.remove(item);
      } else {
        selected.add(item);
      }
      // A must-have with nothing selected demands nothing, so drop the flag
      // rather than leave it armed and invisible.
      if (selected.isEmpty) _hard.remove(category);
    });
  }

  void _toggleMustHave(PreferenceCategory category) {
    setState(() {
      if (!_hard.remove(category)) _hard.add(category);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(
        title: const Text('Find My Ulam'),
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

                    // Told up front rather than after they've filled the form
                    // in and tapped through to an empty result.
                    if (DishStore.count == 0) ...[
                      _buildEmptyCatalogWarning(),
                      const SizedBox(height: 20),
                    ],
                    _buildSection(
                      stepNumber: '1',
                      title: 'Main Ingredient',
                      subtitle: 'Anong gusto mong sangkap?',
                      items: Categories.allIngredients,
                      category: PreferenceCategory.ingredient,
                    ),
                    const SizedBox(height: 20),
                    _buildSection(
                      stepNumber: '2',
                      title: 'Cooking Style',
                      subtitle: 'Paano mo gustong lutuin?',
                      items: Categories.allDishTypes,
                      category: PreferenceCategory.dishType,
                    ),
                    const SizedBox(height: 20),
                    _buildSection(
                      stepNumber: '3',
                      title: 'Flavor',
                      subtitle: 'Anong lasa ang hanap mo?',
                      items: Categories.allFlavors,
                      category: PreferenceCategory.flavor,
                    ),
                    const SizedBox(height: 20),
                    _buildSection(
                      stepNumber: '4',
                      title: 'Price Range',
                      subtitle: 'Magkano ang budget mo?',
                      items: Categories.allPriceRanges,
                      category: PreferenceCategory.price,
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
                              : AppTheme.accentSoft,
                          disabledBackgroundColor: AppTheme.accentSoft,
                        ),
                        child: Text(
                          _canGenerate
                              ? 'Find My Ulam'
                              : 'Select at least one option',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: _canGenerate
                                ? Colors.white
                                : Colors.white70,
                          ),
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
        ? (_totalSelected / 8).clamp(0.0, 1.0)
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
                _totalSelected == 0 ? 'Pick your preferences' : 'Looking good!',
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
      child: const Column(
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
    );
  }

  /// Nothing to search. The form still works — preferences are worth setting
  /// either way — but the dead end is signposted before they walk into it.
  Widget _buildEmptyCatalogWarning() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEFC178), width: 1),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFF8A5A00)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'No dishes have been added yet, so there is nothing to match '
              'against right now.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF8A5A00),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String stepNumber,
    required String title,
    required String subtitle,
    required List<String> items,
    required PreferenceCategory category,
  }) {
    final selected = _selectedIn(category);
    final isMustHave = _hard.contains(category);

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
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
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
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Only offered once something is picked — a must-have with
                // nothing selected would demand nothing.
                if (selected.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  _buildMustHaveToggle(category, isMustHave),
                  const SizedBox(width: 8),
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
                  onTap: () => _toggle(category, item),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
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
                          Categories.label(item),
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

          // Shown only while armed, so the consequence is explained at the
          // moment it applies instead of cluttering every section.
          if (isMustHave)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lock_rounded,
                      size: 13, color: AppTheme.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Dishes without your $title will be hidden, not just '
                      'ranked lower.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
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

  /// Turns a soft preference into a deal-breaker. Compact on purpose — it
  /// lives in a header row that already carries a title and a count.
  Widget _buildMustHaveToggle(PreferenceCategory category, bool isOn) {
    return GestureDetector(
      onTap: () => _toggleMustHave(category),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: isOn ? AppTheme.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isOn ? AppTheme.primary : AppTheme.divider,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isOn ? Icons.lock_rounded : Icons.lock_open_rounded,
              size: 12,
              color: isOn ? Colors.white : AppTheme.textLight,
            ),
            const SizedBox(width: 4),
            Text(
              'Must have',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isOn ? Colors.white : AppTheme.textLight,
              ),
            ),
          ],
        ),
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
          const Text(
            'Your Preferences',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 10),
          for (final category in PreferenceCategory.values)
            if (_selectedIn(category).isNotEmpty)
              _buildSummaryRow(
                _summaryLabels[category]!,
                _selectedIn(category).toList(),
                isMustHave: _hard.contains(category),
              ),
        ],
      ),
    );
  }

  static const Map<PreferenceCategory, String> _summaryLabels = {
    PreferenceCategory.ingredient: 'Ingredient',
    PreferenceCategory.dishType: 'Style',
    PreferenceCategory.flavor: 'Flavor',
    PreferenceCategory.price: 'Price',
  };

  Widget _buildSummaryRow(
    String label,
    List<String> values, {
    bool isMustHave = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Row(
              children: [
                if (isMustHave) ...[
                  const Icon(Icons.lock_rounded,
                      size: 11, color: AppTheme.primary),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: isMustHave
                          ? AppTheme.primary
                          : AppTheme.textLight,
                      fontWeight:
                          isMustHave ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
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
                    Border.all(color: AppTheme.accentSoft, width: 1),
                  ),
                  child: Text(
                    Categories.label(v),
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
}
