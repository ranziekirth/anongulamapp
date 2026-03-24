import 'package:flutter/material.dart';
import '../models/dish_model.dart';

class DummyData {
  // ── Category Metadata ────────────────────────────────────────────

  static List<String> get allIngredients =>
      ['chicken', 'pork', 'beef', 'fish', 'seafood', 'vegetable', 'egg'];

  static List<String> get allDishTypes =>
      ['fried', 'saucy', 'soup', 'stewed', 'grilled', 'steamed', 'roasted'];

  static List<String> get allFlavors =>
      ['sour', 'sweet', 'salty', 'spicy', 'savory', 'mild'];

  static Map<String, String> get ingredientEmojis => {
    'chicken': '🍗',
    'pork': '🥩',
    'beef': '🐄',
    'fish': '🐟',
    'seafood': '🦐',
    'vegetable': '🥦',
    'egg': '🥚',
  };

  static Map<String, String> get dishTypeEmojis => {
    'fried': '🍳',
    'saucy': '🫕',
    'soup': '🍲',
    'stewed': '🥘',
    'grilled': '🔥',
    'steamed': '💨',
    'roasted': '🍖',
  };

  static Map<String, String> get flavorEmojis => {
    'sour': '🍋',
    'sweet': '🍯',
    'salty': '🧂',
    'spicy': '🌶️',
    'savory': '😋',
    'mild': '😊',
  };

  // ── Ranking Engine ───────────────────────────────────────────────

  /// Scores and sorts dishes based on user preferences.
  ///
  /// Weights:
  ///   Ingredient match  → 3 pts
  ///   Dish type match   → 2 pts
  ///   Flavor match      → 1 pt
  static List<Dish> rankDishes({
    required List<Dish> dishes,
    required List<String> selectedIngredients,
    required List<String> selectedDishTypes,
    required List<String> selectedFlavors,
  }) {
    final int maxScore =
        (selectedIngredients.isNotEmpty ? 3 : 0) +
            (selectedDishTypes.isNotEmpty ? 2 : 0) +
            (selectedFlavors.isNotEmpty ? 1 : 0);

    if (maxScore == 0) return List.from(dishes);

    final List<Dish> scored = dishes.map((dish) {
      int score = 0;

      if (selectedIngredients.isNotEmpty) {
        final hasIng = selectedIngredients.any(
                (i) => dish.mainIngredients.contains(i.toLowerCase()));
        if (hasIng) score += 3;
      }

      if (selectedDishTypes.isNotEmpty) {
        final hasType = selectedDishTypes
            .any((t) => dish.dishTypes.contains(t.toLowerCase()));
        if (hasType) score += 2;
      }

      if (selectedFlavors.isNotEmpty) {
        final hasFlavor = selectedFlavors
            .any((f) => dish.flavors.contains(f.toLowerCase()));
        if (hasFlavor) score += 1;
      }

      final double pct = (score / maxScore) * 100;
      return dish.copyWith(matchScore: score, matchPercentage: pct);
    }).toList();

    scored.sort((a, b) => b.matchScore.compareTo(a.matchScore));
    return scored;
  }

  // ── Dish Data ────────────────────────────────────────────────────

  static List<Dish> getAllDishes() {
    return [
      // ── 1. Chicken Adobo ───────────────────────────────────────
      Dish(
        id: 'd001',
        name: 'Chicken Adobo',
        description:
        'The unofficial national dish of the Philippines. Chicken braised in vinegar, soy sauce, garlic, and bay leaves until melt-in-your-mouth tender.',
        emoji: '🍗',
        cookTime: '45 mins',
        difficulty: 'Easy',
        mainIngredients: ['chicken'],
        dishTypes: ['stewed', 'saucy'],
        flavors: ['sour', 'salty', 'savory'],
        ingredientsList: [
          const DishIngredient(name: 'Chicken (cut into pieces)', amount: '1 kg'),
          const DishIngredient(name: 'Soy sauce', amount: '½ cup'),
          const DishIngredient(name: 'White vinegar', amount: '¼ cup'),
          const DishIngredient(name: 'Garlic cloves (crushed)', amount: '8 cloves'),
          const DishIngredient(name: 'Bay leaves (dahon ng laurel)', amount: '3 pieces'),
          const DishIngredient(name: 'Whole black peppercorns', amount: '1 tsp'),
          const DishIngredient(name: 'Water', amount: '1 cup'),
          const DishIngredient(name: 'Cooking oil', amount: '2 tbsp'),
          const DishIngredient(name: 'Sugar', amount: '1 tsp'),
        ],
        instructions: [
          'Combine chicken, soy sauce, vinegar, garlic, bay leaves, and peppercorns in a pot. Marinate for at least 30 minutes.',
          'Bring to a boil over medium-high heat without stirring. This keeps the vinegar from turning bitter.',
          'Lower heat, cover, and simmer for 20 minutes. Turn chicken pieces halfway through.',
          'Remove chicken from the sauce and set aside. Reserve the braising liquid.',
          'Heat oil in a pan over medium-high heat. Sear the chicken until golden brown on all sides.',
          'Return chicken to the pot with the reserved sauce. Add water and simmer uncovered for 10 minutes.',
          'Add sugar, taste, and adjust seasoning. Serve hot with lots of steamed rice.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=o0-8jBP5cDQ',
        referenceSource: 'Panlasang Pinoy',
      ),

      // ── 2. Sinigang na Baboy ───────────────────────────────────
      Dish(
        id: 'd002',
        name: 'Sinigang na Baboy',
        description:
        'A beloved sour soup made with pork ribs, fresh vegetables, and a tangy tamarind broth. Perfect on rainy days!',
        emoji: '🍲',
        cookTime: '60 mins',
        difficulty: 'Easy',
        mainIngredients: ['pork'],
        dishTypes: ['soup'],
        flavors: ['sour', 'savory'],
        ingredientsList: [
          const DishIngredient(name: 'Pork ribs (buto-buto)', amount: '1 kg'),
          const DishIngredient(name: 'Sinigang mix (tamarind)', amount: '1 packet (40g)'),
          const DishIngredient(name: 'Water', amount: '8 cups'),
          const DishIngredient(name: 'Tomatoes (quartered)', amount: '2 large'),
          const DishIngredient(name: 'Onion (quartered)', amount: '1 medium'),
          const DishIngredient(name: 'Radish (labanos, sliced)', amount: '1 medium'),
          const DishIngredient(name: 'String beans (sitaw, cut)', amount: '100g'),
          const DishIngredient(name: 'Eggplant (talong, sliced)', amount: '1 large'),
          const DishIngredient(name: 'Kangkong (water spinach)', amount: '1 bunch'),
          const DishIngredient(name: 'Fish sauce (patis)', amount: '3 tbsp'),
          const DishIngredient(name: 'Salt and pepper', amount: 'to taste'),
        ],
        instructions: [
          'In a large pot, boil water then add pork ribs, onions, and tomatoes.',
          'Skim off any foam or scum that rises to the surface.',
          'Lower heat and simmer for 35–40 minutes until pork is tender.',
          'Stir in the sinigang mix. Taste and season with fish sauce.',
          'Add radish and string beans. Cook for 3 minutes.',
          'Add eggplant slices. Cook for another 2 minutes.',
          'Drop in kangkong leaves, cook for 1 minute, then turn off the heat.',
          'Serve immediately with steamed white rice and fish sauce on the side.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=r1-YD_lF4XI',
        referenceSource: 'Kawaling Pinoy',
      ),

      // ── 3. Kare-Kare ───────────────────────────────────────────
      Dish(
        id: 'd003',
        name: 'Kare-Kare',
        description:
        'A festive oxtail stew in rich, golden peanut sauce with banana blossoms and vegetables. Always served with sautéed bagoong.',
        emoji: '🥜',
        cookTime: '2–3 hours',
        difficulty: 'Hard',
        mainIngredients: ['beef'],
        dishTypes: ['stewed', 'saucy'],
        flavors: ['savory', 'sweet'],
        ingredientsList: [
          const DishIngredient(name: 'Oxtail (or beef shank)', amount: '1.5 kg'),
          const DishIngredient(name: 'Peanut butter (creamy)', amount: '1 cup'),
          const DishIngredient(name: 'Toasted ground rice', amount: '¼ cup'),
          const DishIngredient(name: 'Annatto (achuete) powder', amount: '2 tbsp'),
          const DishIngredient(name: 'Banana blossoms (puso ng saging)', amount: '1 cup'),
          const DishIngredient(name: 'Eggplant (sliced)', amount: '2 medium'),
          const DishIngredient(name: 'String beans', amount: '100g'),
          const DishIngredient(name: 'Pechay or bok choy', amount: '1 bunch'),
          const DishIngredient(name: 'Garlic (minced)', amount: '6 cloves'),
          const DishIngredient(name: 'Onion (chopped)', amount: '1 large'),
          const DishIngredient(name: 'Bagoong alamang (shrimp paste)', amount: 'for serving'),
          const DishIngredient(name: 'Fish sauce and salt', amount: 'to taste'),
        ],
        instructions: [
          'Boil oxtail in water for 2 hours until very tender. Skim fat. Reserve the broth.',
          'Sauté garlic and onion in oil until soft. Add the cooked oxtail and sauté for 3 minutes.',
          'Pour in 4 cups of reserved broth. Bring to a simmer.',
          'Dissolve peanut butter in some broth and stir into the pot along with toasted ground rice to thicken.',
          'Add annatto powder for that signature golden color. Season with fish sauce and salt.',
          'Add eggplant, string beans, and banana blossoms. Cook for 5 minutes.',
          'Stir in pechay and cook for 1 minute. Adjust consistency with more broth if needed.',
          'Serve with sautéed bagoong alamang on the side.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=7jUjx7BCGGI',
        referenceSource: 'Panlasang Pinoy',
      ),

      // ── 4. Lechon Kawali ───────────────────────────────────────
      Dish(
        id: 'd004',
        name: 'Lechon Kawali',
        description:
        'Deep-fried pork belly with an explosively crispy skin and juicy, tender meat inside. A Filipino comfort food classic.',
        emoji: '🥩',
        cookTime: '90 mins',
        difficulty: 'Medium',
        mainIngredients: ['pork'],
        dishTypes: ['fried'],
        flavors: ['salty', 'savory'],
        ingredientsList: [
          const DishIngredient(name: 'Pork belly (liempo)', amount: '1 kg'),
          const DishIngredient(name: 'Salt', amount: '2 tbsp'),
          const DishIngredient(name: 'Whole peppercorns', amount: '1 tsp'),
          const DishIngredient(name: 'Bay leaves', amount: '3 pieces'),
          const DishIngredient(name: 'Garlic cloves (smashed)', amount: '6 cloves'),
          const DishIngredient(name: 'Water (for boiling)', amount: '6 cups'),
          const DishIngredient(name: 'Oil (for deep frying)', amount: '4 cups'),
        ],
        instructions: [
          'Boil pork belly with salt, peppercorns, bay leaves, and garlic for 45–60 minutes until tender.',
          'Remove pork and let it cool completely. Pat the skin very dry with paper towels.',
          'For maximum crispiness, refrigerate the boiled pork uncovered overnight.',
          'Score the skin all over with a fork. Rub lightly with salt.',
          'Heat deep-frying oil to 180°C (350°F) in a deep pot.',
          'Carefully lower the pork belly skin-side down into the hot oil.',
          'Fry for 15–20 minutes, turning carefully, until skin is blistered and very crispy.',
          'Drain on paper towels. Rest 5 minutes, then chop into pieces. Serve with lechon sauce.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=2Y1bfT5Uuic',
        referenceSource: 'Kawaling Pinoy',
      ),

      // ── 5. Tinolang Manok ──────────────────────────────────────
      Dish(
        id: 'd005',
        name: 'Tinolang Manok',
        description:
        'Comforting chicken soup with green papaya and chili leaves in a clear, aromatic ginger broth. Soul food at its finest.',
        emoji: '🍜',
        cookTime: '50 mins',
        difficulty: 'Easy',
        mainIngredients: ['chicken'],
        dishTypes: ['soup'],
        flavors: ['savory', 'mild'],
        ingredientsList: [
          const DishIngredient(name: 'Chicken (cut into pieces)', amount: '1 kg'),
          const DishIngredient(name: 'Green papaya (unripe, sliced)', amount: '1 medium'),
          const DishIngredient(name: 'Fresh ginger (julienned)', amount: '2-inch piece'),
          const DishIngredient(name: 'Garlic (minced)', amount: '4 cloves'),
          const DishIngredient(name: 'Onion (sliced)', amount: '1 medium'),
          const DishIngredient(name: 'Chili leaves (dahon ng sili)', amount: '1 cup'),
          const DishIngredient(name: 'Fish sauce (patis)', amount: '2 tbsp'),
          const DishIngredient(name: 'Chicken broth or water', amount: '6 cups'),
          const DishIngredient(name: 'Cooking oil', amount: '2 tbsp'),
          const DishIngredient(name: 'Salt and pepper', amount: 'to taste'),
        ],
        instructions: [
          'Heat oil and sauté ginger first, then garlic and onion until fragrant and golden.',
          'Add chicken pieces and cook until lightly browned on all sides.',
          'Splash in fish sauce and stir for 1 minute to develop flavor.',
          'Pour in broth and bring to a boil. Skim off any foam.',
          'Lower heat and simmer for 20–25 minutes until chicken is cooked through.',
          'Add green papaya slices and cook for 5–7 minutes until slightly tender.',
          'Season with salt and pepper to taste.',
          'Add chili leaves, give one stir, and immediately turn off the heat.',
          'Serve hot with steamed rice and fish sauce on the side.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=3U_XqXCbY_0',
        referenceSource: 'Panlasang Pinoy',
      ),

      // ── 6. Pinakbet ────────────────────────────────────────────
      Dish(
        id: 'd006',
        name: 'Pinakbet',
        description:
        'A nutritious Ilocano vegetable medley flavored with fermented shrimp paste. Every vegetable shines in this colorful, savory dish.',
        emoji: '🥦',
        cookTime: '35 mins',
        difficulty: 'Easy',
        mainIngredients: ['vegetable', 'pork'],
        dishTypes: ['stewed', 'saucy'],
        flavors: ['salty', 'savory'],
        ingredientsList: [
          const DishIngredient(name: 'Pork belly (cut into strips)', amount: '200g'),
          const DishIngredient(name: 'Bitter melon (ampalaya, sliced)', amount: '1 medium'),
          const DishIngredient(name: 'Eggplant (talong, sliced)', amount: '2 medium'),
          const DishIngredient(name: 'Okra (trimmed)', amount: '100g'),
          const DishIngredient(name: 'String beans (sitaw, cut 2-inch)', amount: '100g'),
          const DishIngredient(name: 'Squash (kalabasa, cubed)', amount: '200g'),
          const DishIngredient(name: 'Tomatoes (chopped)', amount: '2 medium'),
          const DishIngredient(name: 'Onion (chopped)', amount: '1 medium'),
          const DishIngredient(name: 'Garlic (minced)', amount: '4 cloves'),
          const DishIngredient(name: 'Bagoong alamang (shrimp paste)', amount: '3 tbsp'),
          const DishIngredient(name: 'Ginger (sliced)', amount: '1-inch piece'),
        ],
        instructions: [
          'Sauté garlic, ginger, onion, and tomatoes in oil until softened.',
          'Add pork belly strips and cook until lightly browned.',
          'Stir in bagoong alamang and mix well to coat the pork.',
          'Add squash with a splash of water. Cover and cook for 3 minutes.',
          'Layer in string beans, okra, and eggplant. Mix gently.',
          'Add bitter melon last and stir once to incorporate.',
          'Cover and steam on low heat for 8–10 minutes until all vegetables are tender.',
          'Avoid over-stirring to keep vegetables intact. Serve with steamed rice.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=8P7MEVKpOTw',
        referenceSource: 'Kawaling Pinoy',
      ),

      // ── 7. Bistek Tagalog ──────────────────────────────────────
      Dish(
        id: 'd007',
        name: 'Bistek Tagalog',
        description:
        'Filipino beef steak in a tangy soy-calamansi sauce, crowned with sweet caramelized onion rings. Simple but deeply satisfying.',
        emoji: '🥩',
        cookTime: '40 mins',
        difficulty: 'Easy',
        mainIngredients: ['beef'],
        dishTypes: ['saucy', 'stewed'],
        flavors: ['salty', 'sour', 'savory'],
        ingredientsList: [
          const DishIngredient(name: 'Beef sirloin (thinly sliced)', amount: '500g'),
          const DishIngredient(name: 'Soy sauce', amount: '¼ cup'),
          const DishIngredient(name: 'Calamansi juice (or lemon juice)', amount: '3 tbsp'),
          const DishIngredient(name: 'Onion (sliced into rings)', amount: '2 large'),
          const DishIngredient(name: 'Garlic (minced)', amount: '4 cloves'),
          const DishIngredient(name: 'Cooking oil', amount: '3 tbsp'),
          const DishIngredient(name: 'Water', amount: '½ cup'),
          const DishIngredient(name: 'Sugar', amount: '1 tsp'),
          const DishIngredient(name: 'Black pepper', amount: '½ tsp'),
        ],
        instructions: [
          'Marinate beef slices in soy sauce, calamansi juice, and black pepper for 30 minutes.',
          'Drain beef and reserve the marinade.',
          'Heat oil in a pan over high heat. Sear beef slices 1–2 minutes per side. Remove and set aside.',
          'In the same pan, sauté garlic until golden, then add onion rings.',
          'Cook onion rings until nicely caramelized, about 5 minutes.',
          'Pour in reserved marinade and water. Bring to a simmer.',
          'Return the beef. Cook for 5–8 minutes until tender.',
          'Add sugar to balance the tartness. Taste and adjust seasoning.',
          'Plate beef with caramelized onion rings on top. Serve with steamed rice.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=7B2GJlQb_O0',
        referenceSource: 'Panlasang Pinoy',
      ),

      // ── 8. Sweet and Sour Fish ─────────────────────────────────
      Dish(
        id: 'd008',
        name: 'Sweet and Sour Fish',
        description:
        'Crispy deep-fried fish drenched in a glossy, vibrant sweet-sour sauce with colorful bell peppers and pineapple chunks.',
        emoji: '🐟',
        cookTime: '30 mins',
        difficulty: 'Medium',
        mainIngredients: ['fish'],
        dishTypes: ['fried', 'saucy'],
        flavors: ['sweet', 'sour'],
        ingredientsList: [
          const DishIngredient(name: 'Whole tilapia or grouper', amount: '1 large (~700g)'),
          const DishIngredient(name: 'Cornstarch (for dredging)', amount: '½ cup'),
          const DishIngredient(name: 'Oil (for deep frying)', amount: '2 cups'),
          const DishIngredient(name: 'Mixed bell peppers (sliced)', amount: '2 medium'),
          const DishIngredient(name: 'Carrot (julienned)', amount: '1 medium'),
          const DishIngredient(name: 'Onion (sliced)', amount: '1 medium'),
          const DishIngredient(name: 'Pineapple chunks (canned)', amount: '½ cup'),
          const DishIngredient(name: 'Tomato ketchup', amount: '4 tbsp'),
          const DishIngredient(name: 'White sugar', amount: '2 tbsp'),
          const DishIngredient(name: 'White vinegar', amount: '2 tbsp'),
          const DishIngredient(name: 'Soy sauce', amount: '1 tbsp'),
          const DishIngredient(name: 'Cornstarch dissolved in ¼ cup water', amount: '1 tbsp'),
        ],
        instructions: [
          'Score the fish with diagonal cuts on both sides. Season with salt and pepper.',
          'Coat fish completely in cornstarch, shaking off excess.',
          'Deep fry in hot oil (175°C) for 8–10 minutes until golden and crispy. Set aside.',
          'Sauté onion, carrot, and bell peppers in a separate pan for 2 minutes.',
          'Add pineapple chunks and stir.',
          'Whisk together ketchup, vinegar, sugar, soy sauce, and ¼ cup water. Pour into pan.',
          'Add cornstarch slurry and stir constantly until sauce thickens and becomes glossy.',
          'Pour the hot sweet-sour sauce over the fried fish and serve immediately.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=X8eAq3qHT7A',
        referenceSource: 'Yummy Kitchen',
      ),

      // ── 9. Filipino Chicken Curry ──────────────────────────────
      Dish(
        id: 'd009',
        name: 'Filipino Chicken Curry',
        description:
        'Creamy, mildly spiced curry with coconut milk, potatoes, and carrots. Distinctly Filipino with a comforting Southeast Asian soul.',
        emoji: '🍛',
        cookTime: '45 mins',
        difficulty: 'Medium',
        mainIngredients: ['chicken'],
        dishTypes: ['saucy', 'stewed'],
        flavors: ['spicy', 'savory', 'sweet'],
        ingredientsList: [
          const DishIngredient(name: 'Chicken (cut into pieces)', amount: '1 kg'),
          const DishIngredient(name: 'Coconut milk', amount: '400ml (1 can)'),
          const DishIngredient(name: 'Potatoes (quartered)', amount: '2 medium'),
          const DishIngredient(name: 'Carrots (sliced)', amount: '2 medium'),
          const DishIngredient(name: 'Bell pepper (sliced)', amount: '1 large'),
          const DishIngredient(name: 'Curry powder', amount: '2 tbsp'),
          const DishIngredient(name: 'Garlic (minced)', amount: '6 cloves'),
          const DishIngredient(name: 'Onion (chopped)', amount: '1 large'),
          const DishIngredient(name: 'Ginger (minced)', amount: '1-inch piece'),
          const DishIngredient(name: 'Fish sauce (patis)', amount: '2 tbsp'),
          const DishIngredient(name: 'Cooking oil', amount: '2 tbsp'),
        ],
        instructions: [
          'Sauté garlic, onion, and ginger in oil over medium heat until fragrant.',
          'Add chicken and cook until lightly browned on the outside.',
          'Sprinkle in curry powder and stir to thoroughly coat the chicken.',
          'Add fish sauce and cook for 1 minute to bloom the spices.',
          'Pour in half the coconut milk. Add potatoes and carrots.',
          'Bring to a boil, then simmer covered for 15–20 minutes until vegetables are tender.',
          'Add bell pepper and remaining coconut milk. Stir gently.',
          'Simmer uncovered for 5 more minutes. Adjust seasoning.',
          'Serve generously over steamed rice.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=9iKQE5Pf6AQ',
        referenceSource: 'Panlasang Pinoy',
      ),

      // ── 10. Pork Menudo ────────────────────────────────────────
      Dish(
        id: 'd010',
        name: 'Pork Menudo',
        description:
        'Hearty pork and liver stew with potatoes, carrots, and bell peppers in a savory tomato sauce. A fiesta staple!',
        emoji: '🫕',
        cookTime: '50 mins',
        difficulty: 'Medium',
        mainIngredients: ['pork'],
        dishTypes: ['stewed', 'saucy'],
        flavors: ['savory', 'sweet'],
        ingredientsList: [
          const DishIngredient(name: 'Pork shoulder (cubed)', amount: '500g'),
          const DishIngredient(name: 'Pork liver (cubed)', amount: '200g'),
          const DishIngredient(name: 'Tomato sauce', amount: '250ml'),
          const DishIngredient(name: 'Potatoes (cubed)', amount: '2 medium'),
          const DishIngredient(name: 'Carrots (cubed)', amount: '2 medium'),
          const DishIngredient(name: 'Red bell pepper (diced)', amount: '1 medium'),
          const DishIngredient(name: 'Green peas', amount: '½ cup'),
          const DishIngredient(name: 'Soy sauce', amount: '2 tbsp'),
          const DishIngredient(name: 'Garlic (minced)', amount: '6 cloves'),
          const DishIngredient(name: 'Onion (chopped)', amount: '1 large'),
          const DishIngredient(name: 'Calamansi or lemon juice', amount: '2 tbsp'),
          const DishIngredient(name: 'Sugar', amount: '1 tsp'),
        ],
        instructions: [
          'Marinate pork liver in calamansi juice for 15 minutes to remove gaminess. Drain.',
          'Sauté garlic and onion until soft. Add pork shoulder and brown on all sides.',
          'Add soy sauce and stir for 2 minutes.',
          'Pour in tomato sauce and ¼ cup water. Simmer covered for 20 minutes.',
          'Add potatoes and carrots. Cover and cook for 10 minutes.',
          'Add liver and bell pepper. Cook uncovered for 5 minutes.',
          'Stir in green peas and sugar. Cook for 2 more minutes.',
          'Season with salt and pepper. Serve with steamed rice.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=Rf96MgLgH9s',
        referenceSource: 'Kawaling Pinoy',
      ),

      // ── 11. Filipino Pork BBQ ──────────────────────────────────
      Dish(
        id: 'd011',
        name: 'Filipino Pork BBQ',
        description:
        'Irresistibly sweet-savory skewered pork marinated in soy sauce, banana ketchup, and lemon soda. The smell alone draws a crowd!',
        emoji: '🍢',
        cookTime: '60 mins + marinade',
        difficulty: 'Easy',
        mainIngredients: ['pork'],
        dishTypes: ['grilled'],
        flavors: ['sweet', 'salty', 'savory'],
        ingredientsList: [
          const DishIngredient(name: 'Pork shoulder, thinly sliced', amount: '1 kg'),
          const DishIngredient(name: 'Soy sauce', amount: '½ cup'),
          const DishIngredient(name: 'Banana ketchup', amount: '¼ cup'),
          const DishIngredient(name: 'Calamansi or lemon juice', amount: '3 tbsp'),
          const DishIngredient(name: 'Brown sugar', amount: '4 tbsp'),
          const DishIngredient(name: 'Garlic (minced)', amount: '8 cloves'),
          const DishIngredient(name: '7-Up or Sprite', amount: '½ cup'),
          const DishIngredient(name: 'Black pepper', amount: '1 tsp'),
          const DishIngredient(name: 'Bamboo skewers (soaked in water)', amount: '20 pieces'),
        ],
        instructions: [
          'Whisk together soy sauce, banana ketchup, calamansi, sugar, garlic, soda, and pepper.',
          'Add pork slices and toss to coat. Marinate in the fridge for at least 4 hours or overnight.',
          'Thread marinated pork tightly onto bamboo skewers.',
          'Reserve remaining marinade in a small saucepan; simmer 5 minutes to make a basting sauce.',
          'Grill over charcoal or a gas grill on medium heat for 3–4 minutes each side.',
          'Brush generously with basting sauce every time you flip.',
          'Grill until caramelized with beautiful char marks and fully cooked through.',
          'Serve with steamed rice, ensaladang mangga, and spiced vinegar dip.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=xvAb_0mCGI8',
        referenceSource: 'Yummy Kitchen',
      ),

      // ── 12. Beef Caldereta ─────────────────────────────────────
      Dish(
        id: 'd012',
        name: 'Beef Caldereta',
        description:
        'A rich, deeply flavored beef stew with liver spread, olives, and melted cheese in a thick tomato sauce. The ultimate Filipino celebration dish.',
        emoji: '🥘',
        cookTime: '2 hours',
        difficulty: 'Medium',
        mainIngredients: ['beef'],
        dishTypes: ['stewed', 'saucy'],
        flavors: ['savory', 'spicy'],
        ingredientsList: [
          const DishIngredient(name: 'Beef chuck (cubed)', amount: '1 kg'),
          const DishIngredient(name: 'Tomato sauce', amount: '250ml'),
          const DishIngredient(name: 'Liver spread (Reno)', amount: '165g can'),
          const DishIngredient(name: 'Potatoes (quartered)', amount: '3 medium'),
          const DishIngredient(name: 'Carrots (sliced)', amount: '2 medium'),
          const DishIngredient(name: 'Red and green bell peppers', amount: '1 each'),
          const DishIngredient(name: 'Green olives', amount: '½ cup'),
          const DishIngredient(name: 'Cheddar cheese (grated)', amount: '½ cup'),
          const DishIngredient(name: 'Hot chili peppers (siling labuyo)', amount: '2 pieces'),
          const DishIngredient(name: 'Garlic (minced)', amount: '8 cloves'),
          const DishIngredient(name: 'Onion (chopped)', amount: '1 large'),
          const DishIngredient(name: 'Beef broth', amount: '2 cups'),
        ],
        instructions: [
          'Sauté garlic and onion in oil until fragrant. Add beef and sear until browned on all sides.',
          'Pour in beef broth. Bring to a boil, then simmer covered for 1 hour until beef is very tender.',
          'Add tomato sauce and liver spread. Stir until the liver spread is fully dissolved.',
          'Add potatoes and carrots. Cook for 10 minutes.',
          'Add bell peppers, olives, and chili peppers. Simmer for 10 more minutes.',
          'Stir in grated cheddar cheese until melted and incorporated into the sauce.',
          'Season generously with salt and pepper. The sauce should be thick and rich.',
          'Serve with steamed rice or crusty pandesal bread.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=h_XnVqd7V-4',
        referenceSource: 'Panlasang Pinoy',
      ),

      // ── 13. Lumpiang Shanghai ──────────────────────────────────
      Dish(
        id: 'd013',
        name: 'Lumpiang Shanghai',
        description:
        'Perfectly crispy Filipino spring rolls stuffed with seasoned ground pork and vegetables. No Filipino party is complete without these!',
        emoji: '🥟',
        cookTime: '45 mins',
        difficulty: 'Medium',
        mainIngredients: ['pork'],
        dishTypes: ['fried'],
        flavors: ['savory', 'salty'],
        ingredientsList: [
          const DishIngredient(name: 'Ground pork', amount: '500g'),
          const DishIngredient(name: 'Spring roll wrappers (lumpia wrappers)', amount: '30 pieces'),
          const DishIngredient(name: 'Carrots (finely diced)', amount: '1 medium'),
          const DishIngredient(name: 'Onion (finely chopped)', amount: '1 medium'),
          const DishIngredient(name: 'Garlic (minced)', amount: '4 cloves'),
          const DishIngredient(name: 'Egg', amount: '1 piece'),
          const DishIngredient(name: 'Soy sauce', amount: '2 tbsp'),
          const DishIngredient(name: 'Salt and pepper', amount: 'to taste'),
          const DishIngredient(name: 'Oil for deep frying', amount: '3 cups'),
          const DishIngredient(name: 'Sweet chili sauce (for dipping)', amount: 'as needed'),
        ],
        instructions: [
          'Combine ground pork, carrots, onion, garlic, egg, soy sauce, salt, and pepper. Mix thoroughly.',
          'Lay a spring roll wrapper diagonally. Place 1–2 tablespoons of filling near the bottom edge.',
          'Fold the bottom corner over the filling. Fold in both sides, then roll tightly.',
          'Seal the tip with a drop of water. Repeat for all remaining wrappers.',
          'Heat oil in a deep pan to 175°C (350°F).',
          'Fry lumpia in batches without overcrowding for 4–5 minutes until golden and crispy.',
          'Drain on paper towels.',
          'Serve hot with sweet chili sauce or banana ketchup for dipping.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=ZJRPMCBnsSQ',
        referenceSource: 'Kawaling Pinoy',
      ),

      // ── 14. Inihaw na Tilapia ──────────────────────────────────
      Dish(
        id: 'd014',
        name: 'Inihaw na Tilapia',
        description:
        'Beautifully charred whole tilapia stuffed with tomatoes, onions, and ginger, served with a fiery vinegar dipping sauce.',
        emoji: '🐠',
        cookTime: '30 mins',
        difficulty: 'Easy',
        mainIngredients: ['fish'],
        dishTypes: ['grilled'],
        flavors: ['salty', 'savory'],
        ingredientsList: [
          const DishIngredient(name: 'Whole tilapia (cleaned and scaled)', amount: '2 large'),
          const DishIngredient(name: 'Tomatoes (diced)', amount: '2 medium'),
          const DishIngredient(name: 'Onion (diced)', amount: '1 medium'),
          const DishIngredient(name: 'Garlic (minced)', amount: '4 cloves'),
          const DishIngredient(name: 'Soy sauce', amount: '3 tbsp'),
          const DishIngredient(name: 'Calamansi or lemon juice', amount: '2 tbsp'),
          const DishIngredient(name: 'Ginger (julienned)', amount: '1-inch piece'),
          const DishIngredient(name: 'Cooking oil (for brushing)', amount: '2 tbsp'),
          const DishIngredient(name: 'Salt and pepper', amount: 'to taste'),
          const DishIngredient(name: 'White vinegar with chili for dipping', amount: '½ cup'),
        ],
        instructions: [
          'Clean tilapia thoroughly. Make deep diagonal cuts on both sides.',
          'Season inside and out with salt, pepper, soy sauce, and calamansi juice.',
          'Mix tomatoes, onion, garlic, and ginger. Stuff the mixture inside the fish cavities.',
          'Marinate the stuffed fish for 15 minutes.',
          'Brush fish generously with oil to prevent sticking on the grill.',
          'Grill over medium-high charcoal heat for 8–10 minutes per side.',
          'Baste with soy sauce mixture while grilling for extra color and flavor.',
          'Fish is done when flesh flakes easily and skin is nicely charred.',
          'Serve with spiced white vinegar dipping sauce and steamed rice.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=5kZsVHxTOWs',
        referenceSource: 'Panlasang Pinoy',
      ),

      // ── 15. Ginataang Manok ────────────────────────────────────
      Dish(
        id: 'd015',
        name: 'Ginataang Manok',
        description:
        'Tender chicken simmered in luscious coconut milk with green papaya and chili. Creamy, mildly spicy, and irresistibly aromatic.',
        emoji: '🥥',
        cookTime: '50 mins',
        difficulty: 'Easy',
        mainIngredients: ['chicken'],
        dishTypes: ['stewed', 'saucy'],
        flavors: ['savory', 'spicy', 'sweet'],
        ingredientsList: [
          const DishIngredient(name: 'Chicken (cut into pieces)', amount: '1 kg'),
          const DishIngredient(name: 'Coconut milk (kakang gata)', amount: '400ml (1 can)'),
          const DishIngredient(name: 'Green papaya (unripe, cubed)', amount: '1 medium'),
          const DishIngredient(name: 'Long green chili (siling haba)', amount: '3 pieces'),
          const DishIngredient(name: 'Fresh ginger (sliced)', amount: '2-inch piece'),
          const DishIngredient(name: 'Garlic (minced)', amount: '6 cloves'),
          const DishIngredient(name: 'Onion (chopped)', amount: '1 medium'),
          const DishIngredient(name: 'Fish sauce (patis)', amount: '2 tbsp'),
          const DishIngredient(name: 'Cooking oil', amount: '2 tbsp'),
        ],
        instructions: [
          'Heat oil and sauté ginger first for fragrance, then add garlic and onion.',
          'Add chicken pieces and cook until the outside is lightly browned.',
          'Season with fish sauce and stir for 2 minutes.',
          'Pour in coconut milk and add the whole chili peppers.',
          'Bring to a gentle boil, then reduce to a low simmer.',
          'Cook uncovered for 20–25 minutes, stirring occasionally.',
          'Add cubed green papaya and stir gently.',
          'Simmer for 8–10 more minutes until papaya is tender.',
          'Taste and adjust seasoning. Sauce should be rich and creamy. Serve with steamed rice.',
        ],
        videoUrl: 'https://www.youtube.com/watch?v=B7wjdFEJuYU',
        referenceSource: 'Panlasang Pinoy',
      ),
    ];
  }
}