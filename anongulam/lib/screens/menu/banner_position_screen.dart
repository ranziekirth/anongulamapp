import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/banner_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dish_image.dart';

/// Admin-only: drag an uploaded photo to choose which part of it shows in the
/// home screen banner.
///
/// The frame here is the real banner — full screen width, [kBannerHeight] tall
/// — so what is inside it is exactly what users will see. A photo is almost
/// never that shape, so it is cropped to fill; this screen is the choice of
/// which part of it survives the crop.
///
/// The drag tracks the finger rather than moving by some fixed sensitivity:
/// the photo's real dimensions decide how far it can travel inside the frame,
/// so dragging an inch moves the picture an inch and it stops when the edge
/// reaches the frame.
class BannerPositionScreen extends StatefulWidget {
  final HomeBanner banner;

  const BannerPositionScreen({super.key, required this.banner});

  @override
  State<BannerPositionScreen> createState() => _BannerPositionScreenState();
}

class _BannerPositionScreenState extends State<BannerPositionScreen> {
  late Alignment _alignment = widget.banner.alignment;

  /// The photo's own pixel dimensions, once decoded. Needed to know how far
  /// past the frame it hangs, which is the whole travel of the drag.
  Size? _imageSize;

  ImageStream? _stream;
  ImageStreamListener? _listener;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _resolveImageSize();
  }

  void _resolveImageSize() {
    final stream =
        remoteImage(widget.banner.imageUrl).resolve(const ImageConfiguration());
    final listener = ImageStreamListener((info, _) {
      if (!mounted) return;
      setState(() {
        _imageSize = Size(
          info.image.width.toDouble(),
          info.image.height.toDouble(),
        );
      });
    }, onError: (_, __) {
      // Leaving _imageSize null falls back to the approximate drag below,
      // which is better than a frame that does not respond at all.
    });

    _stream = stream;
    _listener = listener;
    stream.addListener(listener);
  }

  @override
  void dispose() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    super.dispose();
  }

  /// How far the photo hangs past the frame on each axis, in logical pixels.
  ///
  /// Cropping to fill scales the photo until it covers the frame in both
  /// directions; whichever direction it then overshoots is the one there is
  /// anything to drag along. A wide photo in this short strip overhangs top
  /// and bottom and not at all at the sides, so it drags vertically only —
  /// which is why [_canDragX] / [_canDragY] exist to say so on screen.
  Size _overflow(Size frame) {
    final image = _imageSize;
    if (image == null || image.isEmpty) {
      // Not decoded yet. Assume one frame's worth of travel so the drag still
      // does something; it is corrected the moment the photo resolves.
      return frame;
    }

    final scale =
        math.max(frame.width / image.width, frame.height / image.height);
    return Size(
      math.max(0, image.width * scale - frame.width),
      math.max(0, image.height * scale - frame.height),
    );
  }

  bool _canDragX(Size frame) => _overflow(frame).width > 0.5;
  bool _canDragY(Size frame) => _overflow(frame).height > 0.5;

  void _onDrag(DragUpdateDetails details, Size frame) {
    final overflow = _overflow(frame);

    // Alignment runs -1..1 across the whole overflow, so a pixel of drag is
    // 2/overflow of alignment. Dragging right reveals the left of the photo,
    // which is alignment moving towards -1 — hence the minus.
    var x = _alignment.x;
    var y = _alignment.y;
    if (overflow.width > 0) {
      x = (x - 2 * details.delta.dx / overflow.width).clamp(-1.0, 1.0);
    }
    if (overflow.height > 0) {
      y = (y - 2 * details.delta.dy / overflow.height).clamp(-1.0, 1.0);
    }

    if (x == _alignment.x && y == _alignment.y) return;
    setState(() => _alignment = Alignment(x, y));
  }

  bool get _changed =>
      _alignment.x != widget.banner.offsetX ||
      _alignment.y != widget.banner.offsetY;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await BannerStore.updateBanner(widget.banner.copyWith(
        offsetX: _alignment.x,
        offsetY: _alignment.y,
      ));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Could not save the position: $e'),
          backgroundColor: Colors.redAccent,
        ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(
        title: const Text('Position image'),
        actions: [
          TextButton(
            onPressed: _alignment == Alignment.center
                ? null
                : () => setState(() => _alignment = Alignment.center),
            child: const Text('Center'),
          ),
        ],
      ),
      // One LayoutBuilder for the whole page: the frame's width decides both
      // how the photo is cropped and how far it can travel, so the preview and
      // the hint under it have to be working from the same number.
      body: LayoutBuilder(
        builder: (context, constraints) {
          final frame = Size(constraints.maxWidth, kBannerHeight);

          return Column(
            children: [
              const SizedBox(height: 20),
              // Full-bleed and exactly kBannerHeight tall: the same frame the
              // home screen crops to, so this is a real preview rather than an
              // approximation of one.
              _Frame(
                frame: frame,
                imageUrl: widget.banner.imageUrl,
                alignment: _alignment,
                canDragX: _canDragX(frame),
                canDragY: _canDragY(frame),
                onDrag: (details) => _onDrag(details, frame),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const Text(
                      'Drag the photo to choose what shows',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _hint(frame),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: AppTheme.textLight,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: (_changed && !_saving) ? _save : null,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.check_rounded),
                    label: Text(_changed ? 'Save position' : 'Position saved'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Says which way the photo can actually move, so a drag that does nothing
  /// reads as "there is nothing to move here" rather than as a bug.
  String _hint(Size frame) {
    if (_imageSize == null) return 'Loading the photo…';

    final x = _canDragX(frame);
    final y = _canDragY(frame);
    if (x && y) return 'This photo can move up, down and sideways.';
    if (y) return 'This photo is wider than the banner, so it moves up and down.';
    if (x) return 'This photo is taller than the banner, so it moves sideways.';
    return 'This photo already fits the banner exactly — nothing to move.';
  }
}

/// The banner-sized window onto the photo, and the gesture that moves it.
class _Frame extends StatelessWidget {
  final Size frame;
  final String imageUrl;
  final Alignment alignment;
  final bool canDragX;
  final bool canDragY;
  final ValueChanged<DragUpdateDetails> onDrag;

  const _Frame({
    required this.frame,
    required this.imageUrl,
    required this.alignment,
    required this.canDragX,
    required this.canDragY,
    required this.onDrag,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // Pan rather than a single-axis drag even when only one axis moves: the
      // handler ignores the axis with no travel, and a vertical-only detector
      // would swallow diagonal drags on the axis that does move.
      onPanUpdate: (canDragX || canDragY) ? onDrag : null,
      child: SizedBox(
        width: frame.width,
        height: frame.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRect(
              child: buildStoredImage(
                imageUrl,
                width: double.infinity,
                height: double.infinity,
                alignment: alignment,
                errorBuilder: (_, __, ___) => const ColoredBox(
                  color: AppTheme.accentSoft,
                  child: Center(
                    child: Icon(Icons.broken_image_outlined,
                        color: AppTheme.textLight),
                  ),
                ),
              ),
            ),
            // Rule-of-thirds guides, faint. They give the eye something to
            // line a face or a dish up against while dragging.
            IgnorePointer(
              child: CustomPaint(
                painter: const _GuidesPainter(),
                size: Size.infinite,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuidesPainter extends CustomPainter {
  const _GuidesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.28)
      ..strokeWidth = 1;

    for (var i = 1; i < 3; i++) {
      final dx = size.width * i / 3;
      final dy = size.height * i / 3;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), paint);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), paint);
    }
  }

  @override
  bool shouldRepaint(_GuidesPainter oldDelegate) => false;
}
