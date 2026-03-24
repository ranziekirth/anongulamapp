import 'dart:ui';
/// Represents a single ingredient with its name and measured amount.
class DishIngredient {
  final String name;
  final String amount;

  const DishIngredient({
    required this.name,
    required this.amount,
  });
}

/// Core data model for a Filipino dish.
class Dish {
  final String id;
  final String name;
  final String description;

  /// A single emoji that visually represents the dish.
  final String emoji;

  final String cookTime;
  final String difficulty;

  /// Category tags: chicken, pork, beef, fish, seafood, vegetable, egg
  final List<String> mainIngredients;

  /// Cooking style tags: fried, saucy, soup, stewed, grilled, steamed, roasted
  final List<String> dishTypes;

  /// Taste tags: sour, sweet, salty, spicy, savory, mild
  final List<String> flavors;

  final List<DishIngredient> ingredientsList;
  final List<String> instructions;

  final String videoUrl;
  final String referenceSource;

  /// Computed by the ranking engine — not stored permanently.
  int matchScore;
  double matchPercentage;

  Dish({
    required this.id,
    required this.name,
    required this.description,
    required this.emoji,
    required this.cookTime,
    required this.difficulty,
    required this.mainIngredients,
    required this.dishTypes,
    required this.flavors,
    required this.ingredientsList,
    required this.instructions,
    required this.videoUrl,
    required this.referenceSource,
    this.matchScore = 0,
    this.matchPercentage = 0.0,
  });

  Dish copyWith({int? matchScore, double? matchPercentage}) {
    return Dish(
      id: id,
      name: name,
      description: description,
      emoji: emoji,
      cookTime: cookTime,
      difficulty: difficulty,
      mainIngredients: mainIngredients,
      dishTypes: dishTypes,
      flavors: flavors,
      ingredientsList: ingredientsList,
      instructions: instructions,
      videoUrl: videoUrl,
      referenceSource: referenceSource,
      matchScore: matchScore ?? this.matchScore,
      matchPercentage: matchPercentage ?? this.matchPercentage,
    );
  }

  String get difficultyEmoji {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return '😊';
      case 'medium':
        return '🤔';
      case 'hard':
        return '😤';
      default:
        return '😊';
    }
  }

  Color get difficultyColor {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return const Color(0xFF2ECC71);
      case 'medium':
        return const Color(0xFFF39C12);
      case 'hard':
        return const Color(0xFFE74C3C);
      default:
        return const Color(0xFF2ECC71);
    }
  }

  /// Returns a human-readable match label based on percentage.
  String get matchLabel {
    if (matchPercentage >= 100) return 'Perfect Match! 🎯';
    if (matchPercentage >= 66) return 'Great Match! 👍';
    if (matchPercentage >= 33) return 'Good Match 😊';
    return 'Possible Match';
  }

  Color get matchColor {
    if (matchPercentage >= 100) return const Color(0xFFE8336D);
    if (matchPercentage >= 66) return const Color(0xFF2ECC71);
    if (matchPercentage >= 33) return const Color(0xFFF39C12);
    return const Color(0xFF9E9E9E);
  }
}