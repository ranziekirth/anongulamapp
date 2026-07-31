import 'package:flutter/material.dart';

import '../data/user_profile.dart';
import '../theme/app_theme.dart';
import 'dish_image.dart' show remoteImage;

/// Circular profile photo that redraws itself wherever it is used as soon as a
/// new picture is saved. Falls back to a person icon when no photo is set.
class UserAvatar extends StatelessWidget {
  final double size;

  /// Painted behind the photo and used for the fallback icon's backdrop.
  final Gradient? gradient;
  final Color? backgroundColor;
  final BoxBorder? border;
  final Color iconColor;

  const UserAvatar({
    super.key,
    this.size = 64,
    this.gradient,
    this.backgroundColor,
    this.border,
    this.iconColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: UserProfile.avatarUrl,
      builder: (context, url, _) {
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: gradient,
            color: backgroundColor,
            border: border,
          ),
          child: ClipOval(
            child: url == null
                ? _fallback()
                : Image(
                    // Cached on disk and decoded at avatar size rather than at
                    // whatever the camera shot — this is drawn on most screens
                    // in the app, so it was re-fetched constantly.
                    image: remoteImage(
                      url,
                      cacheWidth: (size *
                              MediaQuery.devicePixelRatioOf(context) *
                              1.5)
                          .round(),
                    ),
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _fallback(),
                    loadingBuilder: (context, child, progress) =>
                        progress == null ? child : _loading(),
                  ),
          ),
        );
      },
    );
  }

  Widget _fallback() => Center(
        child: Icon(Icons.person_rounded, color: iconColor, size: size * 0.5),
      );

  Widget _loading() => Center(
        child: SizedBox(
          width: size * 0.3,
          height: size * 0.3,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(iconColor),
          ),
        ),
      );
}

/// The avatar plus a camera badge, used on the Profile screen where tapping it
/// picks a new photo. [busy] swaps the badge for a spinner while uploading.
class EditableUserAvatar extends StatelessWidget {
  final double size;
  final bool busy;
  final VoidCallback onTap;

  const EditableUserAvatar({
    super.key,
    required this.onTap,
    this.size = 96,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: busy ? null : onTap,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withOpacity(0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: UserAvatar(
              size: size,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.primary, AppTheme.primaryDark],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(AppTheme.primary),
                    ),
                  )
                : const Icon(Icons.photo_camera_outlined,
                    size: 16, color: AppTheme.primary),
          ),
        ],
      ),
    );
  }
}
