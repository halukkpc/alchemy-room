import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game_state.dart';
import '../models.dart';
import '../screens/encyclopedia_screen.dart';
import '../theme.dart';
import 'emoji_text.dart';

/// Büyük Eser evrelerinin renkleri: kararma, ağarma, sararma, kızıllaşma ve
/// hepsini birleştiren Taş.
Color opusColor(String id) => switch (id) {
  'nigredo' => const Color(0xFFA49DC2),
  'albedo' => const Color(0xFFEFF3FF),
  'citrinitas' => const Color(0xFFFFD54A),
  'rubedo' => const Color(0xFFFF5A47),
  _ => const Color(0xFFE9C8FF),
};

/// Büyük Eser'in beş durağı yan yana: bulunanlar kendi renginde parlar,
/// bulunmayanlar boş halka olarak bekler.
class OpusTrack extends StatelessWidget {
  const OpusTrack({
    super.key,
    required this.game,
    this.current,
    this.size = 42,
    this.interactive = false,
  });

  final GameState game;

  /// Vurgulanan (az önce bulunan) öğe.
  final String? current;
  final double size;

  /// Bulunan duraklara dokununca ansiklopedi sayfası açılır.
  final bool interactive;

  /// [i]. durağın merkezi, izin sol üst köşesine göre.
  Offset slotCenter(int i) => Offset(i * size * 1.34 + size / 2, size / 2);

  @override
  Widget build(BuildContext context) {
    final stages = game.book.opus;
    final gap = size * .34; // [slotCenter] ile aynı
    return Semantics(
      label: [
        game.t('cat.magnum_opus'),
        for (final s in stages)
          if (game.has(s.id)) game.label(s),
      ].join(', '),
      container: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, s) in stages.indexed) ...[
            if (i > 0)
              Container(
                width: gap,
                height: 2,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(1),
                  gradient: game.has(stages[i - 1].id) && game.has(s.id)
                      ? LinearGradient(
                          colors: [
                            opusColor(stages[i - 1].id).withValues(alpha: .7),
                            opusColor(s.id).withValues(alpha: .7),
                          ],
                        )
                      : null,
                  color: Colors.white.withValues(alpha: .1),
                ),
              ),
            _Stage(
              game: game,
              item: s,
              size: size,
              current: s.id == current,
              interactive: interactive,
            ),
          ],
        ],
      ),
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({
    required this.game,
    required this.item,
    required this.size,
    required this.current,
    required this.interactive,
  });

  final GameState game;
  final Item item;
  final double size;
  final bool current, interactive;

  @override
  Widget build(BuildContext context) {
    if (!game.has(item.id)) {
      return Container(
        key: ValueKey('opus-${item.id}-empty'),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: .25),
          border: Border.all(color: Colors.white.withValues(alpha: .14)),
        ),
      );
    }
    final slot = OpusSlot(
      key: ValueKey('opus-${item.id}'),
      item: item,
      size: size,
      current: current,
    );
    if (!interactive) return slot;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openEntry(context, game, item),
      child: slot,
    );
  }
}

/// Bulunmuş bir Büyük Eser durağı: kendi renginde parlayan yuvarlak.
class OpusSlot extends StatelessWidget {
  const OpusSlot({
    super.key,
    required this.item,
    required this.size,
    this.current = false,
  });

  final Item item;
  final double size;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final c = opusColor(item.id);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-.3, -.4),
          colors: [Color.lerp(AppColors.bg2, c, .3)!, AppColors.bg0],
        ),
        border: Border.all(color: c, width: current ? 2.4 : 1.6),
        boxShadow: [
          BoxShadow(
            color: c.withValues(alpha: current ? .7 : .4),
            blurRadius: current ? 22 : 12,
          ),
        ],
      ),
      child: ItemGlyph(
        emoji: item.emoji,
        icon: item.icon,
        size: size * .5,
        maxWidth: size * .74,
      ),
    );
  }
}

/// Büyük Eser keşfinde madalyondan dışarı saçılan kıvılcımlar ve şok
/// halkaları. [progress] 0→1 patlamanın ilerlemesi; 0 ve 1'de hiçbir şey
/// çizilmez. Kendi boyutunun dışına taşarak çizer, madalyonun arkasına konur.
class OpusBurst extends CustomPainter {
  OpusBurst({required this.progress, required this.colors})
    : super(repaint: progress);
  final Animation<double> progress;
  final List<Color> colors;

  /// (açı, hız, boyut, renk sırası)
  static final _sparks = () {
    final rnd = math.Random(7);
    return [
      for (var i = 0; i < 56; i++)
        (
          rnd.nextDouble() * 2 * math.pi,
          .45 + rnd.nextDouble() * .55,
          1.5 + rnd.nextDouble() * 3,
          rnd.nextInt(1 << 16),
        ),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    final c = size.center(Offset.zero);
    final r0 = size.shortestSide * .45;
    final reach = size.shortestSide * 1.5;

    for (var k = 0; k < 2; k++) {
      final tk = ((t - k * .15) / .7).clamp(0.0, 1.0);
      if (tk <= 0 || tk >= 1) continue;
      final r = r0 + Curves.easeOutCubic.transform(tk) * reach;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * (1 - tk)
          ..color = colors[k % colors.length].withValues(alpha: .65 * (1 - tk))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }

    final e = Curves.easeOutQuart.transform(t);
    final fade = 1 - Curves.easeIn.transform(t);
    for (final (a, speed, s, ci) in _sparks) {
      final p = c + Offset(math.cos(a), math.sin(a)) * (r0 + e * reach * speed);
      final color = colors[ci % colors.length];
      canvas.drawCircle(
        p,
        s * 2.2,
        Paint()
          ..color = color.withValues(alpha: .35 * fade)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 1.5),
      );
      canvas.drawCircle(
        p,
        s * (1 - t * .5),
        Paint()..color = color.withValues(alpha: fade),
      );
    }
  }

  @override
  bool shouldRepaint(OpusBurst old) =>
      old.progress != progress || old.colors != colors;
}
