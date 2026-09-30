import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/emoji_text.dart';
import '../widgets/medallion.dart';

/// Yeni öğe keşfedilince açılan tam ekran kutlama.
class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({
    super.key,
    required this.game,
    required this.item,
    this.from,
    this.earnedHint = false,
    this.byTime = false,
  });

  final GameState game;
  final Item item;
  final (Item, Item)? from;
  final bool earnedHint;
  final bool byTime;

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen>
    with TickerProviderStateMixin {
  late final _rays = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  )..repeat();
  late final _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void dispose() {
    _rays.dispose();
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.game, it = widget.item;
    final still = g.reduceMotion;
    CurvedAnimation curve(Curve c, double from, double to) => CurvedAnimation(
      parent: _enter,
      curve: Interval(from, to, curve: c),
    );
    final pop = curve(Curves.elasticOut, 0, .75);
    final fade = curve(Curves.easeOut, .3, .8);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          g.tap();
          Navigator.pop(context);
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -.25),
                  radius: 1.1,
                  colors: [
                    const Color(0xFF3A2380).withValues(alpha: .97),
                    const Color(0xFF0D0820).withValues(alpha: .98),
                  ],
                ),
              ),
            ),
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _rays,
                builder: (_, _) =>
                    CustomPaint(painter: _RayPainter(still ? 0 : _rays.value)),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    const Spacer(flex: 3),
                    FadeTransition(
                      opacity: fade,
                      child: Text(
                        g.t(widget.byTime ? 'discAuto' : 'discTitle'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.gold2,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    ScaleTransition(
                      scale: still ? const AlwaysStoppedAnimation(1.0) : pop,
                      child: Container(
                        width: 190,
                        height: 190,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.white.withValues(alpha: .2),
                              Colors.white.withValues(alpha: .04),
                            ],
                          ),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: .8),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold.withValues(alpha: .55),
                              blurRadius: 70,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: ItemGlyph(
                          emoji: it.emoji,
                          icon: it.icon,
                          size: 96,
                          maxWidth: 150,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    FadeTransition(
                      opacity: fade,
                      child: Column(
                        children: [
                          Text(
                            g.label(it),
                            textAlign: TextAlign.center,
                            style: serif.copyWith(
                              fontSize: 34,
                              color: AppColors.gold,
                              letterSpacing: 1.5,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            g.t('layer.${it.layer}'),
                            style: const TextStyle(
                              color: AppColors.ink2,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (widget.from case (final a, final b)) ...[
                            const SizedBox(height: 22),
                            _Recipe(a: a, b: b, result: it),
                          ],
                          const SizedBox(height: 22),
                          Text(
                            '${g.found.length} / ${g.book.total}',
                            style: serif.copyWith(
                              fontSize: 18,
                              color: AppColors.gold2,
                            ),
                          ),
                          if (widget.earnedHint) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.gold.withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: AppColors.gold.withValues(alpha: .6),
                                ),
                              ),
                              child: Text(
                                '💡 ${g.t('hintEarned')}',
                                style: const TextStyle(
                                  color: AppColors.gold2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Spacer(flex: 4),
                    FadeTransition(
                      opacity: curve(Curves.easeIn, .6, 1),
                      child: Text(
                        g.t('discTap'),
                        style: const TextStyle(
                          color: AppColors.ink3,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Recipe extends StatelessWidget {
  const _Recipe({required this.a, required this.b, required this.result});
  final Item a, b, result;

  @override
  Widget build(BuildContext context) {
    Widget tile(Item i) =>
        Medallion(emoji: i.emoji, icon: i.icon, diameter: 52);
    const op = TextStyle(
      color: AppColors.ink2,
      fontSize: 20,
      fontWeight: FontWeight.w700,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        tile(a),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Text('+', style: op),
        ),
        tile(b),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Text('=', style: op),
        ),
        tile(result),
      ],
    );
  }
}

class _RayPainter extends CustomPainter {
  _RayPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * .375);
    final r = size.longestSide;
    const n = 14;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.gold.withValues(alpha: .28),
          AppColors.gold.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: c, radius: r * .6));
    for (var i = 0; i < n; i++) {
      final a = t * 2 * math.pi + i * 2 * math.pi / n;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + math.cos(a - .07) * r, c.dy + math.sin(a - .07) * r)
        ..lineTo(c.dx + math.cos(a + .07) * r, c.dy + math.sin(a + .07) * r)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_RayPainter old) => old.t != t;
}
