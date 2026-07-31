/// Category metadata used across the app (selection, add-dish, results).
///
/// These lists are the single source of truth for what a tag may be. The
/// strings themselves are the stored values, so the spelling here is the
/// canonical spelling — anything loaded from Supabase is mapped back onto it
/// by [normalize] rather than trusted as-is.
class Categories {
  static const List<String> allIngredients = [
    'Manok',
    'Baboy',
    'Baka',
    'Isda',
    'Seafood',
    'Gulay',
    'Itlog',
  ];

  static const List<String> allDishTypes = [
    'Prito',
    'Sabaw',
    'Inihaw',
    'Nilaga',
    'Steamed',
    'Ma Sauce',
  ];

  static const List<String> allFlavors = [
    'Maasim',
    'Matamis',
    'Mild',
    'Malasa',
    'Maanghang',
    'Maalat',
  ];

  static const List<String> allPriceRanges = ['50-100', '100-300', '300-1000'];

  /// Used when a stored price range is missing or unrecognised.
  static const String defaultPriceRange = '100-300';

  /// Most tags a dish may carry in one category.
  ///
  /// A dish tagged with every ingredient matches every search perfectly and
  /// parks itself at the top of the results forever, so the cap is a ranking
  /// safeguard as much as a tidiness rule. Three is enough to describe a
  /// dish; more usually means the admin was hedging.
  static const int maxTagsPerCategory = 3;

  /// Display text for tags that aren't already written the way we show them.
  static const Map<String, String> displayLabels = {
    '50-100': '₱50 – ₱100',
    '100-300': '₱100 – ₱300',
    '300-1000': '₱300 – ₱1000',
  };

  /// Returns the display label for a tag, falling back to the tag itself.
  static String label(String tag) => displayLabels[tag] ?? tag;

  /// The canonical spelling of [tag] within [known], or null if it isn't one
  /// of ours. Case- and whitespace-insensitive, so a row saved as `steamed`
  /// or ` Manok ` still resolves.
  static String? canonical(String tag, List<String> known) {
    final needle = tag.trim().toLowerCase();
    for (final option in known) {
      if (option.toLowerCase() == needle) return option;
    }
    return null;
  }

  /// Cleans a stored tag list: canonical spelling, no duplicates, no unknown
  /// values, always in the order the category declares them.
  ///
  /// Unknown tags are dropped rather than kept. Nothing in the app can ever
  /// match one — the selection screen only offers tags from these lists — so
  /// keeping it would be dead weight that also drags the dish's score down,
  /// since the matcher measures coverage against how many tags a dish has.
  ///
  /// The fixed ordering matters beyond neatness: ranking uses a dish's first
  /// main ingredient to spread out similar results, so tag order has to be a
  /// property of the data, not of the order the admin happened to tap.
  static List<String> normalize(Iterable<String> tags, List<String> known) {
    final found = <String>{};
    for (final tag in tags) {
      final match = canonical(tag, known);
      if (match != null) found.add(match);
    }
    return [
      for (final option in known)
        if (found.contains(option)) option,
    ];
  }

  static List<String> normalizeIngredients(Iterable<String> tags) =>
      normalize(tags, allIngredients);

  static List<String> normalizeDishTypes(Iterable<String> tags) =>
      normalize(tags, allDishTypes);

  static List<String> normalizeFlavors(Iterable<String> tags) =>
      normalize(tags, allFlavors);

  /// A dish carries exactly one price range, so an unrecognised value falls
  /// back to the default rather than leaving the dish unpriced.
  static String normalizePriceRange(String value) =>
      canonical(value, allPriceRanges) ?? defaultPriceRange;
}
