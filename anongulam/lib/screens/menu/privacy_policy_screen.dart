import 'package:flutter/material.dart';

import '../../data/support_contact.dart';
import '../../theme/app_theme.dart';
import '../../widgets/menu_widgets.dart';

/// Menu → Privacy Policy.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  /// Bump this whenever the sections below change.
  static const String lastUpdated = 'July 2026';

  static const List<_Section> _sections = [
    _Section(
      icon: Icons.inventory_2_outlined,
      title: '1. What we collect',
      body: 'When you create an account we store your username and email '
          'address. We also keep the preferences you pick in the app — your '
          'craving answers, saved dishes and recommendation history — so the '
          'results can get better over time.',
    ),
    _Section(
      icon: Icons.photo_camera_outlined,
      title: '2. Photos and camera',
      body: 'The app only opens your camera or gallery when you tap to add a '
          'profile photo or a dish photo. Just the picture you choose is '
          'uploaded — we never browse or scan the rest of your gallery, and '
          'the permission stays unused until you ask for it.',
    ),
    _Section(
      icon: Icons.tune_rounded,
      title: '3. How we use it',
      body: 'Your data is used to sign you in, remember your favorites and '
          'rank dishes that match your taste. We look at which results people '
          'open to improve the matching itself. We do not sell your '
          'information and we do not share it with advertisers.',
    ),
    _Section(
      icon: Icons.cloud_outlined,
      title: '4. Where it is stored',
      body: 'Account data and dish photos are stored on Supabase, our hosting '
          'provider, which processes it only on our behalf. Some preferences '
          'and a copy of the dish list are cached on your device so the app '
          'works smoothly offline — you can wipe that anytime with Clear '
          'Cache in Settings.',
    ),
    _Section(
      icon: Icons.lock_outline_rounded,
      title: '5. Security',
      body: 'Passwords are hashed and never stored in plain text — not even we '
          'can read them. Connections between the app and our servers are '
          'encrypted.',
    ),
    _Section(
      icon: Icons.schedule_rounded,
      title: '6. How long we keep it',
      body: 'Your account data stays while your account is open. Delete your '
          'account and your profile, favorites and history are removed; '
          'anonymous statistics that can no longer be traced back to you may '
          'be kept to keep improving the recommendations.',
    ),
    _Section(
      icon: Icons.delete_outline_rounded,
      title: '7. Your choices',
      body: 'You can edit your profile, turn off notifications, clear the '
          'cache, request a copy of your data, or delete your account at any '
          'time — the last two from Settings, or by emailing us using the '
          'button below.',
    ),
    _Section(
      icon: Icons.child_care_outlined,
      title: '8. Children',
      body: 'Anong Ulam is not directed at children under 13, and we do not '
          'knowingly collect their information. If you believe a child has '
          'given us their details, email us and we will remove it.',
    ),
    _Section(
      icon: Icons.update_rounded,
      title: '9. Changes to this policy',
      body: 'If we update this policy we will show a notice in the app before '
          'the changes take effect, and the date above will change.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 14),
              child: Text(
                'Last updated: $lastUpdated',
                style: TextStyle(fontSize: 12, color: AppTheme.textLight),
              ),
            ),
            const ContentCard(
              title: 'The short version',
              icon: Icons.favorite_outline_rounded,
              children: [
                BodyText(
                  'We keep only what the app needs to recommend your next '
                  'ulam: your account details and the choices you make here. '
                  'We do not sell it, and you can ask us to delete all of it.',
                ),
              ],
            ),
            for (final s in _sections)
              ContentCard(
                title: s.title,
                icon: s.icon,
                children: [BodyText(s.body)],
              ),
            const _ContactCard(),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

/// Closing card: questions about the policy go straight to the support inbox.
class _ContactCard extends StatelessWidget {
  const _ContactCard();

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      title: '10. Contact us',
      icon: Icons.alternate_email_rounded,
      children: [
        const BodyText(
          'Questions about this policy, or want a copy of your data? Email us '
          'and we will get back to you.',
        ),
        InkWell(
          onTap: () => SupportContact.copyEmail(context),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.mail_outline_rounded,
                    size: 16, color: AppTheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    SupportContact.email,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
                Icon(Icons.copy_rounded, size: 15, color: Colors.grey[400]),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => SupportContact.sendEmail(
              context,
              subject: 'Privacy question',
              body: 'Hi Anong Ulam team,\n\n'
                  'I have a question about the privacy policy:\n\n',
            ),
            icon: const Icon(Icons.send_rounded, size: 18),
            label: const Text('Questions? Contact us'),
          ),
        ),
      ],
    );
  }
}

class _Section {
  final IconData icon;
  final String title;
  final String body;

  const _Section({
    required this.icon,
    required this.title,
    required this.body,
  });
}
