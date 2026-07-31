import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/sound_effects.dart';
import '../theme/app_theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
// RouletteTab — exported for use in MainScreen's bottom nav
// ─────────────────────────────────────────────────────────────────────────────

/// A single item on the roulette wheel.
class RouletteItem {
  String name;
  int weight; // 1–10

  RouletteItem(this.name, this.weight);
}

// ── Wheel Painter ─────────────────────────────────────────────────────────────

class WheelPainter extends CustomPainter {
  final List<RouletteItem> items;
  final double rotation;

  static const List<Color> colors = [
    Color(0xFFE64A19),
    Color(0xFFFFA800),
    Color(0xFF6C5CE7),
    Color(0xFF00B894),
    Color(0xFF0984E3),
    Color(0xFFE17055),
    Color(0xFF00CEC9),
    Color(0xFFF9CA24),
    Color(0xFFD63031),
    Color(0xFF55EFC4),
    Color(0xFF9B59B6),
    Color(0xFF2ECC71),
  ];

  const WheelPainter({required this.items, required this.rotation});

  int get _total => items.fold(0, (s, e) => s + e.weight);

  @override
  void paint(Canvas canvas, Size size) {
    if (items.isEmpty) return;

    // Leave room outside the wedges for the rim, so the frame never gets
    // clipped by the widget bounds.
    const rimWidth = 10.0;
    final r = size.width / 2 - rimWidth - 2;
    final center = Offset(size.width / 2, size.height / 2);
    final total = _total;
    final bounds = Rect.fromCircle(center: Offset.zero, radius: r);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    double startAngle = -math.pi / 2;

    for (int i = 0; i < items.length; i++) {
      final sweep = (items[i].weight / total) * 2 * math.pi;
      final color = colors[i % colors.length];

      // Fill wedge — lifted toward white at the hub and deepened at the rim so
      // the wheel reads as a disc rather than a flat pie chart.
      canvas.drawArc(
        bounds,
        startAngle,
        sweep,
        true,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Color.lerp(color, Colors.white, 0.30)!,
              color,
              Color.lerp(color, Colors.black, 0.16)!,
            ],
            stops: const [0.0, 0.66, 1.0],
          ).createShader(bounds),
      );

      // Divider border
      canvas.drawArc(
        bounds,
        startAngle,
        sweep,
        true,
        Paint()
          ..color = Colors.white.withOpacity(0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeJoin = StrokeJoin.round,
      );

      // Label text if the wedge is large enough to hold it
      if (sweep > 0.22 && r > 40) {
        final midAngle = startAngle + sweep / 2;
        canvas.save();
        canvas.rotate(midAngle);
        canvas.translate(r * 0.60, 0);
        canvas.rotate(math.pi / 2);

        String label = items[i].name;
        if (label.length > 10) label = '${label.substring(0, 9)}…';

        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              color: Colors.white,
              fontSize: (r * 0.052).clamp(10.0, 14.0),
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
              shadows: const [
                Shadow(color: Colors.black45, blurRadius: 4, offset: Offset(0, 1)),
              ],
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout(maxWidth: r * 0.6);

        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
      }

      startAngle += sweep;
    }

    canvas.restore();

    // ── Frame ─────────────────────────────────────────────────────────────
    // Drawn outside the rotation so the rim and its studs stay put while the
    // wedges turn underneath — it reads as a fixed housing.
    final rimCenter = r + rimWidth / 2;

    canvas.drawCircle(
      center,
      rimCenter,
      Paint()
        ..color = AppTheme.primaryDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = rimWidth,
    );
    canvas.drawCircle(
      center,
      rimCenter - rimWidth / 2 + 1,
      Paint()
        ..color = Colors.white.withOpacity(0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Studs around the rim
    const studCount = 16;
    final studPaint = Paint()..color = Colors.white.withOpacity(0.85);
    for (int i = 0; i < studCount; i++) {
      final a = (i / studCount) * 2 * math.pi - math.pi / 2;
      canvas.drawCircle(
        center + Offset(math.cos(a), math.sin(a)) * rimCenter,
        2.1,
        studPaint,
      );
    }

    // ── Hub ───────────────────────────────────────────────────────────────
    final hubR = r * 0.14;
    canvas.drawCircle(
      center.translate(0, 2),
      hubR,
      Paint()
        ..color = Colors.black.withOpacity(0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(center, hubR, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      hubR,
      Paint()
        ..color = AppTheme.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(center, hubR * 0.36, Paint()..color = AppTheme.primary);
  }

  @override
  bool shouldRepaint(WheelPainter old) {
    if (old.rotation != rotation) return true;
    if (old.items.length != items.length) return true;
    for (int i = 0; i < items.length; i++) {
      if (old.items[i].name != items[i].name) return true;
      if (old.items[i].weight != items[i].weight) return true;
    }
    return false;
  }
}

// ── Pointer Painter ───────────────────────────────────────────────────────────

class PointerPainter extends CustomPainter {
  const PointerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final tipY = size.height;

    final path = Path()
      ..moveTo(cx, tipY)
      ..lineTo(cx - size.width / 2, size.height * 0.34)
      ..quadraticBezierTo(cx - size.width / 2, 0, cx, 0)
      ..quadraticBezierTo(cx + size.width / 2, 0, cx + size.width / 2,
          size.height * 0.34)
      ..close();

    // Drop shadow so the needle floats above the wheel instead of sitting in it
    canvas.drawPath(
      path.shift(const Offset(0, 2)),
      Paint()
        ..color = Colors.black.withOpacity(0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(path, Paint()..color = AppTheme.primaryDark);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(
      Offset(cx, size.height * 0.28),
      3,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── RouletteTab Widget ────────────────────────────────────────────────────────

class RouletteTab extends StatefulWidget {
  const RouletteTab({super.key});

  @override
  State<RouletteTab> createState() => _RouletteTabState();
}

class _RouletteTabState extends State<RouletteTab>
    with SingleTickerProviderStateMixin {
  static const int _maxItems = 12;

  final List<RouletteItem> _items = [
    RouletteItem('Adobo', 3),
    RouletteItem('Sinigang', 2),
    RouletteItem('Lechon', 2),
    RouletteItem('Kare-Kare', 1),
    RouletteItem('Tinola', 2),
  ];

  late AnimationController _spinCtrl;
  late Animation<double> _spinAnim;
  double _wheelAngle = 0.0;
  bool _isSpinning = false;
  String? _winner;
  final _addCtrl = TextEditingController();
  final _rng = math.Random();

  static const _humors = [
    "Indecisive? Same. Let the wheel judge you.",
    "Add anything — 'bahala na' is also a valid entry.",
    "Higher weight means higher destiny. That's science.",
    "Your friends said 'kain tayo' but never said what. This is that.",
    "Even your lola uses this. She just calls it a gut feeling.",
  ];
  late final String _humor;

  int get _total => _items.fold(0, (s, e) => s + e.weight);

  @override
  void initState() {
    super.initState();
    _humor = _humors[_rng.nextInt(_humors.length)];
    _spinCtrl = AnimationController(vsync: this, duration: Duration.zero);
  }

  @override
  void dispose() {
    // A spin that outlives its screen would keep playing over the next tab.
    SoundEffects.stopSpin();
    _spinCtrl.dispose();
    _addCtrl.dispose();
    super.dispose();
  }

  void _spin() {
    if (_isSpinning || _items.length < 2) return;
    SoundEffects.spin();
    setState(() {
      _isSpinning = true;
      _winner = null;
    });

    final spins = 5 + _rng.nextInt(6);
    final extra = _rng.nextDouble() * 2 * math.pi;
    final target = _wheelAngle + spins * 2 * math.pi + extra;

    // The wheel runs exactly as long as spinning_wheel.mp3, so the last of the
    // sound lands on the moment the wedge settles under the needle. To make
    // spins longer or shorter, change SoundEffects.spinLength — it is measured
    // from the audio file, not guessed here.
    _spinCtrl.duration = SoundEffects.spinLength;
    _spinAnim = Tween<double>(begin: _wheelAngle, end: target).animate(
      CurvedAnimation(parent: _spinCtrl, curve: Curves.easeOutQuart),
    )..addListener(() => setState(() => _wheelAngle = _spinAnim.value));

    _spinCtrl.reset();
    _spinCtrl.forward().then((_) {
      if (!mounted) return;
      final normalized =
          ((-_wheelAngle % (2 * math.pi)) + 2 * math.pi) % (2 * math.pi);
      double cum = 0;
      String? win;
      for (final item in _items) {
        cum += (item.weight / _total) * 2 * math.pi;
        if (normalized < cum) {
          win = item.name;
          break;
        }
      }
      SoundEffects.success();
      setState(() {
        _winner = win ?? _items.last.name;
        _isSpinning = false;
      });
    });
  }

  void _addItem() {
    final name = _addCtrl.text.trim();
    if (name.isEmpty || _items.length >= _maxItems) return;
    SoundEffects.tap();
    setState(() => _items.add(RouletteItem(name, 1)));
    _addCtrl.clear();
  }

  void _removeItem(int i) {
    if (_isSpinning) return;
    SoundEffects.tap();
    setState(() {
      _items.removeAt(i);
      _winner = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: const Text('Ulam Roulette')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHumorCard(),
            const SizedBox(height: 22),
            _buildWheel(),
            const SizedBox(height: 20),
            _buildSpinButton(),
            _buildWinnerBanner(),
            const SizedBox(height: 26),
            _buildAddItemSection(),
            const SizedBox(height: 24),
            if (_items.isNotEmpty) _buildItemsList(),
          ],
        ),
      ),
    );
  }

  // ── Sub-builders ────────────────────────────────────────────────────────────

  /// The note at the top of the tab — one of [_humors], picked once per visit.
  Widget _buildHumorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE7D6), Color(0xFFFFF7EF)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.accentSoft),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                size: 17, color: AppTheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NOTE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _humor,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWheel() {
    return Center(
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Fills the column on a phone, capped so it does not dominate a
          // tablet or a landscape window.
          final diameter = math.min(constraints.maxWidth, 320.0);

          return SizedBox(
            width: diameter,
            height: diameter + 14,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Positioned(
                  top: 14,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 320),
                    width: diameter,
                    height: diameter,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary
                              .withOpacity(_isSpinning ? 0.38 : 0.16),
                          blurRadius: _isSpinning ? 34 : 16,
                          spreadRadius: _isSpinning ? 2 : 0,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: _items.isEmpty
                        ? _buildEmptyWheel()
                        : CustomPaint(
                            painter: WheelPainter(
                              items: _items,
                              rotation: _wheelAngle,
                            ),
                          ),
                  ),
                ),
                // Fixed needle, overlapping the rim so it clearly points into
                // the wedge it selects.
                if (_items.isNotEmpty)
                  const SizedBox(
                    width: 24,
                    height: 32,
                    child: CustomPaint(painter: PointerPainter()),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyWheel() {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: AppTheme.divider, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_circle_outline_rounded,
              size: 34, color: AppTheme.textLight.withOpacity(0.7)),
          const SizedBox(height: 8),
          const Text(
            'Add items below to\nbuild your wheel',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textLight,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpinButton() {
    final canSpin = !_isSpinning && _items.length >= 2;

    final String label;
    final Widget leading;
    if (_items.length < 2) {
      label = 'Add at least 2 items first';
      leading = const Icon(Icons.lock_outline_rounded, size: 20);
    } else if (_isSpinning) {
      label = 'Spinning…';
      leading = const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          valueColor: AlwaysStoppedAnimation(Colors.white),
        ),
      );
    } else {
      label = 'SPIN THE WHEEL';
      leading = const Icon(Icons.rotate_right_rounded, size: 22);
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: canSpin ? _spin : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppTheme.primary.withOpacity(0.35),
          disabledForegroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
          ),
          elevation: canSpin ? 5 : 0,
          shadowColor: AppTheme.primary.withOpacity(0.45),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            leading,
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWinnerBanner() {
    final show = _winner != null && !_isSpinning;

    // The reveal is deliberately unhurried so it lands with success.mp3 rather
    // than snapping into place ahead of it — see SoundEffects.successLength.
    return AnimatedSwitcher(
      duration: SoundEffects.successLength ~/ 3,
      switchInCurve: Curves.easeOutBack,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(scale: anim, child: child),
      ),
      child: !show
          ? const SizedBox(width: double.infinity)
          : Padding(
              key: ValueKey(_winner),
              padding: const EdgeInsets.only(top: 16),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.primary, AppTheme.primaryDark],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withOpacity(0.42),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.emoji_events_rounded,
                            size: 15, color: Colors.white.withOpacity(0.8)),
                        const SizedBox(width: 7),
                        Text(
                          'THE WHEEL HAS SPOKEN',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _winner ?? '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                        height: 1.1,
                        shadows: [
                          Shadow(color: Colors.black26, blurRadius: 6),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextButton.icon(
                      onPressed: _spin,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text(
                        'Spin Again',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.white.withOpacity(0.2),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppTheme.buttonRadius),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildAddItemSection() {
    final atMax = _items.length >= _maxItems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          icon: Icons.playlist_add_rounded,
          title: 'Add Your Food Items',
          subtitle: atMax
              ? 'Maximum $_maxItems items reached.'
              : 'Type any food and tap add to put it on the wheel.',
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _addCtrl,
                enabled: !atMax,
                onSubmitted: (_) => _addItem(),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: 'e.g. Bulalo, Nilaga, Pinakbet…',
                  hintStyle: const TextStyle(
                      color: AppTheme.textLight, fontWeight: FontWeight.w500),
                  prefixIcon: const Icon(Icons.restaurant_rounded,
                      size: 19, color: AppTheme.textLight),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppTheme.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppTheme.divider),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: AppTheme.primary, width: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              onPressed: atMax ? null : _addItem,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppTheme.primary.withOpacity(0.3),
                minimumSize: const Size(54, 52),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
              child: const Icon(Icons.add_rounded, size: 26),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildItemsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          icon: Icons.tune_rounded,
          title: 'Spin Candidates',
          subtitle: 'Slide to adjust chance — higher weight, more likely.',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.chipBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${_items.length}/$_maxItems',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppTheme.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        ...List.generate(_items.length, _buildItemRow),
      ],
    );
  }

  Widget _sectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: AppTheme.primary),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textLight, height: 1.3),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing],
      ],
    );
  }

  Widget _buildItemRow(int i) {
    final item = _items[i];
    final pct = _total > 0 ? (item.weight / _total * 100).round() : 0;
    final color = WheelPainter.colors[i % WheelPainter.colors.length];
    final isWinner = _winner == item.name && !_isSpinning;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: isWinner ? color.withOpacity(0.28) : AppTheme.cardShadow,
            blurRadius: isWinner ? 12 : 6,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: isWinner
                      ? Border.all(color: color.withOpacity(0.35), width: 3)
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$pct%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
              IconButton(
                onPressed: _isSpinning ? null : () => _removeItem(i),
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                splashRadius: 20,
                tooltip: 'Remove ${item.name}',
                icon: const Icon(Icons.close_rounded,
                    color: AppTheme.textLight),
              ),
            ],
          ),
          Row(
            children: [
              const Text('Low',
                  style:
                      TextStyle(fontSize: 10, color: AppTheme.textLight)),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    trackShape: const RoundedRectSliderTrackShape(),
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 7),
                    overlayShape:
                        const RoundSliderOverlayShape(overlayRadius: 14),
                    activeTrackColor: color,
                    inactiveTrackColor: color.withOpacity(0.15),
                    thumbColor: color,
                    overlayColor: color.withOpacity(0.12),
                    showValueIndicator: ShowValueIndicator.always,
                    valueIndicatorColor: color,
                  ),
                  child: Slider(
                    value: item.weight.toDouble(),
                    min: 1,
                    max: 10,
                    divisions: 9,
                    label: '${item.weight}',
                    onChanged: _isSpinning
                        ? null
                        : (v) => setState(() => item.weight = v.round()),
                  ),
                ),
              ),
              const Text('High',
                  style:
                      TextStyle(fontSize: 10, color: AppTheme.textLight)),
            ],
          ),
        ],
      ),
    );
  }
}
