import 'dart:async';

import 'package:flutter/material.dart';

import '../data/feedback_store.dart';
import '../data/sound_effects.dart';
import '../theme/app_theme.dart';

/// The "someone just sent feedback" popup for admins.
///
/// Draws nothing itself: when [FeedbackStore.incoming] gets a new row this
/// pushes a banner into the root overlay, so it appears over whatever the
/// admin is doing — including a pushed screen like Add Ulam — and slides away
/// on its own after [visibleFor].
///
/// It is a banner rather than a dialog on purpose: an admin should not have to
/// dismiss something to carry on working. The red dot in the Menu is what
/// keeps the information around; this is only the "it just happened" nudge.
class AdminFeedbackAlert extends StatefulWidget {
  /// Opens the feedback list. Tapping the banner calls this.
  final VoidCallback onOpen;

  static const visibleFor = Duration(seconds: 5);
  static const _slideDuration = Duration(milliseconds: 320);

  const AdminFeedbackAlert({super.key, required this.onOpen});

  @override
  State<AdminFeedbackAlert> createState() => _AdminFeedbackAlertState();
}

class _AdminFeedbackAlertState extends State<AdminFeedbackAlert> {
  OverlayEntry? _overlayEntry;
  FeedbackEntry? _current;
  bool _visible = false;

  Timer? _hideTimer;
  Timer? _removeTimer;

  @override
  void initState() {
    super.initState();
    FeedbackStore.incoming.addListener(_onIncoming);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _removeTimer?.cancel();
    FeedbackStore.incoming.removeListener(_onIncoming);
    _overlayEntry?.remove();
    _overlayEntry = null;
    super.dispose();
  }

  void _onIncoming() {
    if (!mounted) return;
    final entry = FeedbackStore.incoming.value;

    if (entry == null) {
      // Cleared elsewhere — e.g. the admin opened the list themselves.
      _hide();
      return;
    }

    SoundEffects.success();
    _show(entry);
  }

  void _show(FeedbackEntry entry) {
    _hideTimer?.cancel();
    _removeTimer?.cancel();
    _current = entry;

    if (_overlayEntry == null) {
      // Inserted off-screen, then flipped visible on the next frame so the
      // banner slides in instead of popping into place.
      _visible = false;
      _overlayEntry = OverlayEntry(builder: (_) => _buildBanner());
      Overlay.of(context, rootOverlay: true).insert(_overlayEntry!);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_overlayEntry == null) return;
        _visible = true;
        _overlayEntry!.markNeedsBuild();
      });
    } else {
      // A second one landed while the first was still up — swap the text.
      _visible = true;
      _overlayEntry!.markNeedsBuild();
    }

    _hideTimer = Timer(AdminFeedbackAlert.visibleFor, _hide);
  }

  /// Slides the banner away and drops it once the animation is done.
  void _hide() {
    // Checked before the timer is touched: a banner inserted this frame is not
    // visible yet, and cancelling its timer here would leave it up for good.
    if (_overlayEntry == null || !_visible) return;

    _hideTimer?.cancel();
    _visible = false;
    _overlayEntry!.markNeedsBuild();
    _removeTimer?.cancel();
    _removeTimer = Timer(AdminFeedbackAlert._slideDuration, _remove);

    // Leaves the notifier ready for the next row. The unread count is not
    // touched: dismissing the popup is not the same as reading the feedback.
    FeedbackStore.incoming.value = null;
  }

  void _remove() {
    _removeTimer?.cancel();
    _overlayEntry?.remove();
    _overlayEntry = null;
    _current = null;
  }

  void _open() {
    _hide();
    widget.onOpen();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();

  // ── The banner itself, built into the overlay ──────────────────────────────

  Widget _buildBanner() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        ignoring: !_visible,
        child: AnimatedSlide(
          offset: _visible ? Offset.zero : const Offset(0, -1.2),
          duration: AdminFeedbackAlert._slideDuration,
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: const Duration(milliseconds: 220),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: _buildCard(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _open,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.primary, AppTheme.primaryDark],
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withOpacity(0.45),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.rate_review_rounded,
                    color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'New feedback received',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: _hide,
                icon: const Icon(Icons.close_rounded,
                    color: Colors.white70, size: 20),
                tooltip: 'Dismiss',
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Maria rated the app 5★ — tap to read". Name and rating on one line, so
  /// the banner never grows past two rows.
  String get _subtitle {
    final entry = _current;
    if (entry == null) return '';
    final rating = entry.rating > 0 ? ' ${entry.rating}★' : '';
    return '${entry.displayName} rated the app$rating — tap to read';
  }
}
