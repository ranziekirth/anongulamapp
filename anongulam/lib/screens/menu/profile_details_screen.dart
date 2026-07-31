import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/app_strings.dart';
import '../../data/sound_effects.dart';
import '../../data/user_profile.dart';
import '../../theme/app_theme.dart';
import '../../widgets/menu_widgets.dart';
import '../../widgets/user_avatar.dart';

/// Menu → Profile. Shows the signed-in account, and lets the user change their
/// photo and username. The email is fixed — it is what the account signs in
/// with.
class ProfileDetailsScreen extends StatefulWidget {
  const ProfileDetailsScreen({super.key});

  @override
  State<ProfileDetailsScreen> createState() => _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState extends State<ProfileDetailsScreen> {
  final _picker = ImagePicker();

  // Owned by the screen rather than the dialog: a controller disposed the
  // instant a dialog pops is still being read while the dialog animates away.
  final _usernameController = TextEditingController();

  bool _isUploading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  // ── Photo ────────────────────────────────────────────────────────────────
  Future<void> _pickAndUpload(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() => _isUploading = true);
    try {
      await UserProfile.setAvatar(picked);
      SoundEffects.success();
      _showMessage(tr('profile.photoSaved'));
    } catch (_) {
      _showMessage(tr('profile.photoFailed'));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _removePhoto() async {
    setState(() => _isUploading = true);
    try {
      await UserProfile.removeAvatar();
      _showMessage(tr('profile.photoRemoved'));
    } catch (_) {
      _showMessage(tr('common.tryAgain'));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  /// Gallery / camera / remove, so the one tap target on the avatar covers
  /// every way of changing the picture.
  Future<void> _showPhotoOptions() async {
    SoundEffects.tap();
    final hasPhoto = UserProfile.avatarUrl.value != null;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: AppTheme.primary),
              title: Text(tr('profile.gallery')),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pickAndUpload(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined,
                  color: AppTheme.primary),
              title: Text(tr('profile.camera')),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pickAndUpload(ImageSource.camera);
              },
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded,
                    color: Colors.redAccent),
                title: Text(tr('profile.removePhoto'),
                    style: const TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _removePhoto();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ── Username ─────────────────────────────────────────────────────────────
  Future<void> _editUsername() async {
    SoundEffects.tap();
    _usernameController.text = UserProfile.username.value ?? '';
    final formKey = GlobalKey<FormState>();

    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          tr('profile.editUsername'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: _usernameController,
            autofocus: true,
            textCapitalization: TextCapitalization.none,
            decoration: const InputDecoration(
              labelText: 'Username',
              prefixIcon: Icon(Icons.person_outline_rounded,
                  color: AppTheme.textLight, size: 20),
            ),
            validator: _validateUsername,
            onFieldSubmitted: (_) {
              if (formKey.currentState!.validate()) {
                Navigator.of(ctx).pop(_usernameController.text.trim());
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              tr('common.cancel'),
              style: const TextStyle(color: AppTheme.textLight),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(ctx).pop(_usernameController.text.trim());
              }
            },
            child: Text(tr('common.save')),
          ),
        ],
      ),
    );

    if (newName == null || newName == UserProfile.username.value) return;

    try {
      await UserProfile.setUsername(newName);
      SoundEffects.success();
      _showMessage(tr('profile.usernameSaved'));
    } catch (_) {
      _showMessage(tr('common.tryAgain'));
    }
  }

  static String? _validateUsername(String? value) {
    final name = (value ?? '').trim();
    if (name.length < 3) return 'At least 3 characters';
    if (name.length > 20) return 'Keep it under 20 characters';
    if (name.contains(' ')) return 'No spaces — try an underscore';
    return null;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: Text(tr('profile.title'))),
      body: ValueListenableBuilder<String?>(
        valueListenable: UserProfile.username,
        builder: (context, name, _) {
          final username = name ?? tr('menu.guest');

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                Center(
                  child: Column(
                    children: [
                      EditableUserAvatar(
                        busy: _isUploading,
                        onTap: _showPhotoOptions,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        username,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr('profile.tapPhoto'),
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textLight),
                      ),
                    ],
                  ),
                ),
                SectionLabel(tr('profile.accountInfo')),
                ContentCard(
                  children: [
                    ReadOnlyField(
                      label: tr('profile.username'),
                      value: username,
                      icon: Icons.person_outline_rounded,
                      onEdit: _editUsername,
                    ),
                    ReadOnlyField(
                      label: tr('profile.email'),
                      value: UserProfile.email ?? tr('menu.notSignedIn'),
                      icon: Icons.mail_outline_rounded,
                      note: tr('profile.emailLocked'),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isUploading ? null : _showPhotoOptions,
                          icon: const Icon(Icons.photo_camera_outlined,
                              size: 18),
                          label: Text(_isUploading
                              ? 'Uploading…'
                              : tr('profile.changePhoto')),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _editUsername,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: Text(tr('profile.editUsername')),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
