import 'dart:math' as math;

import '../models/dish_model.dart';

/// The four preference categories the selection screen collects.
enum PreferenceCategory { ingredient, dishType, flavor, price }

extension PreferenceCategoryLabel on PreferenceCategory {
  /// Lower-case name, for dropping into a sentence.
  String get label {
    switch (this) {
      case PreferenceCategory.ingredient:
        return 'main ingredient';
      case PreferenceCategory.dishType:
        return 'cooking style';
      case PreferenceCategory.flavor:
        return 'flavor';
      case PreferenceCategory.price:
        return 'budget';
    }
  }
}

/// One user's answers from the selection screen.
///
/// [hard] marks categories that act as deal-breakers instead of ranking
/// signals — see [MatchEngine.generate].
class Preferences {
  final List<String> ingredients;
  final List<String> dishTypes;
  final List<String> flavors;
  final List<String> priceRanges;

  /// Categories treated as must-haves. A dish matching none of the user's
  /// selections in one of these never reaches scoring, and the engine will
  /// never relax one to pad out thin results.
  final Set<PreferenceCategory> hard;

  const Preferences({
    this.ingredients = const [],
    this.dishTypes = const [],
    this.flavors = const [],
    this.priceRanges = const [],
    this.hard = const {},
  });

  /// The tags the user picked in [category].
  List<String> selectionsFor(PreferenceCategory category) {
    switch (category) {
      case PreferenceCategory.ingredient:
        return ingredients;
      case PreferenceCategory.dishType:
        return dishTypes;
      case PreferenceCategory.flavor:
        return flavors;
      case PreferenceCategory.price:
        return priceRanges;
    }
  }

  /// Every tag the user picked, in category order — used for the filters
  /// summary on the results screen.
  List<String> get allSelections =>
      [...ingredients, ...dishTypes, ...flavors, ...priceRanges];

  bool get isEmpty => allSelections.isEmpty;
}

/// The outcome of one recommendation run, split by how confident we are.
///
/// Keeping these apart is what lets the UI stop calling a 15% accident a
/// "match": only [matches] earned the word, and only [topPick] is strong
/// enough to crown.
class MatchResult {
  /// Scored at or above [MatchEngine.matchThreshold].
  final List<Dish> matches;

  /// Survived the filters and got scored, but too weak to present as a match.
  final List<Dish> nearMisses;

  /// Dropped by a hard filter — these violated a must-have, so they are not
  /// "weaker matches", they are wrong answers.
  final List<Dish> excluded;

  /// Soft categories set aside to find these results, in the order they were
  /// given up. Empty means every preference was honoured — when it isn't, the
  /// UI must say so rather than passing relaxed results off as exact ones.
  final List<PreferenceCategory> relaxed;

  /// How many dishes the recommender had to choose from.
  ///
  /// Carried so the UI can tell the user when the *catalog* is the problem
  /// rather than their preferences — "no match" reads as a failed search, and
  /// with an empty cookbook that is simply the wrong story.
  final int catalogSize;

  const MatchResult({
    this.matches = const [],
    this.nearMisses = const [],
    this.excluded = const [],
    this.relaxed = const [],
    this.catalogSize = 0,
  });

  /// The single best dish, but only when it clears
  /// [MatchEngine.topPickThreshold]. Null means "nothing here is good enough
  /// to headline" — the UI should not show a hero card.
  Dish? get topPick {
    if (matches.isEmpty) return null;
    final best = matches.first;
    return best.matchPercentage >= MatchEngine.topPickThreshold ? best : null;
  }

  /// Every dish that made it through filtering, best first.
  List<Dish> get ranked => [...matches, ...nearMisses];

  bool get wasRelaxed => relaxed.isNotEmpty;

  /// True when must-haves ruled out the whole catalog. There is nothing to
  /// rank and no amount of relaxing will help — the user has to change a
  /// must-have, and the UI should say exactly that.
  bool get blockedByMustHaves =>
      matches.isEmpty && nearMisses.isEmpty && excluded.isNotEmpty;

  /// True when the catalog had nothing to say about these preferences.
  bool get hasNothing => matches.isEmpty && nearMisses.isEmpty;

  /// No dishes exist at all. Nothing is wrong with what the user asked for.
  bool get catalogEmpty => catalogSize == 0;

  /// Enough dishes to rank, but few enough that the ranking is not worth much
  /// yet — worth admitting rather than presenting "best of four" as a verdict.
  bool get catalogThin =>
      catalogSize > 0 && catalogSize < MatchEngine.thinCatalog;
}

/// Turns a user's preferences into a ranked recommendation in three stages:
///
///   1. **Filter** — drop dishes that violate a hard (must-have) category.
///   2. **Score**  — award weighted points to everything that survived.
///   3. **Classify** — split by confidence so the UI only calls a dish a
///      "match" when it actually is one.
///
/// Scoring weights per category:
///   Main ingredient → 40 pts
///   Cooking style   → 25 pts
///   Flavor          → 20 pts
///   Price range     → 15 pts
///
/// Within a category, multi-select means "any of these will do": matching one
/// selection earns most of the points and matching more earns the rest — see
/// [_categoryScore]. Categories the user skipped are excluded from the
/// maximum, so the percentage only reflects what was actually asked for. A
/// dish matching everything the user picked scores 100%.
///
/// If too few dishes clear the bar, stages 2–3 are retried with soft
/// categories progressively set aside — see [_relaxationOrder]. What was given
/// up is reported back in [MatchResult.relaxed] so the user is told, never
/// silently handed loosened results.
class MatchEngine {
  static const double ingredientPoints = 40;
  static const double dishTypePoints = 25;
  static const double flavorPoints = 20;
  static const double pricePoints = 15;

  /// Minimum percentage before a dish may be called a match. Below this it is
  /// a near miss — still shown, but never labelled as something we found.
  static const double matchThreshold = 40;

  /// Minimum percentage before a dish is worth crowning as the top pick.
  static const double topPickThreshold = 70;

  /// How many matches we want before we stop relaxing preferences. One lonely
  /// result gives the user nothing to choose between.
  static const int minResults = 3;

  /// Share of a category's points earned by matching *any* one of the user's
  /// selections, with the remainder earned by matching more of them.
  ///
  /// 1.0 would make categories purely all-or-nothing; 0.0 would restore the
  /// old "must have all of them" behaviour. This is a starting guess — the
  /// click data from step 8 is what should eventually set it.
  static const double anyMatchCredit = 0.7;

  /// How far behind the best remaining dish another may be and still be
  /// promoted for variety. Keeps re-ranking cosmetic: a dish can never
  /// overtake one that is meaningfully better, only one it is level with.
  static const double diversitySlack = 8;

  /// Below this many dishes, the pool is too small for the ranking to carry
  /// much meaning and the UI says so instead of overselling the result.
  static const int thinCatalog = 8;

  static double _pointsFor(PreferenceCategory category) {
    switch (category) {
      case PreferenceCategory.ingredient:
        return ingredientPoints;
      case PreferenceCategory.dishType:
        return dishTypePoints;
      case PreferenceCategory.flavor:
        return flavorPoints;
      case PreferenceCategory.price:
        return pricePoints;
    }
  }

  static List<String> _tagsOf(Dish dish, PreferenceCategory category) {
    switch (category) {
      case PreferenceCategory.ingredient:
        return dish.mainIngredients;
      case PreferenceCategory.dishType:
        return dish.dishTypes;
      case PreferenceCategory.flavor:
        return dish.flavors;
      case PreferenceCategory.price:
        return [dish.priceRange];
    }
  }

  static MatchResult generate({
    required List<Dish> dishes,
    required Preferences prefs,

    /// Shuffles dishes that score the same. Defaults to today's date, so the
    /// order is stable all day and then moves on — tests pass a fixed value.
    int? varietySeed,
  }) {
    final seed = varietySeed ?? _todaySeed();

    // Nothing was asked for, so nothing can be a match — the whole catalog is
    // just a browse list.
    if (prefs.isEmpty) {
      return MatchResult(
        nearMisses: List.of(dishes),
        catalogSize: dishes.length,
      );
    }

    // ── 1. Filter ────────────────────────────────────────────────────────
    // Hard filters run once and are never revisited: a must-have the user
    // stated explicitly outranks our desire to fill the screen.
    final excluded = <Dish>[];
    final candidates = <Dish>[];
    for (final dish in dishes) {
      if (_passesHardFilters(dish, prefs)) {
        candidates.add(dish);
      } else {
        excluded.add(dish);
      }
    }
    // Either the cookbook is empty or the must-haves ruled out everything;
    // [MatchResult] can tell those apart from the catalog size.
    if (candidates.isEmpty) {
      return MatchResult(excluded: excluded, catalogSize: dishes.length);
    }

    // ── 2 & 3. Score and classify, relaxing only as far as needed ────────
    var best = _attempt(candidates, prefs, const {}, excluded, seed);
    if (best.matches.length >= minResults) return best;

    final relaxable = _relaxationOrder(prefs);
    for (var count = 1; count <= relaxable.length; count++) {
      final dropped = relaxable.take(count).toSet();

      // Never relax away everything — something has to do the ranking.
      if (_maxScore(prefs, dropped) == 0) break;

      final attempt = _attempt(candidates, prefs, dropped, excluded, seed);
      if (attempt.matches.length >= minResults) return attempt;

      // Strictly greater, so the least-relaxed attempt wins ties: we give up
      // as little of what the user asked for as possible.
      if (attempt.matches.length > best.matches.length) best = attempt;
    }
    return best;
  }

  /// The soft categories we're willing to set aside, cheapest signal first.
  ///
  /// Ascending point weight is the order, because the weights already encode
  /// how much each category matters. The main ingredient is never in here —
  /// it is the primary thing the user asked for, and a recommendation that
  /// ignores it isn't a recommendation. Neither is anything marked must-have.
  static List<PreferenceCategory> _relaxationOrder(Preferences prefs) {
    const order = [
      PreferenceCategory.price,
      PreferenceCategory.flavor,
      PreferenceCategory.dishType,
    ];
    return order
        .where((c) =>
            !prefs.hard.contains(c) && prefs.selectionsFor(c).isNotEmpty)
        .toList();
  }

  /// One scoring pass over the candidate pool with [dropped] categories left
  /// out of the percentage.
  static MatchResult _attempt(
    List<Dish> candidates,
    Preferences prefs,
    Set<PreferenceCategory> dropped,
    List<Dish> excluded,
    int seed,
  ) {
    final maxScore = _maxScore(prefs, dropped);
    final relaxed = dropped.toList();

    // Everything that reached scoring plus everything the filter dropped —
    // i.e. the whole catalog, without threading it through as a parameter.
    final catalogSize = candidates.length + excluded.length;

    if (maxScore == 0) {
      return MatchResult(
        nearMisses: List.of(candidates),
        excluded: excluded,
        relaxed: relaxed,
        catalogSize: catalogSize,
      );
    }

    final scored = candidates.map((dish) {
      double score = 0;
      double bonus = 0;

      // Recorded in category order (ingredient, style, flavor, price) so the
      // explanation on the card always reads the same way round.
      final matchedTags = <String>[];
      final missedTags = <String>[];

      for (final category in PreferenceCategory.values) {
        final selected = prefs.selectionsFor(category);
        if (selected.isEmpty) continue;

        final dishTags = _tagsOf(dish, category);
        final matched = _matchedTags(selected, dishTags);
        matchedTags.addAll(matched);
        missedTags.addAll(selected.where((s) => !matched.contains(s)));

        final points = _categoryPoints(
          matched: matched.length,
          selectedCount: selected.length,
          dishTagCount: dishTags.length,
          points: _pointsFor(category),
        );
        // A relaxed category no longer counts toward the percentage, but it
        // still breaks ties: among equally good dishes, one that happens to
        // fit the set-aside preference should surface first.
        if (dropped.contains(category)) {
          bonus += points;
        } else {
          score += points;
        }
      }

      return (
        dish: dish.copyWith(
          matchScore: score,
          matchPercentage: (score / maxScore) * 100,
          matchedTags: matchedTags,
          missedTags: missedTags,
        ),
        bonus: bonus,
      );
    }).toList();

    scored.sort((a, b) {
      // Rounded, because a fraction of a percent is not a real difference and
      // shouldn't be enough to freeze two dishes into a fixed order.
      final byScore = b.dish.matchPercentage
          .round()
          .compareTo(a.dish.matchPercentage.round());
      if (byScore != 0) return byScore;

      final byBonus = b.bonus.compareTo(a.bonus);
      if (byBonus != 0) return byBonus;

      // Genuinely tied, so break it on the day's shuffle rather than the
      // alphabet — otherwise Adobo leads every list forever.
      return _varietyRank(a.dish, seed).compareTo(_varietyRank(b.dish, seed));
    });

    final ranked = _diversify([for (final entry in scored) entry.dish]);
    return MatchResult(
      matches:
          ranked.where((d) => d.matchPercentage >= matchThreshold).toList(),
      nearMisses:
          ranked.where((d) => d.matchPercentage < matchThreshold).toList(),
      excluded: excluded,
      relaxed: relaxed,
      catalogSize: catalogSize,
    );
  }

  /// Today's date as a plain number. Changing daily is the point: the same
  /// preferences give a stable answer all day, then a fresh take tomorrow.
  static int _todaySeed() {
    final now = DateTime.now();
    return now.year * 10000 + now.month * 100 + now.day;
  }

  /// A dish's shuffle position for [seed].
  ///
  /// FNV-1a rather than [Object.hashCode], which makes no promise of being
  /// the same between app launches — the order would then jump around within
  /// a single day, which is exactly what this is meant to avoid.
  static int _varietyRank(Dish dish, int seed) {
    var hash = 0x811c9dc5;
    for (final unit in '${dish.id}:$seed'.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }

  /// Spreads out dishes built on the same main ingredient.
  ///
  /// Walks the sorted list and, at each position, prefers whichever of the
  /// equally-good candidates uses a main ingredient we've shown least. Only
  /// dishes within [diversitySlack] of the best one left may be promoted, so
  /// this can rearrange near-ties but never override real quality — and the
  /// first place is left alone entirely, because the top pick should be the
  /// actual best dish, not the most varied one.
  ///
  /// Quadratic in the worst case, but the inner scan stops at the edge of the
  /// slack window and the catalog is small.
  static List<Dish> _diversify(List<Dish> sorted) {
    if (sorted.length < 3) return sorted;

    final remaining = List.of(sorted);
    final picked = <Dish>[remaining.removeAt(0)];
    final shown = <String, int>{_primaryIngredient(picked.first): 1};

    while (remaining.isNotEmpty) {
      final best = remaining.first.matchPercentage;
      var chosen = 0;
      var fewestShown = -1;

      for (var i = 0; i < remaining.length; i++) {
        // Sorted, so once we're past the window nothing further qualifies.
        if (best - remaining[i].matchPercentage > diversitySlack) break;

        final count = shown[_primaryIngredient(remaining[i])] ?? 0;
        if (fewestShown == -1 || count < fewestShown) {
          fewestShown = count;
          chosen = i;
        }
      }

      final dish = remaining.removeAt(chosen);
      shown.update(_primaryIngredient(dish), (n) => n + 1, ifAbsent: () => 1);
      picked.add(dish);
    }
    return picked;
  }

  /// What a dish is "made of" for variety purposes. Untagged dishes share the
  /// empty bucket, which is fine — they're indistinguishable to us anyway.
  static String _primaryIngredient(Dish dish) =>
      dish.mainIngredients.isEmpty
          ? ''
          : dish.mainIngredients.first.toLowerCase();

  /// Total points on offer — only categories the user answered and we haven't
  /// [dropped] count, so skipping or relaxing a category can't drag every
  /// percentage down.
  static double _maxScore(
      Preferences prefs, Set<PreferenceCategory> dropped) {
    double max = 0;
    for (final category in PreferenceCategory.values) {
      if (dropped.contains(category)) continue;
      if (prefs.selectionsFor(category).isNotEmpty) {
        max += _pointsFor(category);
      }
    }
    return max;
  }

  /// A dish passes only if it matches at least one selection in every category
  /// the user marked as a must-have. Soft categories are ignored here — they
  /// influence the ranking in stage 2 instead.
  static bool _passesHardFilters(Dish dish, Preferences prefs) {
    for (final category in prefs.hard) {
      final selected = prefs.selectionsFor(category);
      if (selected.isEmpty) continue; // Nothing demanded in this category.
      if (_matchedTags(selected, _tagsOf(dish, category)).isEmpty) return false;
    }
    return true;
  }

  /// Points earned in one category.
  ///
  /// Multi-select in the UI reads as "any of these will do", so a single hit
  /// already earns [anyMatchCredit] of the category and matching more earns
  /// the rest. Dividing straight by the user's selection count — the old
  /// behaviour — treated multi-select as "must have all of these" and
  /// punished open-minded users: picking three flavors and getting one capped
  /// the category at a third, even though that user is perfectly happy.
  static double _categoryPoints({
    required int matched,
    required int selectedCount,
    required int dishTagCount,
    required double points,
  }) {
    if (matched == 0) return 0;

    // The most this dish could possibly have matched. A dish carries exactly
    // one price range and often a single flavor, so measuring it against the
    // user's selection count would cap it below full credit no matter how
    // well it fits.
    final achievable = math.min(selectedCount, dishTagCount);
    final coverage = matched / achievable;

    return points * (anyMatchCredit + (1 - anyMatchCredit) * coverage);
  }

  /// Which of the user's [selected] tags this dish carries, in the order the
  /// user picked them. Returned rather than counted so the same pass can both
  /// score the dish and explain the score.
  static List<String> _matchedTags(
      List<String> selected, List<String> dishTags) {
    final normalized = dishTags.map((t) => t.toLowerCase()).toSet();
    return [
      for (final tag in selected)
        if (normalized.contains(tag.toLowerCase())) tag,
    ];
  }
}
