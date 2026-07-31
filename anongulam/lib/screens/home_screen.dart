import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../data/banner_store.dart';
import '../data/categories.dart';
import '../data/dish_store.dart';
import '../models/dish_model.dart';
import '../theme/app_theme.dart';
import '../widgets/dish_image.dart';
import 'dish_detail_screen.dart';
import 'selection_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// HERO TUNING KNOBS — change these to taste
// ─────────────────────────────────────────────────────────────────────────────
//
// The size and timing below are fixed for everyone; only *which* photos scroll
// here, and which part of each one shows, is the admin's to set — from
// Menu -> Home Banners, arriving through [BannerStore].

/// Height of the banner image strip (same as the old orange hero area).
///
/// Lives in [BannerStore] because the admin's position editor crops against
/// the very same frame, and the two have to agree to the pixel or the framing
/// it previews is not the framing users get.
const double _kBannerHeight = kBannerHeight;

/// Shown when the admin has not uploaded any banners yet — a fresh install,
/// or a first launch with no network and nothing cached.
const List<String> _kFallbackImages = [
  'assets/images/Dashboard1.jpg',
  'assets/images/Dashboard2.jpg',
  'assets/images/Dashboard3.jpg',
];

/// Which part of the (tall) bundled posters stays visible after cropping to
/// the banner. Alignment.topCenter keeps the headline/logo area. Uploaded
/// banners carry their own alignment instead, dragged into place by the admin.
const Alignment _kFallbackAlignment = Alignment.topCenter;

/// How long each image stays on screen before sliding to the next one.
const Duration _kSlideInterval = Duration(seconds: 10);

/// How long the swipe-left animation itself takes, and its easing.
const Duration _kSlideDuration = Duration(milliseconds: 900);
const Curve _kSlideCurve = Curves.easeInOutCubic;

/// Black scrim over the TOP of the image: 0.20 = 20% opacity, fading to fully
/// transparent by [_kScrimEnd] of the banner height. Set to 0 to remove it.
const double _kTopScrimOpacity = 0.20;
const double _kScrimEnd = 0.45;

/// Glass stat cards.
const double _kStatsCardHeight = 92; // card height
const double _kStatsOverlap = 0.5; // 0.5 = half the card hangs below the image
const double _kStatsGap = 10; // space between cards
const double _kGlassRadius = 18; // corner radius
const double _kGlassBorderOpacity = 0.55; // white hairline around the glass

/// Whether the cards blur what is behind them for real.
///
/// A [BackdropFilter] re-runs its gaussian blur on every frame the cards move,
/// which is every frame of a scroll, and it also defeats the [RepaintBoundary]
/// around the hero — a backdrop filter has to sample the layers underneath it,
/// so the hero cannot be rasterised once and reused. That is the single most
/// expensive thing on this screen.
///
/// What sits behind the cards is a still photo and a flat background, so the
/// blur never actually changes; it is paid for frame after frame to draw the
/// same pixels. With it off, the cards keep their look through a heavier white
/// tint (see [_kGlassFillOpacity]) and cost nothing to scroll. Flip this back
/// to true if the real blur is worth the frames on your devices.
const bool _kLiveBlur = false;
const double _kGlassBlur = 14; // frosted-glass blur strength, when live

/// White tint inside the glass. Higher without the live blur, so the cards
/// still read as frosted rather than as plain translucent panels.
const double _kGlassFillOpacity = _kLiveBlur ? 0.28 : 0.42;

/// Home tab: hero image carousel, quick stats, ingredient shortcuts and a few
/// featured dishes.
///
/// The banner scrolls away under the pinned title bar; the glass stat cards sit
/// on the banner's bottom edge, half over the photo and half over the page.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Picked once, not on every build. MainScreen hands its IndexedStack a new
  /// HomeScreen on every setState of its own — a tab tap, a language change,
  /// the unread dot — and re-rolling here on each of those reshuffled the list
  /// under the user and made all four thumbnails resolve again from scratch.
  late List<Dish> _featured;

  /// Dish count the current [_featured] was drawn from, so a dish added by an
  /// admin still shows up without re-rolling on unrelated rebuilds.
  late int _dishCount;

  @override
  void initState() {
    super.initState();
    _pickFeatured();

    // Picks up banners the admin changed since this device last looked. Not
    // awaited and never blocking: the cached banners are already on screen,
    // and they are simply swapped if the fetch brings back something new.
    unawaited(BannerStore.refresh());
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (DishStore.count != _dishCount) _pickFeatured();
  }

  void _pickFeatured() {
    _dishCount = DishStore.count;
    _featured = (DishStore.getAllDishes()..shuffle()).take(4).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      body: CustomScrollView(
        slivers: [
          const SliverAppBar(
            pinned: true,
            centerTitle: true,
            backgroundColor: AppTheme.primary,
            surfaceTintColor: Colors.transparent,
            title: Text(
              'Anong Ulam',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ),
          // The banner and the glass cards scroll together, so nothing under
          // the blur moves relative to it: given its own layer, the whole hero
          // rasterises once and is just translated as the page scrolls.
          const SliverToBoxAdapter(
            child: RepaintBoundary(child: _HeroHeader()),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionHeader('Quick Filter by Ingredient'),
                  const SizedBox(height: 12),
                  const _QuickFilters(),
                  const SizedBox(height: 28),
                  _sectionHeader('Featured Dishes'),
                  const SizedBox(height: 4),
                  const Text(
                    'Tap a dish to see its full recipe!',
                    style: TextStyle(color: AppTheme.textLight, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  ..._featured.map((d) => FeaturedDishCard(dish: d)),
                  const SizedBox(height: 28),
                  const _HowItWorksCard(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _sectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppTheme.textDark,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Hero header: banner carousel + glass stat cards straddling its bottom edge
// ─────────────────────────────────────────────────────────────────────────────
class _HeroHeader extends StatelessWidget {
  const _HeroHeader();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // Banner + the part of the cards that hangs past it onto the page.
      height: _kBannerHeight + (_kStatsCardHeight * _kStatsOverlap),
      child: Stack(
        clipBehavior: Clip.none,
        children: const [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _kBannerHeight,
            child: _HeroCarousel(),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: _StatsRow(),
          ),
        ],
      ),
    );
  }
}

/// One image in the carousel, already resolved to the things [build] needs:
/// where the pixels come from, and which part of them survives the crop.
class _Slide {
  final ImageProvider image;
  final Alignment alignment;

  const _Slide({required this.image, required this.alignment});
}

/// Auto-advancing banner: every [_kSlideInterval] the next photo slides in
/// from the right (swipe-left motion). Swiping by hand restarts the timer.
///
/// The images are whatever the admin uploaded, in the order they arranged them
/// and framed the way they dragged them (see [BannerStore]); with none
/// uploaded it shows [_kFallbackImages].
class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel();

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  // Unbounded page count so it always advances leftwards and never rewinds.
  final PageController _controller = PageController();
  Timer? _timer;

  List<_Slide> _slides = const [];

  /// What [_slides] was built from. Rebuilding the providers hands the Image
  /// widgets new cache keys and re-decodes every photo, so it is done only
  /// when the banners or the decode width actually changed — not on every
  /// notification from the store.
  String _slidesKey = '';

  /// Width the posters are decoded at — see [_rebuildSlides].
  int _decodeWidth = 0;

  @override
  void initState() {
    super.initState();
    // An admin edit, or the refresh that follows launch, swaps the banners
    // under a home screen that is already on screen.
    BannerStore.items.addListener(_onBannersChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final media = MediaQuery.of(context);
    _decodeWidth = (media.size.width * media.devicePixelRatio).round();
    _rebuildSlides();

    // MainScreen keeps every tab alive in an IndexedStack, so without this the
    // carousel went on animating a banner nobody could see — waking the whole
    // pipeline for most of a second out of every interval while the user was
    // on another tab. MainScreen switches TickerMode off for hidden tabs.
    _syncTimer();
  }

  void _onBannersChanged() {
    if (mounted) setState(_rebuildSlides);
  }

  /// Resolves the current banner list into [_slides].
  ///
  /// Photos are decoded at the width they are drawn at rather than at whatever
  /// the camera produced — a banner upload is easily 2000px across, and on a
  /// phone strip that is megabytes of RAM for pixels that get thrown away.
  void _rebuildSlides() {
    final banners = BannerStore.visible;
    final key = '$_decodeWidth|'
        '${banners.map((b) => '${b.id}:${b.imageUrl}:${b.offsetX}:${b.offsetY}').join(',')}';
    if (key == _slidesKey) return;
    _slidesKey = key;

    _slides = banners.isEmpty
        ? [
            for (final path in _kFallbackImages)
              _Slide(
                image: ResizeImage(AssetImage(path), width: _decodeWidth),
                alignment: _kFallbackAlignment,
              )
          ]
        : [
            for (final banner in banners)
              _Slide(
                image: remoteImage(banner.imageUrl, cacheWidth: _decodeWidth),
                alignment: banner.alignment,
              )
          ];

    // Preload so the first slide never flashes an empty frame. Must be the
    // same provider build sends the Image widgets, resize included, or the two
    // are different cache keys and the preload buys nothing.
    for (final slide in _slides) {
      precacheImage(slide.image, context);
    }

    // A shorter list can leave the timer running on a carousel that no longer
    // has anywhere to advance to.
    if (_timer != null && _slides.length < 2) _syncTimer();
  }

  /// Starts, restarts or stops the auto-advance to match the current settings,
  /// slide count and [TickerMode].
  void _syncTimer() {
    _timer?.cancel();
    _timer = null;

    // Nothing to advance to with a single banner, and a hidden tab should not
    // be animating at all.
    if (_slides.length < 2 || !TickerMode.of(context)) return;

    _timer = Timer.periodic(_kSlideInterval, (_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.nextPage(duration: _kSlideDuration, curve: _kSlideCurve);
    });
  }

  @override
  void dispose() {
    BannerStore.items.removeListener(_onBannersChanged);
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _controller,
          // One banner has nothing to swipe to, and letting it drag just
          // rubber-bands the same photo.
          physics: _slides.length < 2
              ? const NeverScrollableScrollPhysics()
              : null,
          // Manual swipe: give the new image a fresh full interval.
          onPageChanged: (_) => _syncTimer(),
          itemBuilder: (context, index) {
            final slide = _slides[index % _slides.length];
            return Image(
              image: slide.image,
              fit: BoxFit.cover,
              alignment: slide.alignment,
            );
          },
        ),
        // Black scrim over the top of the image — see _kTopScrimOpacity.
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(_kTopScrimOpacity),
                  Colors.transparent,
                ],
                stops: const [0.0, _kScrimEnd],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stats row (frosted-glass cards)
// ─────────────────────────────────────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  const _StatsRow();

  @override
  Widget build(BuildContext context) {
    final stats = [
      (Icons.restaurant_menu_rounded, '${DishStore.count}', 'Dishes'),
      (
        Icons.category_rounded,
        '${Categories.allIngredients.length}',
        'Categories'
      ),
      (Icons.star_rounded, '100%', 'Pinoy'),
    ];

    // Explicit height: the row is bottom-anchored in a Stack, so it gets
    // unbounded vertical constraints and must size itself.
    return SizedBox(
      height: _kStatsCardHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // One blur for the whole row, clipped to the three card shapes,
          // rather than a BackdropFilter per card — see [_kLiveBlur] for why
          // this is off by default.
          if (_kLiveBlur)
            ClipPath(
              clipper: _StatsCardsClipper(count: stats.length),
              child: BackdropFilter(
                filter:
                    ImageFilter.blur(sigmaX: _kGlassBlur, sigmaY: _kGlassBlur),
                child: const SizedBox.expand(),
              ),
            ),
          Row(
            children: [
              for (int i = 0; i < stats.length; i++) ...[
                if (i > 0) const SizedBox(width: _kStatsGap),
                Expanded(
                  child: _GlassCard(
                    icon: stats[i].$1,
                    value: stats[i].$2,
                    label: stats[i].$3,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Cuts a single [BackdropFilter] down to the card shapes, so the whole row
/// reads as glass off one blur. Mirrors the [Row] layout in [_StatsRow]:
/// equal-width cards separated by [_kStatsGap].
class _StatsCardsClipper extends CustomClipper<Path> {
  final int count;

  const _StatsCardsClipper({required this.count});

  @override
  Path getClip(Size size) {
    final cardWidth = (size.width - _kStatsGap * (count - 1)) / count;
    final path = Path();
    for (int i = 0; i < count; i++) {
      path.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            i * (cardWidth + _kStatsGap),
            0,
            cardWidth,
            size.height,
          ),
          const Radius.circular(_kGlassRadius),
        ),
      );
    }
    return path;
  }

  @override
  bool shouldReclip(_StatsCardsClipper oldClipper) => oldClipper.count != count;
}

/// The visible face of a glass tile: translucent white over the blur that
/// [_StatsRow] paints behind the whole row — half banner photo, half page
/// background — so it reads as glass across the seam.
class _GlassCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _GlassCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(_kGlassFillOpacity),
        borderRadius: BorderRadius.circular(_kGlassRadius),
        border: Border.all(
          color: Colors.white.withOpacity(_kGlassBorderOpacity),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.deepOrange.withOpacity(0.10),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 24, color: AppTheme.primary),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.primary,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textMedium,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Quick ingredient filters
// ─────────────────────────────────────────────────────────────────────────────
class _QuickFilters extends StatelessWidget {
  const _QuickFilters();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: Categories.allIngredients.map((ingredient) {
        return InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SelectionScreen(preselectedIngredient: ingredient),
            ),
          ),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.accentSoft, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.cardShadow,
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              Categories.label(ingredient),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMedium,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// How it works
// ─────────────────────────────────────────────────────────────────────────────
class _HowItWorksCard extends StatelessWidget {
  const _HowItWorksCard();

  static const _steps = [
    'Choose your main ingredient',
    'Pick your preferred cooking style',
    'Select your flavor profile',
    'Get ranked dish recommendations!',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE7D6), Color(0xFFFFF3E9)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.accentSoft, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How It Works',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 14),
          for (int i = 0; i < _steps.length; i++)
            Padding(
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
                        '${i + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _steps[i],
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.textMedium,
                        fontWeight: FontWeight.w500,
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
}

// ─────────────────────────────────────────────────────────────────────────────
// Featured dish card
// ─────────────────────────────────────────────────────────────────────────────
class FeaturedDishCard extends StatelessWidget {
  final Dish dish;

  const FeaturedDishCard({super.key, required this.dish});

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
            DishThumb(
              dish: dish,
              size: 80,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                bottomLeft: Radius.circular(16),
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        Categories.label(dish.priceRange),
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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
