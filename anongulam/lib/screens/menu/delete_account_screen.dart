import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/app_strings.dart';
import '../../data/user_profile.dart';
import '../../theme/app_theme.dart';
import '../../widgets/menu_widgets.dart';
import '../login_screen.dart';

/// Menu → Settings → Delete Account.
///
/// Deleting is permanent, so it asks for two things that a stray tap cannot
/// produce: the account password, and a typed confirmation dialog.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _understood = false;
  bool _isDeleting = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _startDeletion() async {
    final password = _passwordController.text;
    if (password.isEmpty) {
      setState(() => _error = 'Enter your password to continue.');
      return;
    }

    final confirmed = await _confirmDialog();
    if (confirmed != true) return;

    setState(() {
      _isDeleting = true;
      _error = null;
    });

    try {
      await UserProfile.deleteAccount(password);
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Your account has been deleted.')),
        );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } on AuthException catch (e) {
      // A wrong password comes back as an auth failure, and it is by far the
      // likeliest one — say so plainly instead of echoing the server wording.
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _error = e.message.toLowerCase().contains('credentials')
            ? 'That password is incorrect.'
            : e.message;
      });
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _error = e.message.contains('delete_own_account')
            ? 'Account deletion is not set up on the server yet. '
                'Run supabase_setup.sql in your Supabase project.'
            : e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _error = tr('common.tryAgain');
      });
    }
  }

  Future<bool?> _confirmDialog() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete your account?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'This permanently deletes the account for '
          '${UserProfile.email ?? 'this user'} — your profile, photo and '
          'saved preferences.\n\nThis cannot be undone.',
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              tr('common.cancel'),
              style: const TextStyle(color: AppTheme.textLight),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text(
              'Delete Forever',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canDelete = _understood && !_isDeleting;

    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: Text(tr('settings.deleteAccount'))),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: Colors.redAccent, size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Deleting your account removes your profile, photo and '
                      'preferences for good. You will need to register again '
                      'to use the app.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: AppTheme.textMedium,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ContentCard(
              title: 'Confirm it is you',
              icon: Icons.lock_outline_rounded,
              children: [
                Text(
                  'Signed in as ${UserProfile.email ?? '—'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textLight,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscure,
                  enabled: !_isDeleting,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline,
                        color: AppTheme.textLight, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: AppTheme.textLight,
                        size: 20,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                CheckboxListTile(
                  value: _understood,
                  onChanged: _isDeleting
                      ? null
                      : (v) => setState(() => _understood = v ?? false),
                  activeColor: Colors.redAccent,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'I understand this cannot be undone.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textMedium,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: canDelete ? _startDeletion : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.redAccent.withOpacity(0.4),
                    disabledForegroundColor: Colors.white70,
                  ),
                  icon: _isDeleting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : const Icon(Icons.person_off_outlined, size: 18),
                  label: Text(_isDeleting
                      ? 'Deleting…'
                      : tr('settings.deleteAccount')),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed:
                      _isDeleting ? null : () => Navigator.of(context).pop(),
                  child: Text(tr('common.cancel')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
