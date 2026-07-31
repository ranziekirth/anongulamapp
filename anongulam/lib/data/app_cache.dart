import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dish_store.dart';

/// The disposable copies the app keeps so it starts fast and works offline:
/// decoded images held in memory, temporary files left behind by the photo
/// picker, and the saved copy of the dish list.
///
/// None of it is user data — dishes live in Supabase and are re-downloaded on
/// the next launch — so clearing it only ever costs a moment of loading.
class AppCache {
  AppCache._();

  /// Roughly how much space the caches take, in bytes.
  static Future<int> size() async {
    var total = PaintingBinding.instance.imageCache.currentSizeBytes;

    final prefs = await SharedPreferences.getInstance();
    total += (prefs.getString('admin_custom_dishes') ?? '').length;

    total += await _tempDirSize();
    return total;
  }

  /// Empties the caches and re-downloads the dish list so the app is usable
  /// straight afterwards. Returns how many bytes were freed.
  static Future<int> clear() async {
    final freed = await size();

    final imageCache = PaintingBinding.instance.imageCache;
    imageCache.clear();
    imageCache.clearLiveImages();

    await _clearTempDir();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('admin_custom_dishes');

    // Without this the browse list would sit empty until the next launch.
    await DishStore.init();

    return freed;
  }

  /// Files the app itself wrote to the temp directory — picked photos waiting
  /// to upload, mostly. The web has no such directory.
  static Future<int> _tempDirSize() async {
    if (kIsWeb) return 0;
    try {
      final dir = await getTemporaryDirectory();
      if (!dir.existsSync()) return 0;
      var total = 0;
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          try {
            total += await entity.length();
          } catch (_) {
            // A file that vanished mid-scan just does not count.
          }
        }
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> _clearTempDir() async {
    if (kIsWeb) return;
    try {
      final dir = await getTemporaryDirectory();
      if (!dir.existsSync()) return;
      await for (final entity in dir.list(followLinks: false)) {
        try {
          await entity.delete(recursive: true);
        } catch (_) {
          // Something else has the file open — leave it and keep going.
        }
      }
    } catch (_) {
      // No temp directory to clear on this platform.
    }
  }

  /// '1.4 MB' — for showing the user what the number actually means.
  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
