import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game_state.dart';
import '../ranks.dart';
import '../theme.dart';
import '../widgets/emoji_text.dart';
import '../widgets/sigils.dart';

/// Yeni rütbeye yükselince açılan kutlama: "mühür". Madalyon yukarıdan
/// inip damga gibi basar; ekran sarsılır, şok halkaları ve toz yayılır,
/// ardından etrafında simya işaretleri döner. Keşif kutlamalarının
/// ışınlarından ve kıvılcımlarından bilerek farklıdır.
///
/// Sesi (`Sfx.rank`) ekran açılırken çalınır; içindeki darbe gerçek
/// zamanda [_impact] × [_slow] anına (≈ .45 sn) denk gelecek şekilde
/// üretilmiştir (bkz. `tool/gen_assets.py`).
class RankScreen extends StatefulWidget {
  const RankScreen({super.key, required this.game, required this.rank});

  final GameState game;

  /// [ranks] içindeki sıra.
  final int rank;

  @override
  State<RankScreen> createState() => _RankScreenState();
}

/// Aşağıdaki süreler tasarım zamanıdır; ekranda [_slow] kat yavaş akar.
/// Değiştirilirse sesteki darbe de kaydırılmalı.
const _slow = 1.3;

/// Mührün bastığı an (sn, tasarım zamanı).
const _impact = .35;

/// Açılışın toplam süresi (sn, tasarım zamanı); sonrasında yalnızca işaret
/// çemberi döner.
const _length = 2.0;

double _clamp01(double x) => x.clamp(0.0, 1.0);

class _RankScreenState extends State<RankScreen> with TickerProviderStateMixin {
  late final _time = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (_length * _slow * 1000).round()),
  );
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 25),
  );
  Timer? _thud;

  bool get _still => widget.game.reduceMotion;

  @override
  void initState() {
    super.initState();
    if (_still) {
      _time.value = 1;
    } else {
      _time.forward();
      _spin.repeat();
    }
    // Titreşim mührün bastığı anda gelir, sesteki darbeyle birlikte.
    _thud = Timer(Duration(milliseconds: (_impact * _slow * 1000).round()), () {
      if (mounted) widget.game.buzz(Haptic.hard);
    });
  }

  @override
  void dispose() {
    _thud?.cancel();
    _time.dispose();
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.game, r = ranks[widget.rank];
    const size = 150.0, radius = size / 2;
    // İşaret çemberi başlığa ve ada değmesin: madalyon kenarından çemberin
    // dış çizgisine kadarki boşluk ve biraz pay.
    const gap = radius * (_SealPainter.ring + _SealPainter.band - 1) + 8;
    final scene = Listenable.merge([_time, _spin]);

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
                    Color.lerp(
                      AppColors.bg1,
                      AppColors.gold,
                      .22,
                    )!.withValues(alpha: .97),
                    const Color(0xFF0D0820).withValues(alpha: .98),
                  ],
                ),
              ),
            ),
            AnimatedBuilder(
              animation: scene,
              builder: (context, _) {
                final t = _time.value * _length;
                final fade = _clamp01((t - .7) / .5);
                // Mühür: 2.3 kat büyükten ve yukarıdan hızlanarak iner.
                final fall = math.pow(_clamp01(t / _impact), 3).toDouble();
                final shake = t > _impact && t < _impact + .5
                    ? math.sin((t - _impact) * 70) *
                          7 *
                          (1 - (t - _impact) / .5)
                    : 0.0;
                return Transform.translate(
                  offset: Offset(shake, 0),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        children: [
                          const Spacer(flex: 3),
                          Opacity(
                            opacity: fade,
                            child: Text(
                              g.t('rankUp'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.gold2,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: gap),
                          CustomPaint(
                            painter: _SealPainter(
                              time: t,
                              spin: _spin.value * 2 * math.pi,
                              radius: radius,
                            ),
                            child: Transform.translate(
                              offset: Offset(0, -radius * 1.25 * (1 - fall)),
                              child: Transform.scale(
                                scale: 2.3 - 1.3 * fall,
                                child: Opacity(
                                  opacity: _clamp01(t / _impact),
                                  child: _Seal(
                                    size: size,
                                    emoji: r.emoji,
                                    glow: t >= _impact ? 1 : .4,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: gap),
                          Opacity(
                            opacity: fade,
                            child: Column(
                              children: [
                                Text(
                                  g.t('rank.${r.id}'),
                                  textAlign: TextAlign.center,
                                  style: serif.copyWith(
                                    fontSize: 34,
                                    color: AppColors.gold,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  g.t('rankDesc.${r.id}'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.ink2,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    fontStyle: FontStyle.italic,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 22),
                                RankLadder(rank: widget.rank),
                                const SizedBox(height: 14),
                                Text(
                                  '${widget.rank + 1} / ${ranks.length}',
                                  style: serif.copyWith(
                                    fontSize: 18,
                                    color: AppColors.gold2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(flex: 4),
                          Opacity(
                            opacity: _clamp01((t - 1.1) / .5),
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
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Rütbenin simgesini taşıyan altın çerçeveli madalyon.
class _Seal extends StatelessWidget {
  const _Seal({required this.size, required this.emoji, required this.glow});
  final double size, glow;
  final String emoji;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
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
        color: AppColors.gold.withValues(alpha: .85),
        width: 3,
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.gold.withValues(alpha: .55 * glow),
          blurRadius: 70 * glow,
          spreadRadius: 4,
        ),
      ],
    ),
    child: EmojiText(emoji, size: size * .45),
  );
}

/// Madalyonun çevresi: bastığı anda şok halkaları ve toz, sonra yavaşça
/// dönen simya işaretleri çemberi. Kendi kutusunun dışına taşarak çizer.
class _SealPainter extends CustomPainter {
  _SealPainter({required this.time, required this.spin, required this.radius});

  /// Açılıştaki an (sn) ve işaret çemberinin dönüşü (rad).
  final double time, spin;
  final double radius;

  /// İşaret çemberinin yarıçapı ve çizgilerinin ondan uzaklığı (R cinsinden).
  static const ring = 1.5, band = .2;

  /// (yön, hız, boyut): mühür basınca yanlara ve hafifçe yukarı saçılan toz.
  static final _dust = () {
    final rnd = math.Random(7);
    return [
      for (var i = 0; i < 30; i++)
        (
          math.pi + rnd.nextDouble() * math.pi,
          2.1 + rnd.nextDouble() * 2.9,
          1.5 + rnd.nextDouble() * 2.5,
        ),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = radius, k = r / 56;

    // İşaret çemberi: mühür oturduktan sonra belirir.
    final shown = _clamp01((time - .6) / .6);
    if (shown > 0) {
      final rad = r * ring;
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.gold.withValues(alpha: .35 * shown);
      canvas
        ..drawCircle(c, rad - r * band, line)
        ..drawCircle(c, rad + r * band, line);
      final ink = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * k
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.gold2.withValues(alpha: .9 * shown);
      for (final (i, draw) in sigils.indexed) {
        final a = -math.pi / 2 + i * 2 * math.pi / sigils.length + spin;
        draw(canvas, c + Offset.fromDirection(a, rad), r * .11, ink);
      }
    }

    if (time < _impact) return;
    final since = time - _impact;

    // İki şok halkası, ikincisi biraz geriden.
    for (var i = 0; i < 2; i++) {
      final q = (since - i * .12) / .7;
      if (q <= 0 || q >= 1) continue;
      final grow = 1 - math.pow(1 - q, 3);
      canvas.drawCircle(
        c,
        r + grow * r * 3,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * k * (1 - q)
          ..color = AppColors.gold2.withValues(alpha: .7 * (1 - q)),
      );
    }

    // Toz: madalyonun alt kenarından saçılır, yerçekimiyle düşer.
    if (since < 1.2) {
      final fade = 1 - since / 1.2;
      final dust = Paint()
        ..color = const Color(0xFFE6C88C).withValues(alpha: .8 * fade);
      for (final (a, speed, s) in _dust) {
        final v = speed * r;
        canvas.drawCircle(
          c +
              Offset(
                math.cos(a) * (r + v * since),
                r * .6 +
                    math.sin(a) * v * since * .35 +
                    r * 1.07 * since * since,
              ),
          s * k,
          dust,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SealPainter old) =>
      old.time != time || old.spin != spin || old.radius != radius;
}

/// Sekiz rütbe yan yana: alınanlar simgesiyle, alınmayanlar boş halka.
class RankLadder extends StatelessWidget {
  const RankLadder({super.key, required this.rank, this.size = 30});
  final int rank;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, r) in ranks.indexed) ...[
        if (i > 0)
          Container(
            width: size * .22,
            height: 2,
            color: i <= rank
                ? AppColors.gold.withValues(alpha: .7)
                : Colors.white.withValues(alpha: .1),
          ),
        Container(
          key: ValueKey('rank-$i'),
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: .25),
            border: Border.all(
              color: i <= rank
                  ? AppColors.gold
                  : Colors.white.withValues(alpha: .14),
              width: i == rank ? 2.2 : 1.4,
            ),
            boxShadow: [
              if (i == rank)
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: .6),
                  blurRadius: 14,
                ),
            ],
          ),
          child: i <= rank ? EmojiText(r.emoji, size: size * .5) : null,
        ),
      ],
    ],
  );
}
