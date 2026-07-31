import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'image_uploader.dart';

/// The signed-in user's profile details, kept in one place so every screen
/// showing the name or avatar updates the moment either is saved.
///
/// The photo itself lives in Supabase Storage; the account only keeps its URL
/// in `user_metadata.avatar_url`, so the same picture follows the user to any
/// device they sign in on. The username lives in `user_metadata.username`.
class UserProfile {
  UserProfile._();

  /// Public URL of the current avatar, or null when none is set.
  static final ValueNotifier<String?> avatarUrl = ValueNotifier(_readAvatar());

  /// The display name, or null when the account has none.
  static final ValueNotifier<String?> username = ValueNotifier(_readUsername());

  static GoTrueClient get _auth => Supabase.instance.client.auth;

  /// Keeps the notifiers in step with sign-in / sign-out. Called once from
  /// main().
  static void init() {
    _auth.onAuthStateChange.listen((_) => refresh());
  }

  /// Re-reads the cached user so the notifiers match the current account.
  static void refresh() {
    avatarUrl.value = _readAvatar();
    username.value = _readUsername();
  }

  static String? get email => _auth.currentUser?.email;

  /// Uploads [file] and stores its URL on the account. Returns the new URL.
  static Future<String> setAvatar(XFile file) async {
    final url = await uploadUserAvatar(file);
    await _auth.updateUser(UserAttributes(data: {'avatar_url': url}));
    avatarUrl.value = url;
    return url;
  }

  /// Clears the saved photo. The uploaded file is left in storage — harmless,
  /// and it keeps the account update to a single call that cannot half-fail.
  static Future<void> removeAvatar() async {
    await _auth.updateUser(UserAttributes(data: {'avatar_url': null}));
    avatarUrl.value = null;
  }

  /// Saves a new display name on the account.
  static Future<void> setUsername(String name) async {
    final trimmed = name.trim();
    await _auth.updateUser(UserAttributes(data: {'username': trimmed}));
    username.value = trimmed;
  }

  /// Checks [password] against the signed-in account.
  ///
  /// Supabase has no "verify password" call, so this re-signs in with the same
  /// email. On success the session is simply refreshed; on failure it throws
  /// the AuthException the caller turns into a message.
  static Future<void> verifyPassword(String password) async {
    final address = email;
    if (address == null) {
      throw const AuthException('You are not signed in.');
    }
    await _auth.signInWithPassword(email: address, password: password);
  }

  /// Changes the sign-in password after checking the current one.
  static Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await verifyPassword(currentPassword);
    await _auth.updateUser(UserAttributes(password: newPassword));
  }

  /// Permanently deletes the account after checking [password].
  ///
  /// The client key is not allowed to delete users, so this calls the
  /// `delete_own_account` function in Supabase, which deletes exactly the
  /// caller's own row (see supabase_setup.sql). The session is signed out
  /// afterwards because the user it belonged to no longer exists.
  static Future<void> deleteAccount(String password) async {
    await verifyPassword(password);
    await Supabase.instance.client.rpc('delete_own_account');
    try {
      await _auth.signOut();
    } catch (_) {
      // The token now belongs to a user that no longer exists, so the server
      // rejects the sign-out. The local session is cleared either way.
    }
    refresh();
  }

  static String? _readAvatar() {
    final url = _auth.currentUser?.userMetadata?['avatar_url'] as String?;
    return (url == null || url.isEmpty) ? null : url;
  }

  static String? _readUsername() {
    final name = _auth.currentUser?.userMetadata?['username'] as String?;
    return (name == null || name.isEmpty) ? null : name;
  }
}
