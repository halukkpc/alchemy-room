import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game_state.dart';
import '../main.dart' show fadeRoute;
import '../sfx.dart';
import '../theme.dart';
import '../widgets/ad_free_offer.dart';
import '../widgets/emoji_text.dart';
import '../widgets/orrery.dart';
import 'craft_screen.dart';
import 'discovery_screen.dart';
import 'encyclopedia_screen.dart';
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
          _PendingCelebrations(game: game),
          _SaveNotice(game: game),
          SafeArea(
            child: ListenableBuilder(
              listenable: game,
              builder: (context, _) => LayoutBuilder(
                builder: (context, box) => _fit(box, _content(context)),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  /// Ekranın sığdığı en kısa boy (320×568 telefonda büyük yazıyla denendi).
  static const _minHeight = 568.0;

  /// Daha kısa alanda (bölünmüş ekran) ekran bu boyda kurulur ve orantılı
  /// küçültülür; düğmeler kesilmez. Normal telefonlarda hiçbir şey değişmez.
  Widget _fit(BoxConstraints box, Widget content) {
    if (box.maxHeight >= _minHeight) return content;
    final scale = box.maxHeight / _minHeight;
    return FittedBox(
      child: SizedBox(
        width: box.maxWidth / scale,
        height: _minHeight,
        child: content,
      ),
    );
  }

  Widget _content(BuildContext context) {
    final n = game.found.length, total = game.book.total;
    final stone = game.book.goal!;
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
              ],
            ),
          ),
          const SizedBox(height: 16),
          _PrimaryButton(
            icon: Icons.play_arrow_rounded,
            label: game.t(game.started ? 'cont' : 'play'),
            onTap: () async {
              game.tap();
              await Navigator.push(context, fadeRoute(CraftScreen(game: game)));
              // Tezgâhtan ana ekrana dönüş doğal bir mola.
              if (context.mounted) _adBreak(context);
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _GhostButton(
                  icon: Icons.menu_book_rounded,
                  label: game.t('enc'),
                  onTap: () async {
                    game.tap();
                    await Navigator.push(
                      context,
                      fadeRoute(EncyclopediaScreen(game: game)),
                    );
                    if (context.mounted) _adBreak(context);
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
          _AdFreeLink(game: game),
          Text(
            game.appVersion.isEmpty ? '' : 'v${game.appVersion}',
            style: const TextStyle(color: AppColors.ink3, fontSize: 12),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// Geçiş reklamı gösterir; ardından sırası geldiyse "Reklamsız" önerir.
  Future<void> _adBreak(BuildContext context) async {
    if (!await game.adBreak() || !game.adFreeOfferDue || !context.mounted) {
      return;
    }
    game.markAdFreeOffered();
    await showAdFreeOffer(context, game);
  }
}

/// Ana ekranın altında küçük "Reklamları kaldır" bağlantısı; yalnızca satın
/// alınabilirken görünür. Yoksa yerini boşluk tutar.
class _AdFreeLink extends StatelessWidget {
  const _AdFreeLink({required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: game.store.price,
    builder: (context, _, _) => game.canBuyAdFree
        ? TextButton(
            key: const ValueKey('remove-ads'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.gold,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () {
              game.tap();
              showAdFreeOffer(context, game);
            },
            child: Text.rich(
              TextSpan(
                children: [
                  emojiSpan('✨'),
                  TextSpan(text: '  ${game.t('removeAds')}'),
                ],
              ),
            ),
          )
        : const SizedBox(height: 10),
  );
}

/// Birleştirme ekranından kutlaması gösterilmeden çıkıldıysa, ana ekran
/// yeniden göründüğünde bekleyen kutlamaları oynatır.
class _PendingCelebrations extends StatefulWidget {
  const _PendingCelebrations({required this.game});
  final GameState game;

  @override
  State<_PendingCelebrations> createState() => _PendingCelebrationsState();
}

class _PendingCelebrationsState extends State<_PendingCelebrations> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Üstteki ekran kapanınca (rota yeniden en üste gelince) tetiklenir.
    if (ModalRoute.isCurrentOf(context) != true) return;
    if (!widget.game.hasCelebrations) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showCelebrations(context, widget.game);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Kayıtla ilgili bir not varsa (kayıt daha yeni bir sürümden, bozuktu ve
/// kurtarıldı ya da okunamadı) açılışta bir kez gösterir.
class _SaveNotice extends StatefulWidget {
  const _SaveNotice({required this.game});
  final GameState game;

  @override
  State<_SaveNotice> createState() => _SaveNoticeState();
}

class _SaveNoticeState extends State<_SaveNotice> {
  @override
  void initState() {
    super.initState();
    final key = widget.game.saveNotice;
    if (key == null) return;
    widget.game.saveNotice = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final g = widget.game;
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(
            g.t(key).replaceAll('{n}', '${g.salvaged}'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.ink2),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(g.t('hintClose')),
            ),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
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
      padding: const EdgeInsets.symmetric(horizontal: 12),
      // Uzun çeviri dar ekranda büyük yazıyla sığmazsa orantılı küçülür.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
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
