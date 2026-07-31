import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import '../theme/app_theme.dart';
import '../data/categories.dart';
import '../data/match_engine.dart';
import '../data/recommendation_log.dart';
import '../models/dish_model.dart';
import '../widgets/dish_image.dart';
import 'dish_detail_screen.dart';
import 'main_screen.dart';

class ResultsScreen extends StatefulWidget {
  final MatchResult result;
  final Preferences prefs;

  /// Ties any dish opened from here back to the run that suggested it. Null
  /// when the run wasn't logged — taps are then recorded on their own.
  final String? recommendationId;

  const ResultsScreen({
    super.key,
    required this.result,
    required this.prefs,
    this.recommendationId,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  /// Cards shown per section before a "Show more" button takes over.
  ///
  /// Nobody reads past the first handful, and every card beyond that is
  /// layout work and an image fetch for something the user will not look at.
  static const _initialVisible = 8;
  static const _pageSize = 10;

  /// Height of the hero header when fully expanded, above the status bar.
  /// Sized so the eyebrow, the title and the count pills each get their own
  /// line with room to spare.
  static const _headerExpanded = 186.0;

  /// Section key to how many of its dishes are currently shown.
  final Map<String, int> _visible = {};

  MatchResult get result => widget.result;
  Preferences get prefs => widget.prefs;

  int _limitFor(String section) => _visible[section] ?? _initialVisible;

  void _showMore(String section, int total) {
    setState(() {
      _visible[section] = math.min(_limitFor(section) + _pageSize, total);
    });
  }

  /// Opens a dish, recording where in the list it was chosen from first.
  ///
  /// The rank is the position across the whole ranked list, so a tap on the
  /// third near miss is distinguishable from a tap on the third match — that
  /// distinction is the point of collecting this.
  void _openDish(
    BuildContext context,
    Dish dish,
    String section,
    int rank,
  ) {
    RecommendationLog.dishOpened(
      recommendationId: widget.recommendationId,
      dish: dish,
      rank: rank,
      section: section,
    );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DishDetailScreen(dish: dish)),
    );
  }

  /// Where back goes from here — Home, not the picks that produced this run.
  ///
  /// Results are the end of the flow, not a step inside it. Landing back on
  /// the selection screen with every tag still ticked reads as "that didn't
  /// work, try again" and leaves the user re-running a search they already
  /// have the answer to. Refining is still one tap away, but it is now a
  /// choice rather than the only exit.
  void _goHome() => MainScreen.openTab(context, MainScreen.homeTab);

  @override
  Widget build(BuildContext context) {
    final matches = result.matches;

    // A near miss that scored nothing at all isn't "close" — it's unrelated,
    // and gets labelled that way rather than being dressed up as a result.
    final nearMisses =
        result.nearMisses.where((d) => d.matchPercentage > 0).toList();
    final unrelated =
        result.nearMisses.where((d) => d.matchPercentage <= 0).toList();

    // Null unless the best dish is genuinely strong — a weak result no longer
    // gets crowned just for being first.
    final topPick = result.topPick;
    final otherMatches = topPick == null ? matches : matches.skip(1).toList();

    // Position across the whole ranked list, so a logged tap says where the
    // dish actually sat rather than where it sat within its own section.
    final ranks = {
      for (var i = 0; i < result.ranked.length; i++) result.ranked[i].id: i,
    };
    int rankOf(Dish dish) => ranks[dish.id] ?? -1;

    return PopScope(
      // The system back gesture and the header arrow are the same door, so
      // both lead to Home — see [_goHome].
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goHome();
      },
      child: Scaffold(
        backgroundColor: AppTheme.primaryPale,
        body: CustomScrollView(
          slivers: [
            // ── Hero header ────────────────────────────────────────
            _buildHeader(matches.length, nearMisses.length),

            // ── Everything above the lists ─────────────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFiltersSummary(),
                    const SizedBox(height: 20),

                    // No dishes exist at all — nothing is wrong with what they
                    // asked for, so don't report it as a failed search.
                    if (result.catalogEmpty) ...[
                      _buildEmptyCatalogNotice(),
                      const SizedBox(height: 20),
                    ],

                    // Ranking a handful of dishes isn't worth much; say so
                    // rather than dressing it up as a considered verdict.
                    if (result.catalogThin) ...[
                      _buildThinCatalogNotice(),
                      const SizedBox(height: 20),
                    ],

                    // Owning up to any preference we had to set aside.
                    if (result.wasRelaxed) ...[
                      _buildRelaxedNotice(),
                      const SizedBox(height: 20),
                    ],

                    // Must-haves left nothing to rank — no list to show.
                    if (result.blockedByMustHaves) ...[
                      _buildBlockedNotice(),
                      const SizedBox(height: 20),
                    ],

                    // Top pick hero — only when one dish is genuinely strong.
                    if (topPick != null) ...[
                      _buildTopPickLabel(),
                      const SizedBox(height: 10),
                      _TopPickCard(
                        dish: topPick,
                        onOpen: () => _openDish(
                            context, topPick, 'topPick', rankOf(topPick)),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ],
                ),
              ),
            ),

            // ── Result lists ───────────────────────────────────────
            // Each is its own sliver so cards build as they scroll into view
            // rather than all at once.
            ..._buildDishSection(
              key: 'match',
              title: topPick != null
                  ? 'More Matches (${otherMatches.length})'
                  : 'Matched Dishes (${otherMatches.length})',
              dishes: otherMatches,
              rankOf: rankOf,
            ),

            ..._buildDishSection(
              key: 'nearMiss',
              title: 'Close, But Not Quite (${nearMisses.length})',
              subtitle: matches.isEmpty
                  ? 'Nothing hit your preferences strongly, but these came '
                      'closest.'
                  : 'These only touch a little of what you picked.',
              dishes: nearMisses,
              rankOf: rankOf,
              isDim: true,
            ),

            ..._buildDishSection(
              key: 'unrelated',
              title: 'Other Dishes You Might Like (${unrelated.length})',
              subtitle:
                  'These don\'t match your filters but are still delicious!',
              dishes: unrelated,
              rankOf: rankOf,
              isDim: true,
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 30),
              sliver: SliverToBoxAdapter(child: _buildFooterActions(context)),
            ),
          ],
        ),
      ),
    );
  }

  /// The hero at the top of the results.
  ///
  /// One [LayoutBuilder]-driven header rather than a [FlexibleSpaceBar]: that
  /// widget lays its `background` and its `title` out independently, and at
  /// this height the two landed on top of each other — the expanded title and
  /// the toolbar one printed through each other, unreadably. Driving both from
  /// a single collapse fraction is what keeps them apart, and lets them
  /// cross-fade instead of merely coexisting.
  Widget _buildHeader(int matchCount, int nearMissCount) {
    // Counts worth putting in the header: what was found, what nearly made
    // it, and how much was searched to get there. Anything empty is dropped
    // rather than shown as a zero.
    final stats = <_HeaderStat>[
      if (matchCount > 0)
        _HeaderStat(
          Icons.check_circle_rounded,
          '$matchCount match${matchCount != 1 ? 'es' : ''}',
        ),
      if (nearMissCount > 0)
        _HeaderStat(Icons.adjust_rounded, '$nearMissCount close'),
      if (result.catalogSize > 0)
        _HeaderStat(
          Icons.restaurant_menu_rounded,
          'from ${result.catalogSize} dish'
              '${result.catalogSize != 1 ? 'es' : ''}',
        ),
    ];

    return SliverAppBar(
      pinned: true,
      expandedHeight: _headerExpanded,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      // The gradient is painted by [flexibleSpace], which is transparent to
      // the framework — so the status bar icons have to be told to stay light
      // rather than being picked from the (transparent) background color.
      systemOverlayStyle: SystemUiOverlayStyle.light,
      // The header draws its own back button, which has to sit inside the
      // same stack as the title it shares a row with.
      automaticallyImplyLeading: false,
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final top = MediaQuery.of(context).padding.top;
          final minHeight = kToolbarHeight + top;
          final maxHeight = _headerExpanded + top;
          // 1 while fully expanded, 0 once collapsed to the toolbar.
          final t = ((constraints.maxHeight - minHeight) /
                  (maxHeight - minHeight))
              .clamp(0.0, 1.0);

          return _ResultsHeader(
            t: t,
            topPadding: top,
            eyebrow: _headline(matchCount),
            stats: stats,
            onBack: _goHome,
          );
        },
      ),
    );
  }

  /// A titled list of dishes, as slivers.
  ///
  /// The cards go in a [SliverList.builder] so only what's on screen is
  /// built, and the list starts capped at [_initialVisible] — with a large
  /// catalog the tail is a long scroll of dishes nobody asked about, and
  /// every one of them costs an image load.
  List<Widget> _buildDishSection({
    required String key,
    required String title,
    required List<Dish> dishes,
    required int Function(Dish) rankOf,
    String? subtitle,
    bool isDim = false,
  }) {
    if (dishes.isEmpty) return const [];

    final limit = math.min(_limitFor(key), dishes.length);
    final remaining = dishes.length - limit;

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionLabel(title),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textLight,
                  ),
                ),
              ],
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.builder(
          itemCount: limit,
          itemBuilder: (context, index) {
            final dish = dishes[index];
            return _ResultDishCard(
              dish: dish,
              isDim: isDim,
              onOpen: () => _openDish(context, dish, key, rankOf(dish)),
            );
          },
        ),
      ),
      if (remaining > 0)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          sliver: SliverToBoxAdapter(
            child: _buildShowMoreButton(key, dishes.length, remaining),
          ),
        ),
    ];
  }

  Widget _buildShowMoreButton(String key, int total, int remaining) {
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        onPressed: () => _showMore(key, total),
        icon: const Icon(Icons.expand_more_rounded, size: 18),
        label: Text(
          'Show $remaining more',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        style: TextButton.styleFrom(
          foregroundColor: AppTheme.primary,
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  /// Headline above "Your Recommendations". Never claims a clean match when
  /// preferences had to be relaxed to get one.
  String _headline(int matchCount) {
    if (result.catalogEmpty) return 'Nothing to search yet';
    if (result.blockedByMustHaves) return 'No dish fits your must-haves';
    if (matchCount == 0) return 'Hmm, no strong match...';
    if (result.wasRelaxed) {
      return 'Closest $matchCount we could find';
    }
    return 'We found $matchCount match${matchCount != 1 ? 'es' : ''}';
  }

  /// "flavor" · "flavor and budget" · "budget, flavor and cooking style"
  static String _joinCategories(List<PreferenceCategory> categories) {
    final labels = [for (final c in categories) c.label];
    if (labels.length == 1) return labels.first;
    return '${labels.sublist(0, labels.length - 1).join(', ')} '
        'and ${labels.last}';
  }

  /// Tells the user which preference we set aside and why. Showing loosened
  /// results is fine; showing them unlabelled is what breaks trust.
  Widget _buildRelaxedNotice() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEFC178), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded,
              size: 18, color: Color(0xFF8A5A00)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'We widened your search',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF8A5A00),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Too few dishes matched everything you picked, so we set '
                  'aside your ${_joinCategories(result.relaxed)} to find these.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8A5A00),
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

  /// The cookbook is empty. This isn't a failed search and shouldn't read
  /// like one — there was simply nothing to search.
  Widget _buildEmptyCatalogNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider, width: 1),
      ),
      child: Column(
        children: [
          const Icon(Icons.menu_book_outlined,
              size: 40, color: AppTheme.primaryLight),
          const SizedBox(height: 12),
          const Text(
            'No dishes yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'The cookbook is still empty, so there was nothing to match '
            'against. Your preferences were fine — check back once some '
            'dishes have been added.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textLight,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  /// Enough to rank, but not enough for the ranking to mean much.
  Widget _buildThinCatalogNotice() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppTheme.chipBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome_outlined,
              size: 17, color: AppTheme.textLight),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Only ${result.catalogSize} dish'
              '${result.catalogSize != 1 ? 'es' : ''} in the cookbook so far, '
              'so there is not much to choose between. Recommendations get '
              'sharper as more are added.',
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textLight,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Must-haves are never relaxed, so when they rule out everything the only
  /// way forward is for the user to change one.
  Widget _buildBlockedNotice() {
    final count = result.excluded.length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEFB0A0), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.error_outline_rounded,
                  size: 18, color: Color(0xFFC0392B)),
              SizedBox(width: 8),
              Text(
                'Nothing fits your must-haves',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'All $count dish${count != 1 ? 'es' : ''} were ruled out. We kept '
            'your must-haves instead of guessing — tap below to loosen one.',
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textLight,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersSummary() {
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
          const Row(
            children: [
              Icon(Icons.filter_alt_outlined,
                  size: 16, color: AppTheme.primary),
              SizedBox(width: 6),
              Text(
                'Your Filters',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final category in PreferenceCategory.values)
                for (final tag in prefs.selectionsFor(category))
                  _FilterChip(
                    label: Categories.label(tag),
                    isMustHave: prefs.hard.contains(category),
                  ),
            ],
          ),
          if (prefs.hard.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lock_rounded,
                    size: 12, color: AppTheme.primary),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Locked filters are must-haves — dishes without your '
                    '${_joinCategories(prefs.hard.toList())} were hidden.',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textLight,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ],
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
              Icon(Icons.workspace_premium_rounded,
                  size: 15, color: Colors.white),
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

  /// The two ways out of the results, in the order a user wants them.
  ///
  /// Refining goes back to the picks — that route is still on the stack, so a
  /// plain pop lands on them with everything as it was left. Home is the
  /// second exit, spelled out here because the bottom bar is not on screen
  /// and back no longer retraces the flow.
  Widget _buildFooterActions(BuildContext context) {
    return Column(
      children: [
        SizedBox(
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
                borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _goHome,
          icon: const Icon(Icons.home_rounded, size: 18),
          label: const Text(
            'Back to Home',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.textLight,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }

}

// ─────────────────────────────────────────────────────────────────────────────
// Hero Header
// ─────────────────────────────────────────────────────────────────────────────

/// One count shown in the header strip.
class _HeaderStat {
  final IconData icon;
  final String label;

  const _HeaderStat(this.icon, this.label);
}

/// The results header drawn for a given collapse fraction [t], where 1 is
/// fully expanded and 0 is collapsed to a plain toolbar.
///
/// The expanded block and the compact title occupy different rows and never
/// both hold the floor: they cross-fade on either side of the collapse, so
/// there is no point in the scroll where two titles are legible at once.
class _ResultsHeader extends StatelessWidget {
  final double t;
  final double topPadding;

  /// The status line above the title — "We found 7 matches", or the reason
  /// there aren't any.
  final String eyebrow;

  final List<_HeaderStat> stats;
  final VoidCallback onBack;

  const _ResultsHeader({
    required this.t,
    required this.topPadding,
    required this.eyebrow,
    required this.stats,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    // The expanded block clears out over the first third of the collapse so
    // the compact title has an empty header to arrive into.
    final expandedFade = ((t - 0.3) / 0.7).clamp(0.0, 1.0);
    final collapsedFade = ((0.45 - t) / 0.45).clamp(0.0, 1.0);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(gradient: AppTheme.heroGradient),
            ),
            // Soft shapes, kept off the text column on the left.
            Positioned(right: -48, top: -58, child: _bubble(170, 0.09)),
            Positioned(right: 54, bottom: -66, child: _bubble(120, 0.06)),
            // Scrim, so the eyebrow stays readable over the lighter orange.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.22),
                    ],
                    stops: const [0.45, 1.0],
                  ),
                ),
              ),
            ),

            // ── Toolbar row: back button, plus the compact title ──
            Positioned(
              top: topPadding,
              left: 0,
              right: 0,
              height: kToolbarHeight,
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  _HeaderBackButton(onTap: onBack),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Opacity(
                      opacity: collapsedFade,
                      child: const Text(
                        'Your Recommendations',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
              ),
            ),

            // ── Expanded block ────────────────────────────────────
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: Opacity(
                opacity: expandedFade,
                // Drifts down as it goes, so the collapse reads as the title
                // moving up into the bar rather than a plain dissolve.
                child: Transform.translate(
                  offset: Offset(0, 14 * (1 - t)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome_rounded,
                              size: 14, color: Colors.white70),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              eyebrow,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      // Scaled down rather than wrapped: a second line here
                      // would run into the toolbar row above it.
                      const FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Your Recommendations',
                          maxLines: 1,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.6,
                            height: 1.1,
                            shadows: [
                              Shadow(
                                color: Colors.black26,
                                blurRadius: 10,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (stats.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            children: [
                              for (final stat in stats) ...[
                                _HeaderPill(stat: stat),
                                const SizedBox(width: 7),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(double size, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final _HeaderStat stat;

  const _HeaderPill({required this.stat});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(stat.icon, size: 12, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            stat.label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Back arrow for the header. A translucent disc rather than a bare icon —
/// it has to stay visible against both the light top of the gradient and the
/// dish photos that scroll under it once collapsed.
class _HeaderBackButton extends StatelessWidget {
  final VoidCallback onTap;

  const _HeaderBackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Back to home',
      child: Material(
        color: Colors.white.withValues(alpha: 0.16),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const SizedBox(
            width: 40,
            height: 40,
            child: Icon(Icons.arrow_back_rounded,
                color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Top Pick Hero Card
// ─────────────────────────────────────────────────────────────────────────────
class _TopPickCard extends StatelessWidget {
  final Dish dish;

  /// Navigation lives with the screen, which is the only thing that knows
  /// where this card sits in the results it logged.
  final VoidCallback onOpen;

  const _TopPickCard({required this.dish, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpen,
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
                  // Thumbnail + title
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      DishThumb(dish: dish, size: 56),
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
                                const Icon(Icons.payments_outlined,
                                    size: 13, color: Colors.white70),
                                const SizedBox(width: 5),
                                Text(
                                  Categories.label(dish.priceRange),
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
                  // What the user asked for, and what this dish delivers.
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: buildMatchTags(dish, onDark: true, max: 6),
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

}

/// One of the user's selections, shown on a result card as either met or not.
///
/// This is what turns a bare "67%" into something a user can act on: they can
/// see the number came from two of their three picks, and which one is
/// missing.
class _MatchTag extends StatelessWidget {
  final String label;
  final bool matched;

  /// Card backgrounds differ — the hero is a dark gradient, list cards are
  /// white — and the tag has to stay legible on both.
  final bool onDark;

  const _MatchTag({
    required this.label,
    required this.matched,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    const met = Color(0xFF2ECC71);

    final Color background;
    final Color foreground;
    if (onDark) {
      background = Colors.white.withValues(alpha: matched ? 0.22 : 0.08);
      foreground = matched ? Colors.white : Colors.white60;
    } else {
      background = matched
          ? met.withValues(alpha: 0.12)
          : AppTheme.chipBg;
      foreground = matched ? const Color(0xFF1E8449) : AppTheme.textLight;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            matched ? Icons.check_rounded : Icons.close_rounded,
            size: 11,
            color: foreground,
          ),
          const SizedBox(width: 3),
          // A [Wrap] hands its children the full row width and no more, so a
          // long label on a narrow phone has to give way here rather than
          // spill out of its own chip.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Builds the met/unmet tag row for a dish, matched first so the card leads
/// with why it was recommended.
///
/// Capped, because a user who picked eight tags would otherwise bury the card
/// under eight chips. Returns empty when nothing matched — a wall of crosses
/// on an unrelated dish is noise, not an explanation.
List<Widget> buildMatchTags(Dish dish, {bool onDark = false, int max = 5}) {
  if (dish.matchedTags.isEmpty) return const [];

  final tags = <Widget>[];
  for (final tag in dish.matchedTags.take(max)) {
    tags.add(_MatchTag(
        label: Categories.label(tag), matched: true, onDark: onDark));
  }
  for (final tag in dish.missedTags.take(max - tags.length)) {
    tags.add(_MatchTag(
        label: Categories.label(tag), matched: false, onDark: onDark));
  }

  final hidden =
      dish.matchedTags.length + dish.missedTags.length - tags.length;
  if (hidden > 0) {
    tags.add(Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: Text(
        '+$hidden more',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: onDark ? Colors.white60 : AppTheme.textLight,
        ),
      ),
    ));
  }
  return tags;
}

/// One tag in the "Your Filters" summary. Must-haves read as locked so the
/// user can see at a glance which of their picks actually excluded dishes.
class _FilterChip extends StatelessWidget {
  final String label;
  final bool isMustHave;

  const _FilterChip({required this.label, this.isMustHave = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isMustHave ? AppTheme.primary : AppTheme.primaryPale,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isMustHave ? AppTheme.primary : AppTheme.accentSoft,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isMustHave) ...[
            const Icon(Icons.lock_rounded, size: 11, color: Colors.white),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isMustHave ? Colors.white : AppTheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Result Dish Card
// ─────────────────────────────────────────────────────────────────────────────
class _ResultDishCard extends StatelessWidget {
  final Dish dish;

  /// Near misses render faded, but still show their score — seeing "22%" is
  /// what explains why they were kept out of the matches.
  final bool isDim;

  final VoidCallback onOpen;

  const _ResultDishCard({
    required this.dish,
    required this.onOpen,
    this.isDim = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasScore = dish.matchPercentage > 0;
    return GestureDetector(
      onTap: onOpen,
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
              DishThumb(dish: dish, size: 64),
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
                        if (hasScore)
                          _MatchBadge(percentage: dish.matchPercentage),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.payments_outlined,
                            size: 12, color: AppTheme.textLight),
                        const SizedBox(width: 4),
                        Text(
                          Categories.label(dish.priceRange),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textLight,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (hasScore) ...[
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
                      // Where that percentage came from.
                      if (dish.matchedTags.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          children: buildMatchTags(dish, max: 4),
                        ),
                      ],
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
    if (percentage >= 99.5) {
      color = AppTheme.primary;
    } else if (percentage >= 70) {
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
