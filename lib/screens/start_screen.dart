import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../game_state.dart';
import '../ranks.dart';
import '../main.dart' show celebrationRoute, fadeRoute;
import '../sfx.dart';
import '../theme.dart';
import '../widgets/emoji_text.dart';
import '../widgets/orrery.dart';
import 'craft_screen.dart';
import 'encyclopedia_screen.dart';
import 'rank_screen.dart';
import 'settings_screen.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key, required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(child: CustomPaint(painter: _StarField())),
          SafeArea(
            child: ListenableBuilder(
              listenable: game,
              builder: (context, _) => _content(context),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _content(BuildContext context) {
    final n = game.found.length, total = game.book.total;
    final stone = game.book.opus.last;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: LayoutBuilder(
                    builder: (context, box) => Orrery(
                      radius: math.min(
                        math.min(
                          box.maxWidth * .225,
                          box.maxHeight / Orrery.span,
                        ),
                        100,
                      ),
                      animate: !game.reduceMotion,
                      level: game.opusLevel,
                      seen: game.opusShown,
                      stone: ItemGlyph(
                        emoji: stone.emoji,
                        icon: stone.icon,
                        size: 100,
                      ),
                      onStep: (level) {
                        // Taş'ın kutlaması keşif ekranında yapıldı.
                        if (level > 4) return;
                        game.sfx(Sfx.discover);
                        game.buzz(Haptic.soft);
                      },
                      onRevealed: game.markOpusShown,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _Title(game.t('title')),
                const SizedBox(height: 10),
                Text(
                  game.t('tag'),
                  textAlign: TextAlign.center,
                  style: serif.copyWith(
                    fontSize: 14,
                    letterSpacing: 1.4,
                    color: const Color(0xFFE6CB8E),
                    shadows: const [
                      Shadow(
                        color: Color(0x99000000),
                        offset: Offset(0, 1),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                _Progress(found: n, total: total, label: game.t('disc')),
                const SizedBox(height: 14),
                _RankLine(game: game),
                if (kDebugMode) ...[
                  const SizedBox(height: 10),
                  _RankPreviewButton(game: game),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          _PrimaryButton(
            icon: Icons.play_arrow_rounded,
            label: game.t(game.started ? 'cont' : 'play'),
            onTap: () {
              game.tap();
              Navigator.push(context, fadeRoute(CraftScreen(game: game)));
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _GhostButton(
                  icon: Icons.menu_book_rounded,
                  label: game.t('enc'),
                  onTap: () {
                    game.tap();
                    Navigator.push(
                      context,
                      fadeRoute(EncyclopediaScreen(game: game)),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _GhostButton(
                  icon: Icons.settings_rounded,
                  label: game.t('settings'),
                  onTap: () {
                    game.tap();
                    Navigator.push(
                      context,
                      fadeRoute(SettingsScreen(game: game)),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'v${game.book.version}',
            style: const TextStyle(color: AppColors.ink3, fontSize: 12),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// Altın gradyanlı serif başlık; her kelimenin ilk harfi daha büyük.
class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    const big = 50.0;
    final lines = text.split('\n');
    Widget title(TextStyle style) => Text.rich(
      TextSpan(
        children: [
          for (final (i, line) in lines.indexed) ...[
            if (i > 0) const TextSpan(text: '\n'),
            for (final (j, word) in line.split(' ').indexed) ...[
              if (j > 0) const TextSpan(text: ' '),
              // Çift ya da sondaki boşluk boş kelime verir.
              if (word.isNotEmpty) ...[
                TextSpan(
                  text: word.substring(0, 1),
                  style: const TextStyle(fontSize: big),
                ),
                TextSpan(text: word.substring(1)),
              ],
            ],
          ],
        ],
      ),
      textAlign: TextAlign.center,
      style: serif
          .copyWith(fontSize: big * .82, height: 1.08, letterSpacing: 2)
          .merge(style),
    );

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Stack(
        children: [
          // Gölge ayrı katmanda: ShaderMask gölgeyi de altına boyardı.
          ExcludeSemantics(
            child: title(
              const TextStyle(
                color: Colors.transparent,
                shadows: [
                  Shadow(
                    color: Color(0xE6160A30),
                    offset: Offset(0, 3),
                    blurRadius: 4,
                  ),
                  Shadow(color: Color(0x55F2C14E), blurRadius: 26),
                ],
              ),
            ),
          ),
          ShaderMask(
            // Her satır kendi üst→alt gradyanını alır.
            shaderCallback: (b) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment(0, -1 + 2 / lines.length),
              tileMode: TileMode.repeated,
              colors: const [
                Color(0xFFFFF5CF),
                Color(0xFFF6D27A),
                Color(0xFFDDA43F),
                Color(0xFFF8D88E),
              ],
              stops: const [.2, .5, .78, 1],
            ).createShader(b),
            child: title(const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

/// "81 / 379" ve altın ilerleme çubuğu.
class _Progress extends StatelessWidget {
  const _Progress({
    required this.found,
    required this.total,
    required this.label,
  });
  final int found, total;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label $found / $total',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0B0622).withValues(alpha: .55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .09)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .25),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$found',
                  style: serif.copyWith(
                    fontSize: 28,
                    color: const Color(0xFFF7D584),
                  ),
                ),
                TextSpan(
                  text: ' / $total',
                  style: serif.copyWith(
                    fontSize: 18,
                    color: const Color(0xFFF7D584).withValues(alpha: .8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(child: _Gauge(value: total == 0 ? 0 : found / total)),
        ],
      ),
    ),
  );
}

/// Şu anki rütbe ve sonrakine ne kaldığı.
class _RankLine extends StatelessWidget {
  const _RankLine({required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) {
    final r = game.rank, rank = ranks[r];
    final name = game.t('rank.${rank.id}');
    final String next;
    if (r + 1 >= ranks.length) {
      next = game.t('rankMax');
    } else {
      final nextName = game.t('rank.${ranks[r + 1].id}');
      final left = game.toNextRank;
      next = left == null
          ? game.t('rankNextStone').replaceAll('{r}', nextName)
          : game
                .t('rankNext')
                .replaceAll('{r}', nextName)
                .replaceAll('{n}', '$left');
    }
    return Semantics(
      label: '$name. $next',
      excludeSemantics: true,
      child: Column(
        children: [
          Text.rich(
            TextSpan(
              children: [
                emojiSpan(rank.emoji),
                TextSpan(text: '  $name'),
              ],
            ),
            style: serif.copyWith(fontSize: 18, color: AppColors.gold2),
          ),
          const SizedBox(height: 4),
          Text(
            next,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.ink3, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// Yalnızca debug derlemesinde: her dokunuşta bir sonraki rütbenin
/// kutlamasını gösterir, sekizinciden sonra başa döner. Oyuncunun
/// ilerlemesine ve kayıtlı rütbesine dokunmaz.
class _RankPreviewButton extends StatefulWidget {
  const _RankPreviewButton({required this.game});
  final GameState game;

  @override
  State<_RankPreviewButton> createState() => _RankPreviewButtonState();
}

class _RankPreviewButtonState extends State<_RankPreviewButton> {
  /// Sıradaki gösterilecek rütbe; şimdiki rütbenin bir üstünden başlar.
  late int _next = (widget.game.rank + 1) % ranks.length;

  void _show() {
    final r = _next;
    setState(() => _next = (r + 1) % ranks.length);
    widget.game.sfx(Sfx.rank);
    Navigator.push(
      context,
      celebrationRoute(RankScreen(game: widget.game, rank: r)),
    );
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: const ValueKey('rank-preview'),
    onTap: _show,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.gold.withValues(alpha: .5)),
        color: AppColors.gold.withValues(alpha: .08),
      ),
      // Geliştirici aracı: çevrilmez.
      child: Text(
        'Rütbe kutlaması: ${widget.game.t('rank.${ranks[_next].id}')}',
        style: const TextStyle(
          color: AppColors.gold2,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

class _Gauge extends StatelessWidget {
  const _Gauge({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) => Container(
    height: 16,
    padding: const EdgeInsets.all(2.5),
    alignment: Alignment.centerLeft,
    decoration: BoxDecoration(
      color: const Color(0xFF07031A).withValues(alpha: .7),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: AppColors.gold.withValues(alpha: .45)),
    ),
    child: AnimatedFractionallySizedBox(
      duration: const Duration(milliseconds: 500),
      widthFactor: value.clamp(0.0, 1.0),
      heightFactor: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF3C2), AppColors.gold, AppColors.goldDark],
            stops: [0, .55, 1],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.gold.withValues(alpha: .5),
              blurRadius: 8,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Ana ekrana özel yıldız tozu: sabit noktalar, renkli ışık lekeleri ve
/// birkaç dört köşeli parıltı.
class _StarField extends CustomPainter {
  const _StarField();

  static final _dust = () {
    final rnd = math.Random(11);
    return [
      for (var i = 0; i < 70; i++)
        (
          rnd.nextDouble(),
          rnd.nextDouble(),
          .5 + rnd.nextDouble() * 1.1,
          .2 + rnd.nextDouble() * .5,
        ),
    ];
  }();

  static const _glows = [
    (.13, .05, 3.5, Color(0xFF9FB4FF)),
    (.62, .08, 2.5, Color(0xFFFFB98A)),
    (.23, .2, 3.0, Color(0xFFFFB98A)),
    (.88, .25, 3.0, Color(0xFFB48CFF)),
    (.07, .55, 4.0, Color(0xFF9FB4FF)),
    (.91, .7, 3.5, Color(0xFF9FB4FF)),
    (.18, .76, 3.0, Color(0xFFB48CFF)),
    (.86, .9, 4.0, Color(0xFFB48CFF)),
    (.4, .95, 2.5, Color(0xFFFFB98A)),
  ];

  static const _sparkles = [
    (.86, .1, 7.0),
    (.17, .48, 5.5),
    (.94, .6, 4.0),
    (.06, .24, 4.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(double x, double y) => Offset(size.width * x, size.height * y);
    for (final (x, y, r, a) in _dust) {
      canvas.drawCircle(
        at(x, y),
        r,
        Paint()..color = Colors.white.withValues(alpha: a),
      );
    }
    for (final (x, y, r, color) in _glows) {
      canvas.drawCircle(
        at(x, y),
        r * 2.2,
        Paint()
          ..color = color.withValues(alpha: .35)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.4),
      );
      canvas.drawCircle(
        at(x, y),
        r * .6,
        Paint()..color = color.withValues(alpha: .85),
      );
    }
    for (final (x, y, s) in _sparkles) {
      final p = at(x, y);
      canvas.drawCircle(
        p,
        s * .8,
        Paint()
          ..color = const Color(0xFFCFE0FF).withValues(alpha: .35)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .6),
      );
      canvas.drawPath(
        Path()
          ..moveTo(p.dx, p.dy - s)
          ..quadraticBezierTo(p.dx, p.dy, p.dx + s, p.dy)
          ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + s)
          ..quadraticBezierTo(p.dx, p.dy, p.dx - s, p.dy)
          ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - s)
          ..close(),
        Paint()..color = const Color(0xFFEAF1FF).withValues(alpha: .9),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.gold2, AppColors.gold],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: .28),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 26, color: const Color(0xFF2B1A00)),
          const SizedBox(width: 8),
          Text(
            label,
            style: serif.copyWith(
              color: const Color(0xFF2B1A00),
              fontSize: 19,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    ),
  );
}

class _GhostButton extends StatelessWidget {
  const _GhostButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 56,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      // Yan yana iki düğmede dar ekranlarda uzun etiket küçülerek sığar.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppColors.ink),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}
