import 'package:flutter/material.dart';

import '../../data/bug_report_store.dart';
import '../../data/support_contact.dart';
import '../../theme/app_theme.dart';
import '../../widgets/menu_widgets.dart';
import 'admin_bug_reports_screen.dart';
import 'bug_report_screen.dart';
import 'feedback_screen.dart';

/// Menu → Help & FAQ.
class HelpFaqScreen extends StatelessWidget {
  const HelpFaqScreen({super.key});

  static const List<_Faq> _faqs = [
    _Faq(
      question: 'How does the app pick my ulam?',
      answer: 'You answer a few questions about your craving, budget and how '
          'much time you have. Each dish is scored against those answers and '
          'the best matches are shown first.',
    ),
    _Faq(
      question: 'What is the roulette for?',
      answer: 'When you really cannot decide, the roulette spins through the '
          'dishes that still fit your answers and picks one for you.',
    ),
    _Faq(
      question: 'Can I save a dish for later?',
      answer: 'Tap the heart on any dish to add it to your favorites. They '
          'appear at the top of the Menu tab.',
    ),
    _Faq(
      question: 'How do I add my own dish?',
      answer: 'Admin accounts can add dishes and variants from the Browse tab. '
          'Community submissions are planned for a later update.',
    ),
    _Faq(
      question: 'Why do some dishes have no photo?',
      answer: 'Photos are uploaded per dish. If one is missing you will see a '
          'placeholder until an image is added.',
    ),
    _Faq(
      question: 'I forgot my password. What now?',
      answer: 'Password recovery is coming soon. For the beta, please contact '
          'support and we will help you reset it.',
    ),
    _Faq(
      question: 'Something is broken. How do I report it?',
      answer: 'Tap Report a Bug below, pick what kind of problem it is and '
          'describe what happened. Your device and app version are sent along '
          'so we can reproduce it — and you can report as many bugs as you '
          'find.',
    ),
    _Faq(
      question: 'Does the app work offline?',
      answer: 'Browsing works with cached data, but signing in and uploading '
          'photos need an internet connection.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // The Report a Bug row leads to two different screens: users file bugs
    // there, the admin reads them.
    final isAdmin = BugReportStore.isAdmin;

    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: const Text('Help & FAQ')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('Frequently Asked Questions'),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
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
              child: Theme(
                // Hide the default ExpansionTile dividers.
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: Column(
                  children: [
                    for (int i = 0; i < _faqs.length; i++) ...[
                      _FaqTile(faq: _faqs[i]),
                      if (i != _faqs.length - 1)
                        Divider(
                          height: 1,
                          indent: 18,
                          endIndent: 18,
                          color: Colors.grey.withOpacity(0.12),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            const SectionLabel('Still need help?'),
            MenuCard(items: [
              MenuItemData(
                icon: Icons.mail_outline_rounded,
                label: 'Email Support',
                subtitle: SupportContact.email,
                onTap: () => SupportContact.sendEmail(
                  context,
                  subject: 'Support request',
                  body: 'Hi Anong Ulam team,\n\n'
                      'I need help with:\n\n',
                ),
              ),
              MenuItemData(
                icon: Icons.rate_review_outlined,
                label: 'Send Feedback',
                subtitle: 'Tell us how we are doing',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FeedbackScreen()),
                ),
              ),
              // Users file bugs here; the admin reads them from the same row.
              MenuItemData(
                icon: Icons.bug_report_outlined,
                label: isAdmin ? 'Bug Reports' : 'Report a Bug',
                subtitle: isAdmin
                    ? 'See what users have reported'
                    : 'Something not working right?',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => isAdmin
                        ? const AdminBugReportsScreen()
                        : const BugReportScreen(),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

class _Faq {
  final String question;
  final String answer;

  const _Faq({required this.question, required this.answer});
}

class _FaqTile extends StatelessWidget {
  final _Faq faq;

  const _FaqTile({required this.faq});

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 18),
      childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      iconColor: AppTheme.primary,
      collapsedIconColor: AppTheme.textLight,
      title: Text(
        faq.question,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: AppTheme.textDark,
        ),
      ),
      children: [
        Text(
          faq.answer,
          style: const TextStyle(
            fontSize: 12.5,
            height: 1.6,
            color: AppTheme.textMedium,
          ),
        ),
      ],
    );
  }
}
