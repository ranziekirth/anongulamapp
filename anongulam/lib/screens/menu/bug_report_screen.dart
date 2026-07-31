import 'package:flutter/material.dart';

import '../../data/bug_report_store.dart';
import '../../data/sound_effects.dart';
import '../../data/support_contact.dart';
import '../../theme/app_theme.dart';
import '../../widgets/menu_widgets.dart';

/// Menu → Help & FAQ → Report a Bug.
///
/// The report goes to the `bug_reports` table, where the admin reads it. If
/// that write fails — offline, or the table has not been created yet — the
/// user is offered the same report as a pre-filled email instead, so a bug is
/// never lost to a bad connection.
class BugReportScreen extends StatefulWidget {
  const BugReportScreen({super.key});

  @override
  State<BugReportScreen> createState() => _BugReportScreenState();
}

class _BugReportScreenState extends State<BugReportScreen> {
  String _category = BugReportStore.categories.first;
  final _descriptionController = TextEditingController();
  final _stepsController = TextEditingController();

  bool _sending = false;

  /// Set once the description is long enough to be worth sending, so the hint
  /// under the button only nags after the user has started typing.
  bool get _ready => _descriptionController.text.trim().length >= 10;

  @override
  void dispose() {
    _descriptionController.dispose();
    _stepsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: const Text('Report a Bug')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            _buildIntroCard(),
            _buildCategoryCard(),
            _buildDetailsCard(),
            _buildAttachedCard(),
            _buildButtons(),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // ── Cards ──────────────────────────────────────────────────────────────────

  Widget _buildIntroCard() {
    return const ContentCard(
      title: 'Found something broken?',
      icon: Icons.bug_report_outlined,
      children: [
        BodyText(
          'Tell us what went wrong and we will look into it. The more specific '
          'you are, the faster we can fix it — and you can report as many bugs '
          'as you run into.',
        ),
      ],
    );
  }

  Widget _buildCategoryCard() {
    return ContentCard(
      title: 'What kind of problem?',
      icon: Icons.category_outlined,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in BugReportStore.categories)
              ChoiceChip(
                label: Text(category),
                selected: _category == category,
                onSelected: _sending
                    ? null
                    : (_) {
                        SoundEffects.tap();
                        setState(() => _category = category);
                      },
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _category == category
                      ? Colors.white
                      : AppTheme.textMedium,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailsCard() {
    return ContentCard(
      title: 'What happened?',
      icon: Icons.chat_bubble_outline_rounded,
      children: [
        TextField(
          controller: _descriptionController,
          maxLines: 5,
          maxLength: 1000,
          enabled: !_sending,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText:
                'Describe the problem — what you expected, and what happened '
                'instead.',
            hintStyle: TextStyle(fontSize: 13, color: AppTheme.textLight),
            alignLabelWithHint: true,
          ),
          style: const TextStyle(fontSize: 13.5, height: 1.5),
        ),
        const SizedBox(height: 6),
        const Text(
          'Steps to reproduce (optional)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppTheme.textLight,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _stepsController,
          maxLines: 4,
          maxLength: 500,
          enabled: !_sending,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: '1. Open the Roulette tab\n2. Spin\n3. …',
            hintStyle: TextStyle(fontSize: 13, color: AppTheme.textLight),
            alignLabelWithHint: true,
          ),
          style: const TextStyle(fontSize: 13.5, height: 1.5),
        ),
      ],
    );
  }

  /// Shown so nothing is collected behind the user's back — these are the only
  /// technical details that ride along with the report.
  Widget _buildAttachedCard() {
    return ContentCard(
      title: 'Sent with your report',
      icon: Icons.info_outline_rounded,
      children: [
        _AttachedRow(
          icon: Icons.phone_android_rounded,
          label: 'Device',
          value: BugReportStore.device,
        ),
        _AttachedRow(
          icon: Icons.tag_rounded,
          label: 'App version',
          value: BugReportStore.appVersion,
        ),
        _AttachedRow(
          icon: Icons.alternate_email_rounded,
          label: 'Your account',
          value: 'So we can reply about this bug',
        ),
      ],
    );
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  Widget _buildButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          PrimaryActionButton(
            label: _sending ? 'Sending…' : 'Send Bug Report',
            icon: Icons.send_rounded,
            busy: _sending,
            onPressed: _ready && !_sending ? _submit : null,
          ),
          if (!_ready) ...[
            const SizedBox(height: 8),
            const Text(
              'Describe the problem first (at least a sentence)',
              style: TextStyle(fontSize: 11.5, color: AppTheme.textLight),
            ),
          ],
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _sending ? null : _emailInstead,
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.textLight,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            icon: const Icon(Icons.mail_outline_rounded, size: 18),
            label: const Text(
              'Email it instead',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    setState(() => _sending = true);

    try {
      final report = await BugReportStore.submit(
        category: _category,
        description: _descriptionController.text,
        steps: _stepsController.text,
      );
      SoundEffects.success();
      if (!mounted) return;
      setState(() => _sending = false);
      await _showSent(report);
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      await _showFailed(
        error is BugReportException
            ? error.message
            : 'Could not send your report. Check your connection and try again.',
      );
    }
  }

  /// The report as it would be sent, for the email fallback.
  String get _asEmailBody => [
        'Category: $_category',
        '',
        'What happened:',
        _descriptionController.text.trim().isEmpty
            ? '(please describe the problem here)'
            : _descriptionController.text.trim(),
        if (_stepsController.text.trim().isNotEmpty) ...[
          '',
          'Steps to reproduce:',
          _stepsController.text.trim(),
        ],
        '',
        'Device: ${BugReportStore.device}',
      ].join('\n');

  Future<void> _emailInstead() {
    return SupportContact.sendEmail(
      context,
      subject: 'Bug report — $_category',
      body: _asEmailBody,
    );
  }

  Future<void> _showSent(BugReport report) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.primaryLight, AppTheme.primary],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withOpacity(0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(Icons.bug_report_rounded,
                  color: Colors.white, size: 36),
            ),
            const SizedBox(height: 18),
            const Text(
              'Report sent — salamat!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'The team can see your report now. If we need more details we '
              'will email you about it.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.55,
                color: AppTheme.textMedium,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppTheme.primaryPale,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.divider),
              ),
              child: Text(
                'Reference #${report.shortId}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textMedium,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Done'),
            ),
          ),
        ],
      ),
    );
  }

  /// The database refused the report. Rather than a dead end, offer the same
  /// text as an email — the user has already done the work of writing it.
  Future<void> _showFailed(String message) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Could not send it',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        content: Text(
          '$message\n\nYou can email the report to us instead — nothing you '
          'typed is lost.',
          style: const TextStyle(fontSize: 13, height: 1.55),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Back',
              style: TextStyle(color: AppTheme.textLight),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              _emailInstead();
            },
            icon: const Icon(Icons.mail_outline_rounded, size: 18),
            label: const Text('Email it'),
          ),
        ],
      ),
    );
  }
}

/// One "this rides along with your report" line.
class _AttachedRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _AttachedRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppTheme.textLight),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.textMedium,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: AppTheme.textLight),
            ),
          ),
        ],
      ),
    );
  }
}
