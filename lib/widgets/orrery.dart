import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'finale.dart';
import 'opus.dart' show opusColor;

/// Ana ekranın merkezi: altın cam küre içinde iksir şişesi. Büyük Eser'in
/// her evresi kürenin etrafına dönen bir halka ekler. Dört evre tamamlanınca
/// final ([Finale]) oynar: küre ışıkla dolup patlar ve Taş doğar. Ondan sonra
/// küre de halkalar da yoktur: yerinde yalnızca Taş kalır.
///
/// Sahne kürenin yarıçapı [radius] ile ölçeklenir; kutu [span]·R karedir.
/// Arkadaki mor ışıma ve sembol çemberi kutunun dışına taşar.
class Orrery extends StatefulWidget {
  const Orrery({
    super.key,
    required this.radius,
    this.animate = true,
    this.level = 0,
    this.seen = 0,
    this.stone,
    this.finale,
    this.onStep,
    this.onRevealed,
  });

  /// Kutunun kenarı, kürenin yarıçapının kaç katı.
  static const span = 3.5;

  final double radius;

  /// Kapalıyken ("Animasyonları azalt") sahne tasarımdaki duruşunda durur
  /// ve yeni adımlar animasyonsuz gelir.
  final bool animate;

  /// Büyük Eser ilerlemesi: 0-4 halka sayısı, 5 = dört halka ve Taş.
  final int level;

  /// Daha önce gösterilmiş adım. Üstündekiler, ekran göründüğünde sırayla
  /// açılış animasyonuyla gelir.
  final int seen;

  /// Taş bulununca kürenin yerini alan görsel.
  final Widget? stone;

  /// Final sürerken ilerlemesi (0..1, bkz. [Finale]): küre ışıkla dolar,
  /// halkalar hızlanır, patlamada ikisi de yok olur.
  final Animation<double>? finale;

  /// Açılışta her adım başlarken (ses ve titreşim için).
  final ValueChanged<int>? onStep;

  /// Açılış bitti; bu adım artık görülmüş sayılır.
  final ValueChanged<int>? onRevealed;

  @override
  State<Orrery> createState() => _OrreryState();
}

/// Tüm hareketler tek saatten türer. Periyotlar bu süreyi tam böler,
/// böylece saat başa sardığında hiçbir şey sıçramaz.
const _loop = 120.0;

/// Açılış planı: [from]'a kadar olan adımlar hazır, ([from], [to]] arası
/// sırayla açılır. Süreler saniye.
class _Plan {
  const _Plan(this.from, this.to);
  final int from, to;

  /// Taş'ın adımı yalnızca süzülmesinin yavaşça başlaması; doğuşu finalde.
  static const _lead = .7, _ring = 1.5, _settle = 2.0;
  static double _len(int level) => level == 5 ? _settle : _ring;

  double start(int level) {
    var s = _lead;
    for (var l = from + 1; l < level; l++) {
      s += _len(l);
    }
    return s;
  }

  double get total => start(to + 1);

  /// [level] adımının [sec] anındaki ilerlemesi (0..1).
  double progress(int level, double sec) {
    if (level <= from) return 1;
    if (level > to) return 0;
    return ((sec - start(level)) / _len(level)).clamp(0.0, 1.0);
  }
}

double _smooth(double x, double a, double b) =>
    Curves.easeInOut.transform(((x - a) / (b - a)).clamp(0.0, 1.0));

/// Çizicilerin ve Taş'ın ortak okuduğu an: saat, açılış ve final.
class _Scene {
  _Scene(this.clock, this.reveal, this.plan, this.finale);
  final AnimationController clock, reveal;
  final _Plan plan;
  final Animation<double>? finale;

  late final listenable = Listenable.merge([clock, reveal, finale]);
  double get t => clock.value * _loop;
  double progress(int level) => plan.progress(level, reveal.value * plan.total);

  double get _s => (finale?.value ?? 0) * Finale.total;
  double get glow => finale == null ? 0 : Finale.glow(_s);
  double get spin => finale == null ? 0 : Finale.spin(_s);
  bool get gone => finale != null && Finale.gone(_s);
}

class _OrreryState extends State<Orrery> with TickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: Duration(seconds: _loop.toInt()),
  );
  late final _reveal = AnimationController(vsync: this)..addListener(_onTick);
  late var _plan = _Plan(
    math.min(widget.seen, widget.level),
    math.min(widget.seen, widget.level),
  );
  int _fired = 0;
  bool _current = true;

  @override
  void initState() {
    super.initState();
    if (widget.animate) _clock.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Üstte başka ekran varken (ör. keşif yapılırken) açılış beklesin.
    _current = ModalRoute.isCurrentOf(context) ?? true;
    _sync();
  }

  @override
  void didUpdateWidget(Orrery old) {
    super.didUpdateWidget(old);
    if (widget.animate != old.animate) {
      if (widget.animate) {
        _clock.repeat();
      } else {
        _clock.value = 0; // durdurur ve tasarımdaki duruşa döner
      }
    }
    _sync();
  }

  /// [Orrery.level]'ı çizime yansıtır: geri gittiyse (sıfırlama) ya da
  /// animasyon kapalıysa hemen, ilerlediyse ekran göründüğünde açılışla.
  void _sync() {
    final level = widget.level;
    if (_reveal.isAnimating || level == _plan.to) return;
    if (level < _plan.to || !widget.animate) {
      _plan = _Plan(level, level);
      if (level > widget.seen) widget.onRevealed?.call(level);
      return;
    }
    if (!_current) return;
    // Taş'tan önceki halkalar artık çizilmez; açılışları oynatılmaz.
    _plan = _Plan(level >= 5 ? math.max(_plan.to, 4) : _plan.to, level);
    _fired = _plan.from;
    _reveal.duration = Duration(milliseconds: (_plan.total * 1000).round());
    _reveal.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      setState(() => _plan = _Plan(_plan.to, _plan.to));
      widget.onRevealed?.call(_plan.to);
    });
  }

  void _onTick() {
    final sec = _reveal.value * _plan.total;
    while (_fired < _plan.to && sec >= _plan.start(_fired + 1)) {
      _fired++;
      widget.onStep?.call(_fired);
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final side = widget.radius * Orrery.span;
    final scene = _Scene(_clock, _reveal, _plan, widget.finale);
    final stone = widget.stone;
    return SizedBox.square(
      dimension: side,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _SigilPainter()),
            ),
          ),
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _OrreryPainter(scene, front: false)),
            ),
          ),
          if (stone != null && _plan.to >= 5)
            Positioned.fill(
              child: IgnorePointer(
                child: _Stone(
                  scene: scene,
                  radius: widget.radius,
                  child: stone,
                ),
              ),
            ),
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _OrreryPainter(scene, front: true)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kürenin yerinde hafifçe süzülen Taş. Finalden buraya döndüğünde durgun
/// gelir; süzülmesi yavaşça başlar.
class _Stone extends StatelessWidget {
  const _Stone({
    required this.scene,
    required this.radius,
    required this.child,
  });
  final _Scene scene;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: scene.listenable,
    builder: (context, child) {
      final settle = _smooth(scene.progress(5), 0, 1);
      final float = math.sin(2 * math.pi * scene.t / 6) * radius * .035;
      return Transform.translate(
        offset: Offset(0, float * settle),
        child: child,
      );
    },
    child: Center(
      child: SizedBox.square(
        dimension: radius * 1.9,
        child: FittedBox(child: child),
      ),
    ),
  );
}

// ───────────────────────────── Halkalar ─────────────────────────────

/// Eğik bir 3B çember. Ekrandaki açısı zamanla döndüğü için halka kürenin
/// etrafında dolanır; önden geçen yarısı kürenin üstüne, arkadaki yarısı
/// altına çizilir.
class _Ring {
  const _Ring({
    required this.radius,
    required this.tilt,
    required this.angle,
    required this.period,
    required this.glint,
    required this.glintColor,
  });

  /// Yarıçap (R cinsinden).
  final double radius;

  /// Eğim: 0 = tam karşıdan daire, π/2 = yandan bakınca çizgi.
  final double tilt;

  /// t = 0'da büyük eksenin ekrandaki açısı (rad).
  final double angle;

  /// Bir tam tur (sn); eksi = saat yönünün tersi.
  final double period;

  /// Halka üstünde kayan parıltının bir turu (sn).
  final double glint;

  /// Parıltının rengi: hale, kuyruk ve açık tonuyla çekirdek.
  final Color glintColor;

  /// [th] açısındaki nokta; sin(th) > 0 olan yarı izleyiciye yakındır,
  /// th = 0 ve π büyük eksenin uçlarıdır. [grow] 0'da halka kürenin
  /// yüzeyindedir, 1'de kendi yarıçapında (açılışta dışarı doğru büyür).
  /// [spin] finalde eklenen dönüş; halka kendi yönünde hızlanır.
  Offset at(
    Offset c,
    double r,
    double t,
    double th, {
    double grow = 1,
    double spin = 0,
  }) {
    final a = angle + 2 * math.pi * t / period + spin * period.sign;
    final rad = (1 + (radius - 1) * grow) * r;
    final x = rad * math.cos(th);
    final y = rad * math.sin(th) * math.cos(tilt);
    return c +
        Offset(
          x * math.cos(a) - y * math.sin(a),
          x * math.sin(a) + y * math.cos(a),
        );
  }
}

// Her halka bir evrenin; parıltısı o evrenin renginde. Parıltı, halkanın
// kendi dönüşüyle aynı işaretli olmalı; yoksa ışık halkanın tersine akar.
// Komşu halkalar zıt yönlere döner.
final _rings = [
  _Ring(
    radius: 1.16,
    tilt: .8,
    angle: .62,
    period: -24,
    glint: -8,
    glintColor: opusColor('nigredo'),
  ),
  _Ring(
    radius: 1.32,
    tilt: 1.18,
    angle: -.61,
    period: 20,
    glint: 6,
    glintColor: opusColor('albedo'),
  ),
  _Ring(
    radius: 1.48,
    tilt: .98,
    angle: 1.45,
    period: -30,
    glint: -10,
    glintColor: opusColor('citrinitas'),
  ),
  _Ring(
    radius: 1.64,
    tilt: 1.3,
    angle: -1.2,
    period: 40,
    glint: 12,
    glintColor: opusColor('rubedo'),
  ),
];

const _ringCore = Color(0xFFFFE6A0);
const _flaskTilt = .23;

class _OrreryPainter extends CustomPainter {
  _OrreryPainter(this.scene, {required this.front})
    : super(repaint: scene.listenable);
  final _Scene scene;

  /// Ön katman: halkaların önden geçen yarıları ve finalde küreyi dolduran
  /// ışık. Arka katman: arka yarılar, küre ve içindeki şişe.
  final bool front;

  @override
  void paint(Canvas canvas, Size size) {
    final t = scene.t;
    final c = size.center(Offset.zero), r = size.shortestSide / Orrery.span;
    // Taş doğduysa küre, halkalar ve şişe yoktur; yerinde Taş ve kızıl
    // ışıltısı kalır.
    if (scene.plan.to >= 5) {
      if (!front) _stoneGlow(canvas, c, r, t);
      return;
    }
    if (scene.gone) return;
    final spin = scene.spin;
    final rings = math.min(scene.plan.to, _rings.length);
    for (var i = 0; i < rings; i++) {
      final k = scene.progress(i + 1);
      if (k <= 0) continue;
      _ringHalf(canvas, c, r, t, _rings[i], k, spin, front: front);
      _glint(canvas, c, r, t, _rings[i], k, spin, front: front);
    }
    if (!front) {
      _sphere(canvas, c, r, t);
      _flask(canvas, c, r, t);
    } else if (scene.glow > 0) {
      _charge(canvas, c, r, scene.glow);
    }
  }

  void _ringHalf(
    Canvas canvas,
    Offset c,
    double r,
    double t,
    _Ring g,
    double k,
    double spin, {
    required bool front,
  }) {
    // Açılış: halka küreden dışarı doğru büyüyerek belirir ve bir an parlar.
    final grow = Curves.easeOutBack.transform(k);
    final alpha = _smooth(k, 0, .35);
    final from = front ? 0.0 : math.pi;
    final path = Path();
    for (var i = 0; i <= 48; i++) {
      final p = g.at(c, r, t, from + math.pi * i / 48, grow: grow, spin: spin);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    // İki yarı uçlarda aynı parlaklıkta buluşur; ön yarının ortası parlak,
    // arkadakinin ortası sönük kalır.
    final e0 = g.at(c, r, t, 0, grow: grow, spin: spin),
        e1 = g.at(c, r, t, math.pi, grow: grow, spin: spin);
    final mid = front ? 1.0 : .35;
    Shader shade(Color col, double k) => ui.Gradient.linear(
      e0,
      e1,
      [
        for (final a in [.6, mid, mid, .6]) col.withValues(alpha: a * k),
      ],
      const [0, .3, .7, 1],
    );
    final line = Paint()..style = PaintingStyle.stroke;
    if (front) {
      // Kürenin parlak kenarında da seçilsin diye ince koyu bir alt çizgi.
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .06
          ..color = const Color(0xFF3A2206).withValues(alpha: .25 * alpha),
      );
    }
    canvas.drawPath(
      path,
      line
        ..strokeWidth = r * .09
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .05)
        ..shader = shade(AppColors.gold, .45 * alpha),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .028
        ..strokeCap = StrokeCap.round
        ..shader = shade(_ringCore, alpha),
    );
    final flash = k < 1 ? math.sin(math.pi * _smooth(k, 0, .8)) : 0.0;
    if (flash > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .08
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .07)
          ..color = Color.lerp(
            g.glintColor,
            Colors.white,
            .4,
          )!.withValues(alpha: .85 * flash),
      );
    }
  }

  /// Halka üzerinde kuyruklu bir ışık; halkanın kendi ekseninde de döndüğünü gösterir.
  void _glint(
    Canvas canvas,
    Offset c,
    double r,
    double t,
    _Ring g,
    double k,
    double spin, {
    required bool front,
  }) {
    final show = _smooth(k, .5, 1);
    if (show <= 0) return;
    final head = 2 * math.pi * t / g.glint;
    if ((math.sin(head) > 0) != front) return;
    final depth = (.6 + .4 * math.sin(head)) * show;
    final tail = Path();
    for (var i = 0; i <= 12; i++) {
      final p = g.at(
        c,
        r,
        t,
        head - g.glint.sign * .5 * (1 - i / 12),
        spin: spin,
      );
      i == 0 ? tail.moveTo(p.dx, p.dy) : tail.lineTo(p.dx, p.dy);
    }
    final p = g.at(c, r, t, head, spin: spin);
    final end = g.at(c, r, t, head - g.glint.sign * .5, spin: spin);
    canvas.drawPath(
      tail,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .035
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.linear(end, p, [
          Colors.white.withValues(alpha: 0),
          g.glintColor.withValues(alpha: .9 * depth),
        ]),
    );
    canvas.drawCircle(
      p,
      r * .1,
      Paint()
        ..color = g.glintColor.withValues(alpha: .85 * depth)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .06),
    );
    canvas.drawCircle(
      p,
      r * .032,
      Paint()
        ..color = Color.lerp(
          g.glintColor,
          Colors.white,
          .45,
        )!.withValues(alpha: .95 * depth),
    );
  }

  // ─────────────────────────── Final ───────────────────────────

  /// Evreler yaklaştıkça küre içten ışıkla dolar; patlamadan hemen önce
  /// şişe bile görünmez, küre beyaz-altın bir ışık topudur. [k] 0→1.
  void _charge(Canvas canvas, Offset c, double r, double k) {
    canvas.drawCircle(
      c,
      r * (1.15 + .7 * k),
      Paint()
        ..color = AppColors.gold2.withValues(alpha: .55 * k)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * (.3 + .4 * k)),
    );
    canvas.drawCircle(
      c,
      r * 1.02,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          r * 1.02,
          [
            Colors.white.withValues(alpha: k),
            const Color(0xFFFFF1C0).withValues(alpha: .95 * k),
            AppColors.gold.withValues(alpha: .7 * k),
          ],
          const [0, .55, 1],
        ),
    );
  }

  /// Taş'ın arkasındaki kızıl ışıltı.
  void _stoneGlow(Canvas canvas, Offset c, double r, double t) {
    final pulse = .5 + .5 * math.sin(2 * math.pi * t / 4);
    canvas.drawCircle(
      c,
      r * .8,
      Paint()
        ..color = const Color(0xFFFF4A3D).withValues(alpha: .3 + .12 * pulse)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .4),
    );
  }

  // ─────────────────────────── Cam küre ───────────────────────────

  void _sphere(Canvas canvas, Offset c, double r, double t) {
    final pulse = .5 + .5 * math.sin(2 * math.pi * t / 5);
    canvas.drawCircle(
      c,
      r * 1.04,
      Paint()
        ..color = AppColors.gold.withValues(alpha: .26 + .14 * pulse)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .28),
    );
    // Ortası saydam, kenara doğru koyulaşan altın cam.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          r,
          const [
            Color(0x1FF7C95A),
            Color(0x33F5C04A),
            Color(0x85F2B843),
            Color(0xDBFFD055),
            Color(0xF2FFF1C0),
          ],
          const [0, .5, .78, .94, 1],
        ),
    );
    // Üst kenarda geniş cam yansıması, altta kenardan sızan sıcak ışık.
    final inner = r * .93;
    canvas.drawCircle(
      c,
      inner,
      Paint()
        ..shader = ui.Gradient.radial(
          c + Offset(0, r * .35),
          r * 1.3,
          const [
            Color(0x00FFFFFF),
            Color(0x00FFFFFF),
            Color(0x66FFFFFF),
            Color(0x7AFFFFFF),
          ],
          const [0, .72, .97, 1],
        ),
    );
    canvas.drawCircle(
      c,
      inner,
      Paint()
        ..shader = ui.Gradient.radial(
          c - Offset(0, r * .4),
          r * 1.35,
          const [Color(0x00FFE08A), Color(0x00FFE08A), Color(0x80FFE08A)],
          const [0, .74, 1],
        ),
    );
    // Parlak nokta.
    canvas.save();
    canvas.translate(c.dx - r * .46, c.dy - r * .56);
    canvas.rotate(-.75);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * .34, height: r * .14),
      Paint()
        ..color = Colors.white.withValues(alpha: .8)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .025),
    );
    canvas.restore();
    canvas.drawCircle(
      c + Offset(-r * .66, -r * .26),
      r * .028,
      Paint()..color = Colors.white.withValues(alpha: .55),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .022
        ..color = const Color(0xFFFFF1BE).withValues(alpha: .9),
    );
  }

  // ─────────────────────────── İksir şişesi ───────────────────────────

  /// Birim gövde yarıçapına göre şişe: yuvarlak gövde, omuz, kısa boyun.
  static final _glass = () {
    const w = .34, s = .52; // boyun ve omuz yarı genişliği
    final j = math.asin(s);
    final y = -math.cos(j); // omzun gövdeye değdiği yükseklik
    return Path()
      ..moveTo(w, -1.64)
      ..lineTo(w, -1.1)
      ..quadraticBezierTo(w, y - .08, s, y)
      ..arcTo(
        Rect.fromCircle(center: Offset.zero, radius: 1),
        -math.pi / 2 + j,
        2 * math.pi - 2 * j,
        false,
      )
      ..quadraticBezierTo(-w, y - .08, -w, -1.1)
      ..lineTo(-w, -1.64)
      ..close();
  }();

  void _flask(Canvas canvas, Offset c, double r, double t) {
    canvas.save();
    canvas.translate(c.dx - r * .02, c.dy + r * .3);
    canvas.rotate(_flaskTilt);
    canvas.scale(r * .48);

    canvas.drawPath(
      _glass,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(-.3, -.35),
          1.4,
          const [Color(0x47FFFFFF), Color(0x1FD8C6FF), Color(0x14FFFFFF)],
          const [0, .6, 1],
        ),
    );

    // Sıvı: yüzeyi hep yatay kalsın diye gövdeye kırpıp eğimi geri alıyoruz.
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: .93)),
    );
    canvas.rotate(-_flaskTilt);
    final ph = 2 * math.pi * t / 4;
    double surface(double x) => -.24 + .11 * math.sin(2 * x + ph);
    canvas.drawPath(
      _below(surface),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, -.35),
          const Offset(0, 1),
          const [Color(0xFFD99BFF), Color(0xFFA24CF6), Color(0xFF6420C2)],
          const [0, .45, 1],
        ),
    );
    canvas.drawPath(
      _below((x) => .26 + .12 * math.sin(2.6 * x - ph + 1)),
      Paint()..color = const Color(0xFF5A1CB4).withValues(alpha: .6),
    );
    canvas.drawPath(
      _curve((x) => .04 + .08 * math.sin(2.4 * x + ph + 2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .1
        ..color = const Color(0xFFE6C0FF).withValues(alpha: .35),
    );
    canvas.drawPath(
      _curve(surface),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .07
        ..color = const Color(0xFFF3DAFF).withValues(alpha: .85),
    );
    for (var i = 0; i < 3; i++) {
      final q = (t / 3 + i * .37) % 1;
      final x = -.38 + i * .36 + .04 * math.sin(q * 9 + i);
      final y = .82 - q;
      if (y < surface(x) + .06) continue;
      canvas.drawCircle(
        Offset(x, y),
        .045 + .015 * i,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .02
          ..color = Colors.white.withValues(alpha: .45),
      );
    }
    canvas.restore();

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .06
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: .7);
    canvas.drawPath(_glass, edge);
    Paint shine(double width, double alpha) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = Colors.white.withValues(alpha: alpha);
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: .78),
      2.5,
      .95,
      false,
      shine(.1, .6),
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: .8),
      -1.05,
      .35,
      false,
      shine(.06, .4),
    );
    canvas.drawLine(
      const Offset(-.2, -1.02),
      const Offset(-.2, -1.5),
      shine(.07, .45),
    );

    // Mantar tıpa, ağzın içinden çıkar.
    final cork = Path()
      ..moveTo(-.3, -1.62)
      ..lineTo(.3, -1.62)
      ..lineTo(.37, -2.06)
      ..lineTo(-.37, -2.06)
      ..close();
    canvas.drawPath(
      cork,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-.37, 0),
          const Offset(.37, 0),
          const [
            Color(0xFF8A5426),
            Color(0xFFD9A266),
            Color(0xFFECC38C),
            Color(0xFF9C6230),
          ],
          const [0, .35, .55, 1],
        ),
    );
    final top = Rect.fromCenter(
      center: const Offset(0, -2.06),
      width: .74,
      height: .18,
    );
    canvas.drawOval(top, Paint()..color = const Color(0xFFF0C995));
    canvas.drawOval(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .02
        ..color = const Color(0xFF8A5426).withValues(alpha: .5),
    );
    final pore = Paint()
      ..color = const Color(0xFF7A4520).withValues(alpha: .45);
    for (final o in const [
      Offset(-.12, -1.86),
      Offset(.15, -1.95),
      Offset(.04, -1.8),
    ]) {
      canvas.drawCircle(o, .025, pore);
    }
    final lip = RRect.fromLTRBR(
      -.44,
      -1.74,
      .44,
      -1.58,
      const Radius.circular(.08),
    );
    canvas.drawRRect(
      lip,
      Paint()..color = const Color(0xFFE9DEFF).withValues(alpha: .35),
    );
    canvas.drawRRect(lip, edge);
    canvas.restore();
  }

  static Path _curve(double Function(double x) y) {
    final p = Path()..moveTo(-1, y(-1));
    for (var i = 1; i <= 20; i++) {
      final x = -1 + i / 10;
      p.lineTo(x, y(x));
    }
    return p;
  }

  /// Eğrinin altında kalan bölge (sıvı katmanları için).
  static Path _below(double Function(double x) y) => _curve(y)
    ..lineTo(1, 1.2)
    ..lineTo(-1, 1.2)
    ..close();

  @override
  bool shouldRepaint(_OrreryPainter old) =>
      old.scene.plan != scene.plan ||
      old.scene.finale != scene.finale ||
      old.front != front;
}

// ───────────────────── Arkadaki ışıma ve semboller ─────────────────────

typedef _Sigil = void Function(Canvas canvas, Offset p, double s, Paint k);

/// (açı°, sembol): küreyi çevreleyen çemberdeki simya işaretleri.
const List<(double, _Sigil)> _sigils = [
  (-90, _fire),
  (-135, _sun),
  (-45, _venus),
  (180, _air),
  (0, _water),
  (135, _mercury),
  (45, _moon),
];

class _SigilPainter extends CustomPainter {
  const _SigilPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.shortestSide / Orrery.span;
    canvas.drawCircle(
      c,
      r * 2.6,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          r * 2.6,
          [
            const Color(0xFF9B5CF0).withValues(alpha: .38),
            const Color(0xFF6A35C0).withValues(alpha: .16),
            const Color(0x006A35C0),
          ],
          const [0, .45, 1],
        ),
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFCDB8FF).withValues(alpha: .12);
    canvas.drawCircle(c, r * 1.85, ring);
    canvas.drawCircle(c, r * 2.3, ring);
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, r * .016)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFFD9C8FF).withValues(alpha: .24);
    for (final (deg, draw) in _sigils) {
      draw(
        canvas,
        c + Offset.fromDirection(deg * math.pi / 180, r * 2.07),
        r * .11,
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

Path _triangle(Offset p, double s, {required bool up}) {
  final d = up ? 1 : -1;
  return Path()
    ..moveTo(p.dx, p.dy - .85 * s * d)
    ..lineTo(p.dx + .85 * s, p.dy + .6 * s * d)
    ..lineTo(p.dx - .85 * s, p.dy + .6 * s * d)
    ..close();
}

void _fire(Canvas c, Offset p, double s, Paint k) =>
    c.drawPath(_triangle(p, s, up: true), k);

void _water(Canvas c, Offset p, double s, Paint k) =>
    c.drawPath(_triangle(p, s, up: false), k);

void _air(Canvas c, Offset p, double s, Paint k) {
  c.drawPath(_triangle(p, s, up: true), k);
  c.drawLine(p + Offset(-s * .62, s * .05), p + Offset(s * .62, s * .05), k);
}

void _sun(Canvas c, Offset p, double s, Paint k) {
  c.drawCircle(p, s * .85, k);
  c.drawCircle(p, s * .14, Paint()..color = k.color);
}

void _moon(Canvas c, Offset p, double s, Paint k) {
  final top = p + Offset(-s * .29, -s * .8),
      bottom = p + Offset(-s * .29, s * .8);
  c.drawPath(
    Path()
      ..moveTo(top.dx, top.dy)
      ..arcToPoint(bottom, radius: Radius.circular(s * .85), largeArc: true)
      ..arcToPoint(top, radius: Radius.circular(s * .95), clockwise: false)
      ..close(),
    k,
  );
}

void _mercury(Canvas c, Offset p, double s, Paint k) {
  c.drawCircle(p + Offset(0, -s * .1), s * .38, k);
  c.drawArc(
    Rect.fromCircle(center: p + Offset(0, -s * .78), radius: s * .32),
    .15,
    math.pi - .3,
    false,
    k,
  );
  c.drawLine(p + Offset(0, s * .28), p + Offset(0, s * .98), k);
  c.drawLine(p + Offset(-s * .3, s * .66), p + Offset(s * .3, s * .66), k);
}

void _venus(Canvas c, Offset p, double s, Paint k) {
  c.drawCircle(p + Offset(0, -s * .3), s * .48, k);
  c.drawLine(p + Offset(0, s * .18), p + Offset(0, s * .98), k);
  c.drawLine(p + Offset(-s * .32, s * .6), p + Offset(s * .32, s * .6), k);
}
