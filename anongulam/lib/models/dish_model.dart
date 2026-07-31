import 'dart:ui';

import '../data/categories.dart';

/// Another way of cooking the same dish — e.g. "Adobong Puti" for Adobo.
///
/// A variant belongs to a parent [Dish] and is stored inside it, so it never
/// shows up on its own in Browse, the roulette or the match results. It only
/// carries what the detail screen shows differently from the parent; the
/// parent's category tags still apply.
class DishVariant {
  final String id;
  final String name;
  final String description;

  /// Variant photo — a Supabase Storage URL. Empty = falls back to the parent's.
  final String imagePath;

  /// Photo of this variant's ingredients list. Empty = none.
  final String ingredientsImagePath;

  final String priceRange;
  final String videoUrl;

  const DishVariant({
    required this.id,
    required this.name,
    this.description = '',
    this.imagePath = '',
    this.ingredientsImagePath = '',
    this.priceRange = Categories.defaultPriceRange,
    this.videoUrl = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'imagePath': imagePath,
        'ingredientsImagePath': ingredientsImagePath,
        'priceRange': priceRange,
        'videoUrl': videoUrl,
      };

  factory DishVariant.fromJson(Map<String, dynamic> json) {
    return DishVariant(
      id: json['id'] as String? ??
          'variant_${DateTime.now().microsecondsSinceEpoch}',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      imagePath: json['imagePath'] as String? ?? '',
      ingredientsImagePath: json['ingredientsImagePath'] as String? ?? '',
      priceRange: Categories.normalizePriceRange(
          json['priceRange'] as String? ?? Categories.defaultPriceRange),
      videoUrl: json['videoUrl'] as String? ?? '',
    );
  }
}

/// Core data model for a Filipino dish.
///
/// Fields map one-to-one onto what the admin Add Dish form can actually save.
class Dish {
  final String id;
  final String name;
  final String description;

  /// Dish photo — a Supabase Storage URL. Empty = no photo.
  final String imagePath;

  /// Photo of the ingredients list. Empty = none.
  final String ingredientsImagePath;

  /// Category tags: Manok, Baboy, Baka, Isda, Seafood, Gulay, Itlog
  final List<String> mainIngredients;

  /// Cooking style tags: Prito, Sabaw, Inihaw, Nilaga, steamed, Ma Sauce
  final List<String> dishTypes;

  /// Taste tags: Maasim, Matamis, mild, Malasa, Maanghang, Maalat
  final List<String> flavors;

  /// Estimated cost bracket: '50-100', '100-300', '300-1000'
  final String priceRange;

  final String videoUrl;

  /// Other versions of this same dish, added by the admin.
  final List<DishVariant> variants;

  /// Computed by the ranking engine — not stored permanently.
  /// Points earned under the weighted pointing system (can be fractional
  /// when a dish matches only part of a category's selections).
  double matchScore;
  double matchPercentage;

  /// Which of the user's selections this dish has, and which it lacks — the
  /// reason behind [matchPercentage]. Also computed by the ranking engine and
  /// not persisted; both are empty outside a recommendation run.
  List<String> matchedTags;
  List<String> missedTags;

  Dish({
    required this.id,
    required this.name,
    required this.description,
    this.imagePath = '',
    this.ingredientsImagePath = '',
    required this.mainIngredients,
    required this.dishTypes,
    required this.flavors,
    this.priceRange = Categories.defaultPriceRange,
    this.videoUrl = '',
    this.variants = const [],
    this.matchScore = 0.0,
    this.matchPercentage = 0.0,
    this.matchedTags = const [],
    this.missedTags = const [],
  });

  Dish copyWith({
    List<DishVariant>? variants,
    double? matchScore,
    double? matchPercentage,
    List<String>? matchedTags,
    List<String>? missedTags,
  }) {
    return Dish(
      id: id,
      name: name,
      description: description,
      imagePath: imagePath,
      ingredientsImagePath: ingredientsImagePath,
      mainIngredients: mainIngredients,
      dishTypes: dishTypes,
      flavors: flavors,
      priceRange: priceRange,
      videoUrl: videoUrl,
      variants: variants ?? this.variants,
      matchScore: matchScore ?? this.matchScore,
      matchPercentage: matchPercentage ?? this.matchPercentage,
      matchedTags: matchedTags ?? this.matchedTags,
      missedTags: missedTags ?? this.missedTags,
    );
  }

  /// A [Dish]-shaped view of one of this dish's variants, so the detail screen
  /// can render it with the parent's category tags. Anything the variant left
  /// blank falls back to the parent's value.
  Dish asVariant(DishVariant variant) {
    return Dish(
      id: '$id#${variant.id}',
      name: variant.name,
      description:
          variant.description.isEmpty ? description : variant.description,
      imagePath: variant.imagePath.isEmpty ? imagePath : variant.imagePath,
      ingredientsImagePath: variant.ingredientsImagePath.isEmpty
          ? ingredientsImagePath
          : variant.ingredientsImagePath,
      mainIngredients: mainIngredients,
      dishTypes: dishTypes,
      flavors: flavors,
      priceRange: variant.priceRange,
      videoUrl: variant.videoUrl.isEmpty ? videoUrl : variant.videoUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'imagePath': imagePath,
        'ingredientsImagePath': ingredientsImagePath,
        'mainIngredients': mainIngredients,
        'dishTypes': dishTypes,
        'flavors': flavors,
        'priceRange': priceRange,
        'videoUrl': videoUrl,
        'variants': variants.map((v) => v.toJson()).toList(),
      };

  /// Extra keys from older rows are ignored, so dishes saved by earlier
  /// versions still load.
  ///
  /// Tags are put through [Categories.normalize] on the way in, which is the
  /// one place that guarantees a loaded dish carries canonical, deduplicated,
  /// consistently ordered tags. A row hand-edited in Supabase to `steamed`
  /// heals itself here instead of silently never matching.
  factory Dish.fromJson(Map<String, dynamic> json) {
    return Dish(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      imagePath: json['imagePath'] as String? ?? '',
      ingredientsImagePath: json['ingredientsImagePath'] as String? ?? '',
      mainIngredients: Categories.normalizeIngredients(
          List<String>.from(json['mainIngredients'] ?? [])),
      dishTypes: Categories.normalizeDishTypes(
          List<String>.from(json['dishTypes'] ?? [])),
      flavors:
          Categories.normalizeFlavors(List<String>.from(json['flavors'] ?? [])),
      priceRange: Categories.normalizePriceRange(
          json['priceRange'] as String? ?? Categories.defaultPriceRange),
      videoUrl: json['videoUrl'] as String? ?? '',
      variants: ((json['variants'] as List?) ?? [])
          .map((e) => DishVariant.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  /// Human-readable match label based on percentage.
  String get matchLabel {
    if (matchPercentage >= 99.5) return 'Perfect Match';
    if (matchPercentage >= 70) return 'Great Match';
    if (matchPercentage >= 40) return 'Good Match';
    return 'Possible Match';
  }

  Color get matchColor {
    if (matchPercentage >= 99.5) return const Color(0xFFE64A19);
    if (matchPercentage >= 70) return const Color(0xFF2ECC71);
    if (matchPercentage >= 40) return const Color(0xFFF39C12);
    return const Color(0xFF9E9E9E);
  }
}
