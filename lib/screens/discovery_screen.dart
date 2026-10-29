import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game_state.dart';
import '../main.dart' show celebrationRoute;
import '../models.dart';
import '../sfx.dart';
import '../theme.dart';
import '../widgets/emoji_text.dart';
import '../widgets/medallion.dart';
import '../widgets/opus.dart';
import 'encyclopedia_screen.dart';

/// Sıradaki kutlamaları ([GameState.celebrate]) birer birer keşif ekranıyla
/// gösterir.
/// Büyük Eser öğeleri kendi kutlamalarını (ve Taş oyunun finalini) burada
/// alır. Gösterim sürerken yapılan çağrı bir şey yapmaz; yeni gelenler aynı
/// döngüde sıraya girer.
Future<void> showCelebrations(BuildContext context, GameState game) async {
  if (game.celebrating) return;
  game.celebrating = true;
  try {
    while (context.mounted && game.hasCelebrations) {
      final c = game.nextCelebration()!;
      game.sfx(c.item.opus ? Sfx.win : Sfx.discover);
      game.buzz(Haptic.hard);
      await Navigator.of(context).push(
        celebrationRoute(
          DiscoveryScreen(
            game: game,
            item: c.item,
            from: c.from,
            byTime: c.byTime,
          ),
        ),
      );
    }
  } finally {
    game.celebrating = false;
  }
}

/// Yeni öğe keşfedilince açılan tam ekran kutlama. Büyük Eser öğelerinde
/// evrenin rengine bürünür, kıvılcım saçar ve beş durağı gösterir.
class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({
    super.key,
    required this.game,
    required this.item,
    this.from,
    this.byTime = false,
  });

  final GameState game;
  final Item item;
  final (Item, Item)? from;
  final bool byTime;

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen>
    with TickerProviderStateMixin {
  late final _rays = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  late final _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();
  late final _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  // Her build'de yeniden kurulursa _enter'a dinleyici birikir.
  late final _pop = _curve(Curves.elasticOut, 0, .75);
  late final _fade = _curve(Curves.easeOut, .3, .8);
  late final _tapHint = _curve(Curves.easeIn, .6, 1);

  CurvedAnimation _curve(Curve c, double from, double to) => CurvedAnimation(
    parent: _enter,
    curve: Interval(from, to, curve: c),
  );

  @override
  void initState() {
    super.initState();
    // Animasyonlar azaltılmışsa ışınlar durur; boşuna kare çizilmesin.
    if (!widget.game.reduceMotion) _rays.repeat();
    if (widget.item.opus && !widget.game.reduceMotion) _burst.forward();
  }

  @override
  void dispose() {
    _pop.dispose();
    _fade.dispose();
    _tapHint.dispose();
    _rays.dispose();
    _enter.dispose();
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.game, it = widget.item;
    final opus = it.opus;
    final accent = opus ? opusColor(it.id) : AppColors.gold;
    final header = !opus
        ? g.t(widget.byTime ? 'discAuto' : 'discTitle')
        : it.goal
        ? g.t('opusDone')
        : g.t('opusStage', {'n': g.book.opus.indexOf(it) + 1});
    // Taş bütün evrelerin rengini taşır; bir evre kendi renginin tonlarını.
    final sparks = it.goal
        ? [for (final s in g.book.opus) opusColor(s.id), AppColors.gold2]
        : [accent, Color.lerp(accent, Colors.white, .5)!, AppColors.gold2];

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
                    (opus
                            ? Color.lerp(AppColors.bg1, accent, .28)!
                            : const Color(0xFF3A2380))
                        .withValues(alpha: .97),
                    AppColors.bg0.withValues(alpha: .98),
                  ],
                ),
              ),
            ),
            // Işınlar her karede döner: kendi katmanında boyanır, madalyon ve
            // gölgesi her karede yeniden boyanmaz; widget de yeniden kurulmaz.
            IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: _RayPainter(_rays, accent)),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, box) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    children: [
                      const Spacer(flex: 3),
                      // Küçük ekranda, uzun adda ya da büyük yazıda içerik
                      // sığmazsa orantılı küçülür; alttaki yönerge yerinde
                      // kalır.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: math.max(0, box.maxHeight - 72),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: math.max(0, box.maxWidth - 56),
                            child: _body(context, header, accent, sparks),
                          ),
                        ),
                      ),
                      const Spacer(flex: 4),
                      FadeTransition(
                        opacity: _tapHint,
                        // Tek satır: alta ayrılan yer (72) iki satıra yetmez.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            g.t('discTap'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.ink3,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Başlık, madalyon, ad, tarif ve ansiklopedi bağlantısı.
  Widget _body(
    BuildContext context,
    String header,
    Color accent,
    List<Color> sparks,
  ) {
    final g = widget.game, it = widget.item, opus = it.opus;
    final still = g.reduceMotion;
    final pop = _pop, fade = _fade;
    final size = opus ? 168.0 : 190.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FadeTransition(
          opacity: fade,
          child: Text(
            header,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: opus ? accent : AppColors.gold2,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 26),
        CustomPaint(
          painter: opus ? OpusBurst(progress: _burst, colors: sparks) : null,
          child: ScaleTransition(
            scale: still ? const AlwaysStoppedAnimation(1.0) : pop,
            child: Container(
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
                  color: accent.withValues(alpha: .8),
                  width: opus ? 3 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: .55),
                    blurRadius: 70,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: ItemGlyph(
                emoji: it.emoji,
                icon: it.icon,
                size: size * .5,
                maxWidth: size * .79,
              ),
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
                  color: accent,
                  letterSpacing: 1.5,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                g.t(opus ? 'opus.${it.id}' : 'layer.${it.layer}'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.ink2,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  fontStyle: opus ? FontStyle.italic : null,
                  height: 1.35,
                ),
              ),
              if (widget.from case (final a, final b)) ...[
                SizedBox(height: opus ? 18 : 22),
                _Recipe(a: a, b: b, result: it),
              ],
              if (opus) ...[
                const SizedBox(height: 20),
                OpusTrack(game: g, current: it.id, size: 38),
              ],
              const SizedBox(height: 22),
              Text(
                '${g.found.length} / ${g.book.total}',
                style: serif.copyWith(fontSize: 18, color: AppColors.gold2),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => openEntry(context, g, it),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        emojiSpan('📖'),
                        TextSpan(text: ' ${g.t('encRead')}'),
                      ],
                    ),
                    style: const TextStyle(
                      color: AppColors.gold2,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.gold2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
    // Dar ekranda büyük yazıyla sığmazsa orantılı küçülür.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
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
      ),
    );
  }
}

class _RayPainter extends CustomPainter {
  _RayPainter(this.turn, this.color) : super(repaint: turn);
  final Animation<double> turn;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * .375);
    final r = size.longestSide;
    const n = 14;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: .28), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: c, radius: r * .6));
    for (var i = 0; i < n; i++) {
      final a = turn.value * 2 * math.pi + i * 2 * math.pi / n;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + math.cos(a - .07) * r, c.dy + math.sin(a - .07) * r)
        ..lineTo(c.dx + math.cos(a + .07) * r, c.dy + math.sin(a + .07) * r)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_RayPainter old) => old.turn != turn || old.color != color;
}
