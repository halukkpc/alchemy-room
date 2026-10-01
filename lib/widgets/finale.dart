import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import 'opus.dart';

/// Büyük Eser'in finali, ana ekranda: dört evre izlerinden yükselip altın
/// kürenin etrafında dönmeye başlar, hızlandıkça küreye yaklaşır ve onunla
/// birleşir. Büyük patlamanın ardından ekranın ortasında Felsefe Taşı doğar,
/// kendi etrafında döner ve sonra kürenin eski yerine yerleşir.
///
/// Zaman çizelgesi saniye cinsinden; küre ([Orrery]) de aynı çizelgeyi okur.
abstract final class Finale {
  /// Evreler yükselmeye başlar (yazılar bu arada söner).
  static const lift = .8;

  /// Evreler yörüngedeki yerlerine oturdu; dönüş yavaşça başlar.
  static const orbiting = 3.6;

  /// Dönüş hızlanmaya, yörünge daralmaya başlar.
  static const spiral = 4.6;

  /// Evreler küreye girer: patlama.
  static const bang = 10.5;

  /// Patlamanın ışığı çekilirken Taş belirir.
  static const born = bang + 1.6;

  /// Taş yerine dönmeye başlar.
  static const home = bang + 6.6;

  /// Taş kürenin yerine oturdu, dönüşü durdu.
  static const landed = bang + 10.1;

  /// Yazılar geri geldi.
  static const total = landed + .6;

  static Duration get duration =>
      Duration(milliseconds: (total * 1000).round());

  /// Patlama ışığı küreyi örttükten sonra küre ve halkalar yoktur.
  static bool gone(double s) => s >= bang + .12;

  /// Yörüngenin yarıçapı (kürenin yarıçapı cinsinden).
  static double orbit(double s) =>
      ui.lerpDouble(2.05, .18, math.pow(_spiral(s), 1.6).toDouble())!;

  static const _w0 = .55, _w1 = 16.0, _wPow = 2.2;

  /// Dönüş hızı (rad/sn): [orbiting]'den [spiral]'e sakin hızına çıkar,
  /// sonra patlamaya dek giderek artar.
  static double speed(double s) {
    if (s < orbiting) return 0;
    if (s < spiral) return _w0 * (s - orbiting) / (spiral - orbiting);
    return _w0 + (_w1 - _w0) * math.pow(_spiral(s), _wPow);
  }

  /// Yörüngede alınan toplam açı: [speed]'in integrali.
  static double angle(double s) {
    if (s < orbiting) return 0;
    const ramp = spiral - orbiting, d = bang - spiral;
    if (s < spiral) return _w0 * math.pow(s - orbiting, 2) / (2 * ramp);
    final u = _spiral(s);
    return _w0 * ramp / 2 +
        _w0 * d * u +
        (_w1 - _w0) * d * math.pow(u, _wPow + 1) / (_wPow + 1);
  }

  /// Evreler yaklaştıkça kürenin ışıkla dolması (0..1).
  static double glow(double s) =>
      s >= bang ? 0 : math.pow(_spiral(s), 1.8).toDouble();

  /// Halkaların dönüşüne eklenen açı: evrelerle birlikte hızlanırlar.
  static double spin(double s) => .35 * (angle(s) - angle(math.min(s, spiral)));

  /// Ana ekran yazılarının görünürlüğü.
  static double labels(double s) =>
      1 - _smooth(s, 0, lift + .2) + _smooth(s, landed - .2, total);

  static double _spiral(double s) =>
      ((s - spiral) / (bang - spiral)).clamp(0.0, 1.0);
}

double _smooth(double x, double a, double b) =>
    Curves.easeInOut.transform(((x - a) / (b - a)).clamp(0.0, 1.0));

/// Finalin ölçüleri: hepsi [FinaleOverlay]'in kendi koordinatlarında.
class FinaleLayout {
  const FinaleLayout({
    required this.size,
    required this.orb,
    required this.radius,
    required this.slots,
    required this.slotSize,
  });

  /// Katmanın (ekranın) boyutu; Taş bunun tam ortasında doğar.
  final Size size;

  /// Kürenin merkezi ve yarıçapı.
  final Offset orb;
  final double radius;

  /// Evrelerin izdeki ([OpusTrack]) yerleri ve oradaki boyutları.
  final List<Offset> slots;
  final double slotSize;

  /// Kürenin yerindeki Taş'ın kutusu ([Orrery] ile aynı).
  double get stoneSmall => radius * 1.9;
  double get stoneBig => math.min(size.width * .62, stoneSmall * 1.75);

  /// Merkezden ekranın en uzak köşesine.
  double get far => [
    Offset.zero,
    size.topRight(Offset.zero),
    size.bottomLeft(Offset.zero),
    size.bottomRight(Offset.zero),
  ].map((q) => (q - orb).distance).reduce(math.max);
}

/// Finali ekranın tamamına çizen katman. [animation] 0→1 bütün final.
class FinaleOverlay extends StatelessWidget {
  const FinaleOverlay({
    super.key,
    required this.animation,
    required this.layout,
    required this.stages,
    required this.stone,
  });

  final Animation<double> animation;
  final FinaleLayout layout;

  /// Dört evre, izdeki sırasıyla.
  final List<Item> stages;

  /// Taş'ın görseli.
  final Widget stone;

  /// Evrelerin yörüngedeki yerleri: soldakiler kürenin solunda (alt ve
  /// üst), sağdakiler sağında.
  static const _sides = [
    3 * math.pi / 4,
    5 * math.pi / 4,
    -math.pi / 4,
    math.pi / 4,
  ];

  /// Evre [i]'nin [s] anındaki yeri: izinden kalkıp kürenin yanından
  /// kavisle yükselir, yörüngedeki yerine oturur, sonra küreyle döner.
  Offset _stagePos(int i, double s) {
    final r = Finale.orbit(s) * layout.radius;
    final orbit =
        layout.orb + Offset.fromDirection(_sides[i] + Finale.angle(s), r);
    final k = _lift(i, s);
    if (k >= 1) return orbit;
    // Kürenin yanından geçen kavis: hiçbir evre kürenin önünden geçmez.
    final side = math.cos(_sides[i]).sign;
    final via = layout.orb + Offset(side * r * .95, r * 1.25);
    final e = Curves.easeInOutCubic.transform(k);
    return layout.slots[i] * ((1 - e) * (1 - e)) +
        via * (2 * (1 - e) * e) +
        orbit * (e * e);
  }

  /// Evreler sırayla kalkar, yerlerine birlikte varır.
  static double _lift(int i, double s) {
    final start = Finale.lift + .3 * i;
    return ((s - start) / (Finale.orbiting - start)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final s = animation.value * Finale.total;
        final shrink = _smooth(s, Finale.spiral, Finale.bang);
        final fade = 1 - _smooth(s, Finale.bang - .25, Finale.bang);
        final d = layout.slotSize * (1 - .45 * shrink);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (fade > 0) ...[
              Positioned.fill(
                child: CustomPaint(
                  painter: _TrailPainter(
                    s: s,
                    layout: layout,
                    colors: [for (final it in stages) opusColor(it.id)],
                    at: _stagePos,
                    lift: _lift,
                    width: d * .32,
                    alpha: fade,
                  ),
                ),
              ),
              for (final (i, it) in stages.indexed)
                Positioned(
                  left: _stagePos(i, s).dx - d / 2,
                  top: _stagePos(i, s).dy - d / 2,
                  width: d,
                  height: d,
                  child: Opacity(
                    opacity: fade,
                    child: FittedBox(
                      child: OpusSlot(item: it, size: layout.slotSize),
                    ),
                  ),
                ),
            ],
            if (s >= Finale.bang)
              Positioned.fill(
                child: CustomPaint(
                  painter: _BangPainter(s: s - Finale.bang, layout: layout),
                ),
              ),
            if (s >= Finale.born && s < Finale.landed) ..._stone(s),
          ],
        );
      },
    ),
  );

  /// Ortada doğan, dönen ve sonra kürenin yerine süzülen Taş.
  List<Widget> _stone(double s) {
    final appear = ((s - Finale.born) / 1.4).clamp(0.0, 1.0);
    final show = _smooth(s, Finale.born, Finale.born + .7);
    final m = _smooth(s, Finale.home, Finale.landed);
    final pos = Offset.lerp(layout.size.center(Offset.zero), layout.orb, m)!;
    final box =
        ui.lerpDouble(layout.stoneBig, layout.stoneSmall, m)! *
        (.25 + .75 * Curves.easeOutBack.transform(appear));
    return [
      Positioned.fill(
        child: CustomPaint(
          painter: _HaloPainter(
            s: s,
            at: pos,
            box: box,
            radius: layout.radius,
            settle: m,
            alpha: show,
          ),
        ),
      ),
      Positioned(
        left: pos.dx - box / 2,
        top: pos.dy - box / 2,
        width: box,
        height: box,
        child: Opacity(
          opacity: show,
          child: Transform.rotate(
            angle: 2 * math.pi * _turn(s),
            child: FittedBox(child: stone),
          ),
        ),
      ),
    ];
  }

  /// Taş'ın dönüşü (tur): doğduğunda sabit hızla döner, yerine dönerken
  /// yavaşlar ve tam bir turu bitirip yerindeki duruşuyla durur.
  static double _turn(double s) {
    const cruise = Finale.home - Finale.born,
        brake = Finale.landed - Finale.home;
    const all = cruise + brake / 2;
    if (s <= Finale.home) return (s - Finale.born) / all;
    final u = ((s - Finale.home) / brake).clamp(0.0, 1.0);
    return (cruise + brake * (u - u * u / 2)) / all;
  }
}

/// Evrelerin arkasında, hızlandıkça uzayan renkli kuyruklar.
class _TrailPainter extends CustomPainter {
  _TrailPainter({
    required this.s,
    required this.layout,
    required this.colors,
    required this.at,
    required this.lift,
    required this.width,
    required this.alpha,
  });

  final double s, width, alpha;
  final FinaleLayout layout;
  final List<Color> colors;
  final Offset Function(int i, double s) at;
  final double Function(int i, double s) lift;

  @override
  void paint(Canvas canvas, Size size) {
    final w = Finale.speed(s);
    if (w <= 0) return;
    // Kuyruk, aynı yoldan biraz önceki anlara bakarak çizilir.
    final span = math.min(.16 + w * .02, 2.4 / w);
    const n = 14;
    for (final (i, color) in colors.indexed) {
      final k = lift(i, s);
      if (k <= 0) continue;
      final pts = [for (var j = 0; j <= n; j++) at(i, s - span * (1 - j / n))];
      for (var j = 0; j < n; j++) {
        final f = (j + 1) / n;
        canvas.drawLine(
          pts[j],
          pts[j + 1],
          Paint()
            ..strokeWidth = width * (.35 + .65 * f)
            ..strokeCap = StrokeCap.round
            ..color = color.withValues(alpha: .55 * f * f * k * alpha)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * .35),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TrailPainter old) => old.s != s;
}

/// Büyük patlama: küreden bütün ekrana yayılan ışık, şok halkaları ve
/// dört evrenin renklerinde dışarı savrulan kıvılcımlar. [s] patlamadan
/// beri geçen süre.
class _BangPainter extends CustomPainter {
  _BangPainter({required this.s, required this.layout});
  final double s;
  final FinaleLayout layout;

  /// (açı, hız, boyut, renk)
  static final _sparks = () {
    final rnd = math.Random(5);
    final palette = [
      for (final id in const ['nigredo', 'albedo', 'citrinitas', 'rubedo'])
        opusColor(id),
      AppColors.gold2,
      Colors.white,
    ];
    return [
      for (var i = 0; i < 160; i++)
        (
          rnd.nextDouble() * 2 * math.pi,
          .2 + .8 * math.pow(rnd.nextDouble(), .7),
          1 + rnd.nextDouble() * 2.6,
          palette[rnd.nextInt(palette.length)],
        ),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final c = layout.orb, r = layout.radius, far = layout.far;

    // Patlamanın ardında, ışık çekilirken yavaşça sönen sıcak bulut.
    final cloud = _smooth(s, .3, 1.2) * (1 - _smooth(s, 1.5, 5));
    if (cloud > 0) {
      canvas.drawCircle(
        c,
        far * .8,
        Paint()
          ..shader = ui.Gradient.radial(
            c,
            far * .8,
            [
              AppColors.gold2.withValues(alpha: .35 * cloud),
              const Color(0xFFB04AE0).withValues(alpha: .18 * cloud),
              const Color(0x00B04AE0),
            ],
            const [0, .4, 1],
          ),
      );
    }

    // Kıvılcımlar: önce hızla savrulur, sonra yavaşlayıp söner.
    final e = Curves.easeOutCubic.transform((s / 3.6).clamp(0.0, 1.0));
    final prev = Curves.easeOutCubic.transform(
      ((s - .12) / 3.6).clamp(0.0, 1.0),
    );
    final fade = 1 - _smooth(s, 1.6, 4);
    if (fade > 0) {
      for (final (a, v, sz, color) in _sparks) {
        final dir = Offset(math.cos(a), math.sin(a));
        final p = c + dir * (r * .2 + far * v * e);
        final q = c + dir * (r * .2 + far * v * prev);
        canvas.drawLine(
          q,
          p,
          Paint()
            ..strokeWidth = sz
            ..strokeCap = StrokeCap.round
            ..color = color.withValues(alpha: .45 * fade),
        );
        canvas.drawCircle(
          p,
          sz * 2.4,
          Paint()
            ..color = color.withValues(alpha: .35 * fade)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, sz * 1.6),
        );
        canvas.drawCircle(
          p,
          sz,
          Paint()..color = color.withValues(alpha: fade),
        );
      }
    }

    // Şok halkaları.
    for (var k = 0; k < 2; k++) {
      final w = ((s - .25 - .35 * k) / 1.9).clamp(0.0, 1.0);
      if (w <= 0 || w >= 1) continue;
      canvas.drawCircle(
        c,
        r + (far * 1.25 - r) * Curves.easeOutCubic.transform(w),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .14 * (1 - w)
          ..color = (k == 0 ? Colors.white : AppColors.gold2).withValues(
            alpha: .8 * (1 - w),
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .05),
      );
    }

    // Küreden doğup ekranı kaplayan ışık; doruğunda her yer bembeyaz.
    final light = 1 - _smooth(s, .7, 2.2);
    if (light > 0) {
      final reach = ui.lerpDouble(
        r * .2,
        far * 1.3,
        Curves.easeOutCubic.transform((s / .5).clamp(0.0, 1.0)),
      )!;
      canvas.drawCircle(
        c,
        reach,
        Paint()
          ..shader = ui.Gradient.radial(
            c,
            reach,
            [
              Colors.white.withValues(alpha: light),
              const Color(0xFFFFFBE8).withValues(alpha: light),
              const Color(0xFFFFF1C0).withValues(alpha: .9 * light),
              AppColors.gold2.withValues(alpha: 0),
            ],
            const [0, .4, .75, 1],
          ),
      );
      final fill = light * _smooth(s, .05, .3);
      if (fill > 0) {
        canvas.drawRect(
          Offset.zero & size,
          Paint()..color = const Color(0xFFFFF8E1).withValues(alpha: fill),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BangPainter old) => old.s != s;
}

/// Taş'ın arkasındaki ışık: doğarken altın bir halka saçar, ortada kızıl
/// ve altın parlar; yerine indiğinde kürenin yerindeki Taş'ın ışıltısına
/// ([Orrery]) dönüşür.
class _HaloPainter extends CustomPainter {
  _HaloPainter({
    required this.s,
    required this.at,
    required this.box,
    required this.radius,
    required this.settle,
    required this.alpha,
  });

  final double s, box, radius, settle, alpha;
  final Offset at;

  @override
  void paint(Canvas canvas, Size size) {
    final pulse = .5 + .5 * math.sin(2 * math.pi * s / 4);
    final gold = (1 - settle) * alpha;
    if (gold > 0) {
      canvas.drawCircle(
        at,
        box * .85,
        Paint()
          ..color = AppColors.gold2.withValues(
            alpha: (.22 + .08 * pulse) * gold,
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, box * .4),
      );
    }
    canvas.drawCircle(
      at,
      ui.lerpDouble(box * .5, radius * .8, settle)!,
      Paint()
        ..color = const Color(0xFFFF4A3D).withValues(
          alpha: ui.lerpDouble(.45 + .1 * pulse, .36, settle)! * alpha,
        )
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          ui.lerpDouble(box * .28, radius * .4, settle)!,
        ),
    );
    // Doğuş anında Taş'tan art arda yayılan halkalar; sonrakiler biraz
    // daha uzağa gider.
    for (final (i, color) in _waves.indexed) {
      final w = ((s - Finale.born - .28 * i) / 1.6).clamp(0.0, 1.0);
      if (w <= 0 || w >= 1) continue;
      canvas.drawCircle(
        at,
        box * (.3 + (1.1 + .25 * i) * Curves.easeOutCubic.transform(w)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = box * (.05 - .006 * i) * (1 - w)
          ..color = color.withValues(alpha: .85 * (1 - w))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, box * .02),
      );
    }
  }

  /// Doğuş halkalarının renkleri, yayılış sırasıyla.
  static const _waves = [
    AppColors.gold2,
    Color(0xFFFF6A50),
    Color(0xFFFFF1C0),
    AppColors.gold2,
    Color(0xFFFF6A50),
  ];

  @override
  bool shouldRepaint(_HaloPainter old) => old.s != s || old.at != at;
}
