import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Alignment;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'image_uploader.dart';

/// Height of the home screen banner strip.
///
/// Fixed on purpose: the home layout is built around it — the glass stat cards
/// straddle its bottom edge — and it is the frame the position editor crops
/// against, so both places have to agree on one number.
const double kBannerHeight = 200;

/// One image in the home screen carousel.
class HomeBanner {
  final String id;

  /// Public URL of the photo in Supabase Storage.
  final String imageUrl;

  /// Position in the carousel, low to high. Renumbered 0..n-1 on every
  /// reorder, so gaps left by a delete never accumulate.
  final int sortOrder;

  /// False hides the banner from users without deleting it — how a seasonal
  /// image is parked until it is wanted again.
  final bool active;

  /// Which part of the photo shows through the strip, as [Alignment]
  /// coordinates: -1 is left / top, 0 centred, 1 is right / bottom.
  ///
  /// An uploaded photo is almost never the shape of a 200px strip, so most of
  /// it is cropped away. These two numbers are the admin's answer to which
  /// part survives — set by dragging the image in the position editor. An axis
  /// the photo does not overflow on ignores its value, which is why the
  /// editor only lets you drag in the directions that do something.
  final double offsetX;
  final double offsetY;

  const HomeBanner({
    required this.id,
    required this.imageUrl,
    required this.sortOrder,
    this.active = true,
    this.offsetX = 0,
    this.offsetY = 0,
  });

  /// What the [Image] widgets are handed, on the home screen and in the admin
  /// previews alike.
  Alignment get alignment => Alignment(offsetX, offsetY);

  HomeBanner copyWith({
    int? sortOrder,
    bool? active,
    double? offsetX,
    double? offsetY,
  }) {
    return HomeBanner(
      id: id,
      imageUrl: imageUrl,
      sortOrder: sortOrder ?? this.sortOrder,
      active: active ?? this.active,
      offsetX: offsetX ?? this.offsetX,
      offsetY: offsetY ?? this.offsetY,
    );
  }

  /// The column shape of `public.home_banners` — also what the offline copy
  /// is written as, so both directions share one mapping.
  Map<String, dynamic> toRow() => {
        'id': id,
        'image_url': imageUrl,
        'sort_order': sortOrder,
        'active': active,
        'offset_x': offsetX,
        'offset_y': offsetY,
      };

  factory HomeBanner.fromRow(Map<String, dynamic> row) => HomeBanner(
        id: row['id']?.toString() ?? '',
        imageUrl: row['image_url']?.toString() ?? '',
        sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
        active: row['active'] as bool? ?? true,
        // Clamped on read: these come from a table that can be edited by hand,
        // and an out-of-range Alignment silently pushes the photo off frame.
        offsetX: _offset(row['offset_x']),
        offsetY: _offset(row['offset_y']),
      );

  static double _offset(Object? value) =>
      ((value as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0);
}

/// The images that scroll across the top of the Home tab.
///
/// They live in the Supabase `home_banners` table with their files in the
/// `dish-images` bucket under `banners/`, and are mirrored into
/// SharedPreferences — so a launch without a network draws the banners the
/// device saw last time rather than falling back to the bundled photos.
///
/// Reading is open to everyone. Writing is admin-only, enforced by row level
/// security in Supabase (see supabase_setup.sql) — [isAdmin] here only decides
/// whether the UI is offered, it is not what makes it safe.
class BannerStore {
  BannerStore._();

  static const _table = 'home_banners';
  static const _prefsKey = 'home_banners_cache';

  static SupabaseClient get _client => Supabase.instance.client;

  /// Every banner, hidden ones included, in carousel order. This is what the
  /// admin screen lists; the home screen uses [visible].
  static final ValueNotifier<List<HomeBanner>> items = ValueNotifier(const []);

  /// Just the banners users should see. An empty list is the signal for the
  /// home screen to fall back to the images bundled with the app.
  static List<HomeBanner> get visible =>
      [for (final b in items.value) if (b.active && b.imageUrl.isNotEmpty) b];

  static bool get isAdmin =>
      _client.auth.currentUser?.userMetadata?['role'] == 'admin';

  /// Reads the cached banners. Call once before runApp.
  ///
  /// Only the cache is awaited: the first frame should already be drawing the
  /// banners this device saw last time rather than holding the splash screen
  /// on a network round trip. The fetch that follows is not awaited, and the
  /// home screen asks for another on its way in — either one swaps the images
  /// in place the moment it lands.
  static Future<void> init() async {
    await _loadLocal();
    unawaited(refresh());
  }

  /// Re-reads the banners from Supabase.
  ///
  /// Deliberately silent on failure: offline is the normal case here, and what
  /// is already on screen — cached banners, or the bundled photos — is a
  /// better answer than an error the user cannot act on.
  static Future<void> refresh() async {
    try {
      final rows = await _client
          .from(_table)
          .select()
          .order('sort_order')
          .order('created_at');
      items.value = [
        for (final row in rows)
          HomeBanner.fromRow(Map<String, dynamic>.from(row))
      ];
      await _saveLocal();
    } catch (_) {
      // Keep the cached list.
    }
  }

  // ── Admin writes ───────────────────────────────────────────────────────────

  /// Uploads [file] and appends it to the end of the carousel, returning the
  /// banner that was created so the caller can send the admin straight into
  /// the position editor for it.
  static Future<HomeBanner> addBanner(XFile file) async {
    final url = await uploadBannerImage(file);
    final nextOrder =
        items.value.fold<int>(-1, (a, b) => b.sortOrder > a ? b.sortOrder : a) +
            1;

    final row = await _client
        .from(_table)
        .insert({'image_url': url, 'sort_order': nextOrder})
        .select()
        .single();

    final banner = HomeBanner.fromRow(Map<String, dynamic>.from(row));
    items.value = [...items.value, banner];
    await _saveLocal();
    return banner;
  }

  /// Saves a banner's visibility and framing.
  ///
  /// Applied locally first and rolled back if the write fails. The controls
  /// this backs are a switch and a drag, and a switch that only moves after a
  /// network round trip reads as a broken switch — so it moves at once, and
  /// snaps back only if the save really did not happen.
  static Future<void> updateBanner(HomeBanner banner) async {
    final previous = items.value;
    items.value = [
      for (final b in previous) b.id == banner.id ? banner : b,
    ];

    try {
      await _client.from(_table).update({
        'active': banner.active,
        'offset_x': banner.offsetX,
        'offset_y': banner.offsetY,
      }).eq('id', banner.id);
    } catch (_) {
      items.value = previous;
      rethrow;
    }
    await _saveLocal();
  }

  /// Removes a banner from the carousel. The uploaded file is left in storage
  /// — harmless, and it keeps this to a single call that cannot half-fail.
  static Future<void> deleteBanner(String id) async {
    await _client.from(_table).delete().eq('id', id);
    items.value = [for (final b in items.value) if (b.id != id) b];
    await _saveLocal();
  }

  /// Commits a drag in the admin list. [ordered] is the whole list in its new
  /// order; every row is renumbered 0..n-1 and written in one upsert, so the
  /// order the admin sees and the order stored can never drift apart.
  ///
  /// Like [updateBanner] this lands locally first: a dragged row that jumps
  /// back to where it came from and then re-settles once the network answers
  /// looks like the drag failed.
  static Future<void> reorder(List<HomeBanner> ordered) async {
    final previous = items.value;
    final renumbered = [
      for (var i = 0; i < ordered.length; i++) ordered[i].copyWith(sortOrder: i)
    ];
    items.value = renumbered;

    try {
      await _client.from(_table).upsert([for (final b in renumbered) b.toRow()]);
    } catch (_) {
      items.value = previous;
      rethrow;
    }
    await _saveLocal();
  }

  // ── Offline copy ───────────────────────────────────────────────────────────

  static Future<void> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;

      final decoded = jsonDecode(raw) as List;
      items.value = [
        for (final entry in decoded)
          HomeBanner.fromRow(Map<String, dynamic>.from(entry as Map))
      ];
    } catch (_) {
      // Corrupted cache — the bundled photos are the fallback.
    }
  }

  static Future<void> _saveLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode([for (final b in items.value) b.toRow()]),
      );
    } catch (_) {
      // Worst case this device refreshes from Supabase on its next launch.
    }
  }
}
