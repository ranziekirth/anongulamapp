import 'dart:convert';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/dish_model.dart';
import '../theme/app_theme.dart';

/// Decoded bytes for data-URI images, cached so rebuilds hand the framework
/// the same object and the image cache can reuse it.
final Map<String, Uint8List> _dataUriBytes = {};

Uint8List _bytesForDataUri(String source) => _dataUriBytes.putIfAbsent(
    source, () => base64Decode(source.substring(source.indexOf(',') + 1)));

/// A photo served over http — a dish or avatar in Supabase Storage — kept on
/// disk between launches.
///
/// Flutter's own [NetworkImage] caches decoded frames in memory only, so every
/// cold start re-downloaded every thumbnail the user had already seen; on a
/// slow connection that is what the list is waiting on. [CachedNetworkImage]
/// keeps the encoded bytes in the app's cache directory, and evicts them on
/// its own schedule, so the second launch draws them without a request.
///
/// Web is deliberately left on [NetworkImage]: there an `Image` is a real
/// `<img>` and the browser's own HTTP cache already does this, while the
/// package fetches bytes over XHR and so would newly need CORS to be right.
///
/// [cacheWidth] decodes the photo to that many pixels wide rather than however
/// many the camera produced. Only the width is constrained, so the aspect
/// ratio is untouched — asking for both dimensions stretches the image to fit
/// them exactly.
ImageProvider remoteImage(String url, {int? cacheWidth}) {
  final ImageProvider provider =
      kIsWeb ? NetworkImage(url) : CachedNetworkImageProvider(url);
  return cacheWidth == null
      ? provider
      : ResizeImage(provider, width: cacheWidth);
}

/// True when [source] points at an image we can render on this platform.
/// Sources are Supabase Storage URLs for new dishes; older dishes may still
/// use base64 data URIs / blob URLs (web) or local file paths.
bool storedImageExists(String source) {
  if (source.isEmpty) return false;
  if (source.startsWith('http')) return true;
  if (source.startsWith('data:')) return true;
  if (kIsWeb) return source.startsWith('blob:');
  return File(source).existsSync();
}

/// Renders a stored dish image on any platform: Storage URLs through
/// [remoteImage], data URIs via [Image.memory], picker blob URLs (web) via
/// [Image.network], file paths via [Image.file].
///
/// [cacheWidth] decodes the photo down to that many pixels wide instead of
/// whatever the camera produced. A dish photo is easily 2000px across; drawn
/// into a thumbnail that is a few megabytes of RAM and a decode of tens of
/// milliseconds, both for pixels that get thrown away. Only the width is
/// constrained, so the aspect ratio is untouched — passing both dimensions
/// stretches the image to fit them exactly.
///
/// [alignment] decides which part survives when [fit] crops — a tall photo in
/// a short box has to lose either its top or its bottom. It is what the home
/// banner editor exposes per image.
Widget buildStoredImage(
  String source, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  AlignmentGeometry alignment = Alignment.center,
  int? cacheWidth,
  ImageErrorWidgetBuilder? errorBuilder,
}) {
  if (source.startsWith('http')) {
    return Image(
      image: remoteImage(source, cacheWidth: cacheWidth),
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      errorBuilder: errorBuilder,
    );
  }
  if (source.startsWith('data:')) {
    return Image.memory(
      _bytesForDataUri(source),
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      cacheWidth: cacheWidth,
      errorBuilder: errorBuilder,
    );
  }
  if (kIsWeb) {
    return Image.network(
      source,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      cacheWidth: cacheWidth,
      errorBuilder: errorBuilder,
    );
  }
  return Image.file(
    File(source),
    width: width,
    height: height,
    fit: fit,
    alignment: alignment,
    cacheWidth: cacheWidth,
    errorBuilder: errorBuilder,
  );
}

/// Square thumbnail for a dish: shows its photo when available, otherwise a
/// neutral food icon.
class DishThumb extends StatelessWidget {
  final Dish dish;
  final double size;
  final BorderRadius borderRadius;

  const DishThumb({
    super.key,
    required this.dish,
    this.size = 64,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
  });

  @override
  Widget build(BuildContext context) {
    // Enough pixels to fill the square at this screen's density, with headroom
    // so a landscape photo — whose height is what BoxFit.cover matches here —
    // still has a sharp edge to work with.
    final devicePixels =
        (size * MediaQuery.devicePixelRatioOf(context) * 1.5).round();

    final child = storedImageExists(dish.imagePath)
        ? buildStoredImage(
            dish.imagePath,
            width: double.infinity,
            height: double.infinity,
            cacheWidth: devicePixels,
            errorBuilder: (_, __, ___) => _placeholder(),
          )
        : _placeholder();

    return ClipRRect(
      borderRadius: borderRadius,
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppTheme.primaryPale, Color(0xFFFFDCC7)],
          ),
        ),
        child: child,
      ),
    );
  }

  Widget _placeholder() {
    return Center(
      child: Icon(
        Icons.restaurant_rounded,
        size: size * 0.42,
        color: AppTheme.primary.withOpacity(0.55),
      ),
    );
  }
}

/// Full-screen, pinch-to-zoom viewer for a local image file.
class FullScreenImageViewer extends StatelessWidget {
  final String imagePath;
  final String title;

  const FullScreenImageViewer({
    super.key,
    required this.imagePath,
    this.title = '',
  });

  static void open(BuildContext context, String imagePath, {String title = ''}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FullScreenImageViewer(imagePath: imagePath, title: title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          title,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 5,
          child: buildStoredImage(
            imagePath,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Image could not be loaded.',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
