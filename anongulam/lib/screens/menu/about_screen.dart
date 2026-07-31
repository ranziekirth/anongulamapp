import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/menu_widgets.dart';

/// Menu → About.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: const Text('About')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            const _AppHeader(),
            const SizedBox(height: 24),
            const ContentCard(
              title: 'What is Anong Ulam?',
              icon: Icons.restaurant_menu_rounded,
              children: [
                BodyText(
                  'Anong Ulam helps you decide what to cook or eat next. '
                  'Answer a few quick questions about your craving, budget and '
                  'cooking time, and the app ranks Filipino dishes that fit.',
                ),
                BodyText(
                  'Still undecided? Spin the roulette and let fate pick your '
                  'ulam for you.',
                ),
              ],
            ),
            const ContentCard(
              title: 'How the matching works',
              icon: Icons.insights_rounded,
              children: [
                BodyText(
                  'Every dish carries tags for flavor, cooking time, budget and '
                  'ingredients. Your answers are scored against those tags, and '
                  'the highest-scoring dishes rise to the top of your results.',
                ),
              ],
            ),
            const ContentCard(
              title: 'The team',
              icon: Icons.groups_rounded,
              children: [
                BodyText(
                  'Built by Filipino students who got tired of the daily '
                  '"anong ulam?" debate at home.',
                ),
              ],
            ),
            ContentCard(
              title: 'Details',
              icon: Icons.info_outline_rounded,
              children: [
                _detailRow('Version', '1.0.0 — Beta'),
                _detailRow('Released', '2026'),
                _detailRow('Platform', 'Android'),
                _detailRow('Contact', 'ranziekirthcahulugan@gmail.com'),
              ],
            ),
            const Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: 30),
                child: Text(
                  'Made for Filipino food lovers 🇵🇭',
                  style: TextStyle(fontSize: 12, color: AppTheme.textLight),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppTheme.textLight),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _AppHeader extends StatelessWidget {
  const _AppHeader();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          Container(
            width: 110,
            height: 110,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.cardShadow,
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Image.asset(
              'assets/logo/logo.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  const Center(child: Text('🍽️', style: TextStyle(fontSize: 48))),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Anong Ulam',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Version 1.0.0 — Beta',
            style: TextStyle(fontSize: 12, color: AppTheme.textLight),
          ),
        ],
      ),
    );
  }
}
