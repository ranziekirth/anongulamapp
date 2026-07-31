import 'package:flutter/material.dart';

import '../../data/feedback_store.dart';
import '../../data/sound_effects.dart';
import '../../theme/app_theme.dart';
import '../../widgets/menu_widgets.dart';

/// Menu → Feedback for a normal account.
///
/// Every account gets one rating and one comment, so this screen has two
/// faces: the form, and — once something has been sent — a read-only copy of
/// what was sent. Which one is shown is decided by asking the database, with
/// the remembered answer used to pick the first frame so the form does not
/// flash into view for someone who already wrote in.
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  /// 0 = nothing picked yet, otherwise 1–5.
  int _rating = 0;
  final _commentController = TextEditingController();

  bool _loading = true;
  bool _sending = false;

  /// The feedback this account already sent, or null while they still can.
  FeedbackEntry? _sent;

  static const List<String> _ratingLabels = [
    'Tap a star to rate',
    'Terrible 😞',
    'Not great 😕',
    'It\'s okay 🙂',
    'Pretty good 😄',
    'Sarap! Love it 🤩',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final mine = await FeedbackStore.mine();
      if (!mounted) return;
      setState(() {
        _sent = mine;
        _loading = false;
      });
    } catch (_) {
      // Offline. Fall back to what this device last knew, so someone who
      // already wrote in is not invited to write again.
      final cached = await FeedbackStore.cachedSubmitted();
      if (!mounted) return;
      setState(() {
        _sent = cached ? _placeholderSent() : null;
        _loading = false;
      });
    }
  }

  /// Stand-in for the real row when it cannot be fetched — enough to show the
  /// "already sent" state without pretending to know the rating.
  FeedbackEntry _placeholderSent() => FeedbackEntry(
        id: 'offline',
        userName: null,
        userEmail: null,
        rating: 0,
        comment: '',
        createdAt: DateTime.now(),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: const Text('Feedback')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _sent != null
                    ? [
                        const SizedBox(height: 16),
                        _buildSentCard(_sent!),
                        _buildDoneButton(),
                        const SizedBox(height: 30),
                      ]
                    : [
                        const SizedBox(height: 16),
                        _buildRatingCard(),
                        _buildCommentCard(),
                        _buildButtons(),
                        const SizedBox(height: 30),
                      ],
              ),
            ),
    );
  }

  // ── Rating ─────────────────────────────────────────────────────────────────

  Widget _buildRatingCard() {
    return ContentCard(
      children: [
        const Center(
          child: Text(
            'How is your Anong Ulam experience?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark,
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Center(
          child: Text(
            'Your rating helps us improve the app.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppTheme.textLight),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (i) => _buildStar(i + 1)),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            _ratingLabels[_rating],
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _rating == 0 ? AppTheme.textLight : AppTheme.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStar(int value) {
    final filled = value <= _rating;

    return GestureDetector(
      onTap: _sending
          ? null
          : () {
              SoundEffects.tap();
              setState(() => _rating = value);
            },
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: AnimatedScale(
          scale: filled ? 1.12 : 1.0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_outline_rounded,
            size: 42,
            color: filled ? RatingStars.starColor : AppTheme.accentSoft,
          ),
        ),
      ),
    );
  }

  // ── Comment ────────────────────────────────────────────────────────────────

  Widget _buildCommentCard() {
    return ContentCard(
      title: 'Tell us more',
      icon: Icons.chat_bubble_outline_rounded,
      children: [
        TextField(
          controller: _commentController,
          maxLines: 6,
          maxLength: 500,
          enabled: !_sending,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'What did you like? What can we do better?',
            hintStyle: TextStyle(fontSize: 13, color: AppTheme.textLight),
            alignLabelWithHint: true,
          ),
          style: const TextStyle(fontSize: 13.5, height: 1.5),
        ),
        const SizedBox(height: 4),
        const Row(
          children: [
            Icon(Icons.info_outline_rounded, size: 14, color: AppTheme.textLight),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'You can send feedback once, so make it count.',
                style: TextStyle(fontSize: 11.5, color: AppTheme.textLight),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Already sent ───────────────────────────────────────────────────────────

  Widget _buildSentCard(FeedbackEntry entry) {
    return ContentCard(
      children: [
        Center(
          child: Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded,
                size: 34, color: AppTheme.primary),
          ),
        ),
        const SizedBox(height: 14),
        const Center(
          child: Text(
            'Salamat sa feedback mo!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark,
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Center(
          child: Text(
            'We already have your feedback on file — one per account keeps it '
            'fair for everyone.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, height: 1.5, color: AppTheme.textLight),
          ),
        ),
        if (entry.rating > 0) ...[
          const SizedBox(height: 18),
          Center(child: RatingStars(rating: entry.rating, size: 26)),
        ],
        if (entry.comment.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.primaryPale,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.divider),
            ),
            child: Text(
              entry.comment,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppTheme.textMedium,
              ),
            ),
          ),
        ],
        if (entry.id != 'offline') ...[
          const SizedBox(height: 10),
          Center(
            child: Text(
              'Sent ${entry.relativeTime}',
              style: const TextStyle(fontSize: 11, color: AppTheme.textLight),
            ),
          ),
        ],
      ],
    );
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  Widget _buildButtons() {
    final ready = _rating > 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          PrimaryActionButton(
            label: _sending ? 'Sending…' : 'Submit Feedback',
            icon: Icons.send_rounded,
            busy: _sending,
            onPressed: ready && !_sending ? _submit : null,
          ),
          if (!ready) ...[
            const SizedBox(height: 8),
            const Text(
              'Pick a star rating first',
              style: TextStyle(fontSize: 11.5, color: AppTheme.textLight),
            ),
          ],
          const SizedBox(height: 12),
          TextButton(
            onPressed: _sending ? null : () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.textLight,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoneButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: PrimaryActionButton(
        label: 'Back to Menu',
        icon: Icons.arrow_back_rounded,
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }

  Future<void> _submit() async {
    setState(() => _sending = true);

    try {
      final entry = await FeedbackStore.submit(
        rating: _rating,
        comment: _commentController.text,
      );
      SoundEffects.success();
      if (!mounted) return;
      setState(() {
        _sent = entry;
        _sending = false;
      });
      await _showThankYou();
    } on FeedbackAlreadySentException catch (error) {
      // Sent from another device since this screen opened.
      if (!mounted) return;
      setState(() => _sending = false);
      _showError(error.message);
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      _showError(
        error is FeedbackException
            ? error.message
            : 'Could not send your feedback. Check your connection and try again.',
      );
    }
  }

  Future<void> _showThankYou() {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74,
              height: 74,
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
              child: const Icon(Icons.favorite_rounded,
                  color: Colors.white, size: 38),
            ),
            const SizedBox(height: 18),
            const Text(
              'Maraming salamat! 🎉',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Thank you for your feedback! Natanggap na namin ito — it goes '
              'straight to the team and helps us make Anong Ulam better.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.55,
                color: AppTheme.textMedium,
              ),
            ),
            const SizedBox(height: 16),
            RatingStars(rating: _rating, size: 24),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('You\'re welcome!'),
            ),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
