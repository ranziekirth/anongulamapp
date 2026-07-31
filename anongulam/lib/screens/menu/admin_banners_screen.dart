import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/banner_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dish_image.dart';
import '../../widgets/menu_widgets.dart';
import 'banner_position_screen.dart';

/// Admin-only: the images the home screen carousel shows.
///
/// The banner's height and how long each image stays up are fixed — the home
/// layout is built around them. What is adjustable is the photos: which ones,
/// in what order, and which part of each one shows through the strip.
///
/// Every change here saves the moment it is made. Each one is a single
/// deliberate action — a switch, a drag, a delete — so there is nothing a Save
/// button would batch up.
class AdminBannersScreen extends StatefulWidget {
  const AdminBannersScreen({super.key});

  @override
  State<AdminBannersScreen> createState() => _AdminBannersScreenState();
}

class _AdminBannersScreenState extends State<AdminBannersScreen> {
  final _picker = ImagePicker();

  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    // Whatever another admin device changed since this app launched — better
    // to edit against that than against a stale list.
    BannerStore.refresh();
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  /// Picks a photo, uploads it, then goes straight into positioning it. A
  /// freshly uploaded photo is centred, which is rarely the framing anyone
  /// wants, so the crop is offered rather than waited for.
  Future<void> _addBanner() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      // Wide enough for a tablet banner without shipping a 12MP original to
      // storage and back down to every phone that opens the app.
      maxWidth: 2000,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() => _uploading = true);
    HomeBanner? added;
    try {
      added = await BannerStore.addBanner(picked);
    } catch (e) {
      _say('Could not upload: $e', error: true);
    }
    if (!mounted) return;
    setState(() => _uploading = false);

    if (added != null) await _position(added);
  }

  Future<void> _position(HomeBanner banner) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BannerPositionScreen(banner: banner)),
    );
    if (saved == true) _say('Position saved.');
  }

  Future<void> _confirmDelete(HomeBanner banner) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Remove banner?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'It disappears from every user\'s home screen. To keep it for later, '
          'switch it off instead.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textLight)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Remove',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(() => BannerStore.deleteBanner(banner.id), 'Banner removed.');
  }

  /// Runs a store write, reporting either outcome. Every failure here is the
  /// same two things — no network, or an account that is not really an admin —
  /// and both are things the person tapping needs told rather than swallowed.
  Future<void> _run(Future<void> Function() action, String success) async {
    try {
      await action();
      _say(success);
    } catch (e) {
      _say('Could not save: $e', error: true);
    }
  }

  void _say(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.redAccent : null,
      ));
  }

  // ── Layout ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: const Text('Home Banners')),
      body: ValueListenableBuilder<List<HomeBanner>>(
        valueListenable: BannerStore.items,
        builder: (context, banners, _) {
          return ListView(
            padding: const EdgeInsets.only(top: 8, bottom: 32),
            children: [
              if (banners.isEmpty)
                const _EmptyBanners()
              else ...[
                SectionLabel('Images (${banners.length})'),
                _bannerList(banners),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: PrimaryActionButton(
                  label: 'Upload image',
                  icon: Icons.add_photo_alternate_outlined,
                  busy: _uploading,
                  onPressed: _uploading ? null : _addBanner,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _bannerList(List<HomeBanner> banners) {
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      // The tile carries its own drag handle. Without this the whole tile is
      // also long-press draggable, which fights the switch and the buttons
      // sitting inside it.
      buildDefaultDragHandles: false,
      itemCount: banners.length,
      onReorder: (oldIndex, newIndex) {
        // ReorderableListView reports the drop slot in the pre-removal list,
        // so anything moved downwards is off by one.
        if (newIndex > oldIndex) newIndex -= 1;
        final next = List<HomeBanner>.from(banners);
        next.insert(newIndex, next.removeAt(oldIndex));
        _run(() => BannerStore.reorder(next), 'Order saved.');
      },
      itemBuilder: (context, index) {
        final banner = banners[index];
        return _BannerTile(
          key: ValueKey(banner.id),
          banner: banner,
          position: index + 1,
          onToggle: (active) => _run(
            () => BannerStore.updateBanner(banner.copyWith(active: active)),
            active ? 'Banner is showing.' : 'Banner hidden.',
          ),
          onPosition: () => _position(banner),
          onDelete: () => _confirmDelete(banner),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// One banner in the admin list
// ─────────────────────────────────────────────────────────────────────────────
class _BannerTile extends StatelessWidget {
  final HomeBanner banner;

  /// 1-based place in the carousel, so the list reads as an order rather than
  /// as an unordered set of images.
  final int position;

  final ValueChanged<bool> onToggle;
  final VoidCallback onPosition;
  final VoidCallback onDelete;

  const _BannerTile({
    super.key,
    required this.banner,
    required this.position,
    required this.onToggle,
    required this.onPosition,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
          // Drawn at the real banner height, not a scaled-down thumbnail:
          // cropping to a shorter box would show a different part of the photo
          // than users get, which would make this list lie about the framing
          // the position editor just set.
          Opacity(
            opacity: banner.active ? 1 : 0.4,
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              child: SizedBox(
                height: kBannerHeight,
                width: double.infinity,
                child: buildStoredImage(
                  banner.imageUrl,
                  width: double.infinity,
                  height: double.infinity,
                  alignment: banner.alignment,
                  errorBuilder: (_, __, ___) => const ColoredBox(
                    color: AppTheme.accentSoft,
                    child: Center(
                      child: Icon(Icons.broken_image_outlined,
                          color: AppTheme.textLight),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 4),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '#$position',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    banner.active ? 'Showing' : 'Hidden',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: banner.active
                          ? AppTheme.textDark
                          : AppTheme.textLight,
                    ),
                  ),
                ),
                Switch(
                  value: banner.active,
                  activeColor: AppTheme.primary,
                  onChanged: onToggle,
                ),
                IconButton(
                  tooltip: 'Remove',
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: Colors.redAccent, size: 20),
                  onPressed: onDelete,
                ),
                ReorderableDragStartListener(
                  index: position - 1,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    child: Icon(Icons.drag_handle_rounded,
                        color: AppTheme.textLight),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
            child: TextButton.icon(
              onPressed: onPosition,
              icon: const Icon(Icons.open_with_rounded, size: 18),
              label: const Text(
                'Adjust position',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyBanners extends StatelessWidget {
  const _EmptyBanners();

  @override
  Widget build(BuildContext context) {
    return const ContentCard(
      margin: EdgeInsets.fromLTRB(16, 8, 16, 8),
      children: [
        BodyText(
          'No banners uploaded yet, so the home screen is showing the three '
          'images that ship with the app.',
        ),
        BodyText(
          'Upload one or more images below. They replace the built-in ones and '
          'scroll in the order you arrange them here — and after each upload '
          'you can drag the photo to choose which part of it shows.',
        ),
      ],
    );
  }
}
