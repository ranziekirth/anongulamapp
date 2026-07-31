import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uploads a picked image to the Supabase `dish-images` storage bucket and
/// returns its public URL, so the photo is stored permanently and loads on any
/// device. [suffix] only makes the stored file name readable ('dish',
/// 'ingredients', 'variant'…).
Future<String> uploadDishImage(XFile file, String suffix) async {
  final ext =
      file.name.contains('.') ? file.name.split('.').last.toLowerCase() : 'jpg';
  return _upload(file, '${DateTime.now().millisecondsSinceEpoch}_$suffix.$ext');
}

/// Uploads a profile photo to the same bucket, under `avatars/`. The file name
/// carries the user id so an account's photos stay easy to spot in the
/// dashboard, and the timestamp keeps a new upload from being served from a
/// cached copy of the old one.
/// Uploads a home-screen banner to the same bucket, under `banners/`. The
/// timestamp keeps every upload at its own path, so replacing a banner is
/// never served from a cached copy of the one it replaced.
Future<String> uploadBannerImage(XFile file) async {
  final ext =
      file.name.contains('.') ? file.name.split('.').last.toLowerCase() : 'jpg';
  return _upload(file, 'banners/${DateTime.now().millisecondsSinceEpoch}.$ext');
}

Future<String> uploadUserAvatar(XFile file) async {
  final userId = Supabase.instance.client.auth.currentUser?.id ?? 'anon';
  final ext =
      file.name.contains('.') ? file.name.split('.').last.toLowerCase() : 'jpg';
  final stamp = DateTime.now().millisecondsSinceEpoch;
  return _upload(file, 'avatars/${userId}_$stamp.$ext');
}

Future<String> _upload(XFile file, String path) async {
  final bytes = await file.readAsBytes();
  final ext =
      file.name.contains('.') ? file.name.split('.').last.toLowerCase() : 'jpg';
  final storage = Supabase.instance.client.storage.from('dish-images');
  await storage.uploadBinary(
    path,
    bytes,
    fileOptions: FileOptions(
      contentType: file.mimeType ?? (ext == 'png' ? 'image/png' : 'image/jpeg'),
    ),
  );
  return storage.getPublicUrl(path);
}
