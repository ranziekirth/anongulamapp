import 'dart:math' as math;
import 'package:flutter/material.dart';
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
    Color(0xFFE8336D),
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

    final r = size.width / 2 - 3;
    final center = Offset(size.width / 2, size.height / 2);
    final total = _total;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    double startAngle = -math.pi / 2;

    for (int i = 0; i < items.length; i++) {
      final sweep = (items[i].weight / total) * 2 * math.pi;
      final color = colors[i % colors.length];

      // Fill wedge
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r),
        startAngle, sweep, true,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );

      // Divider border
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r),
        startAngle, sweep, true,
        Paint()
          ..color = Colors.white.withOpacity(0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      // Label text if wedge is large enough
      if (sweep > 0.25 && r > 40) {
        final midAngle = startAngle + sweep / 2;
        canvas.save();
        canvas.rotate(midAngle);
        canvas.translate(r * 0.62, 0);
        canvas.rotate(math.pi / 2);

        String label = items[i].name;
        if (label.length > 9) label = '${label.substring(0, 7)}…';

        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              shadows: [Shadow(color: Colors.black38, blurRadius: 3)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: r * 0.55);

        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
      }

      startAngle += sweep;
    }

    // Hub
    canvas.drawCircle(Offset.zero, r * 0.11,
        Paint()..color = Colors.white..style = PaintingStyle.fill);
    canvas.drawCircle(Offset.zero, r * 0.11,
        Paint()
          ..color = AppTheme.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);

    canvas.restore();

    // Outer ring
    canvas.drawCircle(
      center,
      r + 3,
      Paint()
        ..color = AppTheme.primaryDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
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
    final path = Path()
      ..moveTo(cx, size.height)
      ..lineTo(cx - 11, 0)
      ..lineTo(cx + 11, 0)
      ..close();

    canvas.drawPath(
        path, Paint()..color = AppTheme.primaryDark..style = PaintingStyle.fill);
    canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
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
    "Indecisive? Same. Let the wheel judge you. 😂",
    "Add anything — 'bahala na' is also valid. 🤷",
    "Higher weight = higher destiny. Science. 📊",
    "Your friends said 'kain tayo' but not WHAT. This is that. 🍽️",
    "Even your lola uses this. She calls it 'gut feeling.' 👵",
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
    _spinCtrl.dispose();
    _addCtrl.dispose();
    super.dispose();
  }

  void _spin() {
    if (_isSpinning || _items.length < 2) return;
    setState(() {
      _isSpinning = true;
      _winner = null;
    });

    final spins = 5 + _rng.nextInt(6);
    final extra = _rng.nextDouble() * 2 * math.pi;
    final target = _wheelAngle + spins * 2 * math.pi + extra;

    _spinCtrl.duration =
        Duration(milliseconds: 3000 + _rng.nextInt(1500));
    _spinAnim = Tween<double>(begin: _wheelAngle, end: target).animate(
      CurvedAnimation(parent: _spinCtrl, curve: Curves.decelerate),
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
      setState(() {
        _winner = win ?? _items.last.name;
        _isSpinning = false;
      });
    });
  }

  void _addItem() {
    final name = _addCtrl.text.trim();
    if (name.isEmpty || _items.length >= 12) return;
    setState(() => _items.add(RouletteItem(name, 1)));
    _addCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: const Text('Ulam Roulette 🎡')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHumorCard(),
            const SizedBox(height: 24),
            _buildWheel(),
            const SizedBox(height: 20),
            _buildSpinButton(),
            if (_winner != null && !_isSpinning) ...[
              const SizedBox(height: 16),
              _buildWinnerBanner(),
            ],
            const SizedBox(height: 28),
            _buildAddItemSection(),
            const SizedBox(height: 20),
            if (_items.isNotEmpty) _buildItemsList(),
          ],
        ),
      ),
    );
  }

  // ── Sub-builders ────────────────────────────────────────────────────────────

  Widget _buildHumorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [Color(0xFFFFE4EF), Color(0xFFFFF5F8)]),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.accentPink),
      ),
      child: Row(
        children: [
          const Text('🎲', style: TextStyle(fontSize: 24)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _humor,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textDark,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWheel() {
    return Center(
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          // Fixed pointer triangle
          const SizedBox(
            width: 28,
            height: 28,
            child: CustomPaint(painter: PointerPainter()),
          ),
          // Spinning wheel
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: SizedBox(
              width: 280,
              height: 280,
              child: _items.isEmpty
                  ? Center(
                child: Text(
                  'Add items below!',
                  style: TextStyle(
                      color: Colors.grey[400],
                      fontWeight: FontWeight.w600),
                ),
              )
                  : CustomPaint(
                painter: WheelPainter(
                  items: _items,
                  rotation: _wheelAngle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpinButton() {
    final canSpin = !_isSpinning && _items.length >= 2;
    String label;
    if (_items.length < 2) {
      label = 'Add at least 2 items first';
    } else if (_isSpinning) {
      label = '🎡  Spinning...';
    } else {
      label = '🎡  SPIN THE WHEEL!';
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: canSpin ? _spin : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppTheme.primary.withOpacity(0.4),
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          elevation: 4,
          shadowColor: AppTheme.primary.withOpacity(0.4),
        ),
        child: Text(label,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800)),
      ),
    );
  }

  Widget _buildWinnerBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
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
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            '🎉  The wheel has spoken!',
            style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Text(
            _winner ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              shadows: [Shadow(color: Colors.black26, blurRadius: 6)],
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _spin,
            style: TextButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.2),
              foregroundColor: Colors.white,
              padding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
            ),
            child: const Text('Spin Again 🔄',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildAddItemSection() {
    final atMax = _items.length >= 12;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Add Your Food Items',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark),
        ),
        const SizedBox(height: 4),
        Text(
          atMax
              ? 'Maximum 12 items reached.'
              : 'Type any food and tap + to add it to the wheel.',
          style: const TextStyle(fontSize: 12, color: AppTheme.textLight),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _addCtrl,
                onSubmitted: (_) => _addItem(),
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'e.g. Bulalo, Nilaga, Pinakbet…',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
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
                minimumSize: const Size(52, 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 2,
              ),
              child: const Icon(Icons.add_rounded, size: 24),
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
        Row(
          children: [
            const Text(
              '🎯 Spin Candidates',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark),
            ),
            const Spacer(),
            Text(
              '${_items.length}/12',
              style:
              const TextStyle(fontSize: 12, color: AppTheme.textLight),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Slide to adjust chance — higher weight = more likely.',
          style: TextStyle(fontSize: 12, color: AppTheme.textLight),
        ),
        const SizedBox(height: 12),
        ...List.generate(_items.length, _buildItemRow),
      ],
    );
  }

  Widget _buildItemRow(int i) {
    final item = _items[i];
    final pct = _total > 0 ? (item.weight / _total * 100).round() : 0;
    final color = WheelPainter.colors[i % WheelPainter.colors.length];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: AppTheme.cardShadow,
              blurRadius: 6,
              offset: const Offset(0, 2))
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
                decoration:
                BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.name,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark),
                ),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20)),
                child: Text(
                  '$pct%',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: color),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => setState(() => _items.removeAt(i)),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.close_rounded,
                      size: 15, color: Colors.redAccent),
                ),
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
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7),
                    overlayShape:
                    const RoundSliderOverlayShape(overlayRadius: 14),
                    activeTrackColor: color,
                    inactiveTrackColor: color.withOpacity(0.15),
                    thumbColor: color,
                    overlayColor: color.withOpacity(0.12),
                  ),
                  child: Slider(
                    value: item.weight.toDouble(),
                    min: 1,
                    max: 10,
                    divisions: 9,
                    onChanged: (v) =>
                        setState(() => item.weight = v.round()),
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