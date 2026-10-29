import 'dart:async';

import 'package:flutter/material.dart';

import '../game_state.dart';
import '../models.dart';
import '../theme.dart';
import 'medallion.dart';

/// İpucu penceresi. "Çalışma alanına koy" seçilirse true döner.
Future<bool?> showHintSheet(
  BuildContext context,
  GameState game, {
  required Hint? hint,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _Frame(
      game: game,
      children: [
        if (hint != null) ...[
          Text(
            game.t('hintText'),
            style: const TextStyle(color: AppColors.ink2, fontSize: 15),
          ),
          const SizedBox(height: 16),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _Tile(item: hint.a, game: game),
                const _Sign('+'),
                _Tile(item: hint.b, game: game),
                const _Sign('='),
                const _Mystery(),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _WideButton(
            filled: true,
            onPressed: () => Navigator.pop(ctx, true),
            label: game.t('hintPlace'),
          ),
        ] else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              game.t(
                game.found.length >= game.book.total ? 'hintDone' : 'hintNone',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.ink2,
                fontSize: 15,
                height: 1.5,
              ),
            ),
          ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(
            '${game.t('close')}  ·  ${_left(game)}',
            style: const TextStyle(color: AppColors.ink2),
          ),
        ),
      ],
    ),
  );
}

/// Kalan hak.
String _left(GameState game) => game.t('hintLeft', {'n': game.hintCharges});

/// Hak bitti penceresi: reklam izleyip ipucu almayı önerir. Oyuncu reklamı
/// seçerse true, kapatırsa null döner.
Future<bool?> showHintOutSheet(BuildContext context, GameState game) {
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _Frame(
      game: game,
      children: [
        Text(
          game.t('hintOut'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.ink, fontSize: 16),
        ),
        const SizedBox(height: 6),
        Text(
          game.t('hintNext', {
            'n': game.hintProgress,
            'm': GameState.hintEvery,
          }),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.ink2, fontSize: 14),
        ),
        const SizedBox(height: 10),
        GoldBar(value: game.hintProgress / GameState.hintEvery),
        const SizedBox(height: 20),
        _AdButton(game: game, onWatch: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 6),
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(
            game.t('close'),
            style: const TextStyle(color: AppColors.ink2),
          ),
        ),
      ],
    ),
  );
}

/// "Reklam izle" düğmesi. Reklam uzun süre hazır olmazsa (çevrimdışı, reklam
/// yok) altında nedeni ve hakkın keşifle de geldiği yazar.
class _AdButton extends StatefulWidget {
  const _AdButton({required this.game, required this.onWatch});
  final GameState game;
  final VoidCallback onWatch;

  /// Reklam bu kadar beklenince açıklama belirir; kısa yüklemede görünmez.
  static const patience = Duration(seconds: 6);

  @override
  State<_AdButton> createState() => _AdButtonState();
}

class _AdButtonState extends State<_AdButton> {
  late final Timer _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_AdButton.patience, () => setState(() => _slow = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.game.ads.rewardedReady,
    builder: (context, ready, _) => Column(
      children: [
        _WideButton(
          key: const ValueKey('hint-ad'),
          filled: true,
          onPressed: ready ? widget.onWatch : null,
          label: widget.game.t(ready ? 'hintAd' : 'hintAdWait'),
          icon: Icons.play_circle_fill_rounded,
        ),
        if (!ready && _slow)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              widget.game.t('hintAdSlow'),
              key: const ValueKey('hint-ad-slow'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.ink3, fontSize: 13),
            ),
          ),
      ],
    ),
  );
}

/// İpucu pencerelerinin ortak çerçevesi: tutamaç, 💡 ve başlık.
class _Frame extends StatelessWidget {
  const _Frame({required this.game, required this.children});
  final GameState game;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    // Kısa ekranda (bölünmüş ekran) pencere sığmazsa kaydırılır.
    child: SingleChildScrollView(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.bg2, Color(0xFF160D38)],
          ),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            const SizedBox(height: 16),
            Text('💡', style: emojiStyle(40)),
            const SizedBox(height: 4),
            Text(
              game.t('hintTitle'),
              style: serif.copyWith(
                fontSize: 22,
                color: AppColors.gold2,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    ),
  );
}

/// Pencere genişliğinde altın (dolu) ya da çerçeveli düğme.
class _WideButton extends StatelessWidget {
  const _WideButton({
    super.key,
    required this.filled,
    required this.onPressed,
    required this.label,
    this.icon,
  });
  final bool filled;
  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    const text = TextStyle(fontWeight: FontWeight.w800, fontSize: 16);
    final child = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
          Text(label),
        ],
      ),
    );
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: filled
          ? FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.onGold,
                disabledBackgroundColor: AppColors.gold.withValues(alpha: .3),
                disabledForegroundColor: AppColors.ink2,
                shape: shape,
                textStyle: text,
              ),
              onPressed: onPressed,
              child: child,
            )
          : OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.gold2,
                side: BorderSide(color: AppColors.gold.withValues(alpha: .7)),
                shape: shape,
                textStyle: text,
              ),
              onPressed: onPressed,
              child: child,
            ),
    );
  }
}

class _Sign extends StatelessWidget {
  const _Sign(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.gold,
        fontSize: 28,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.item, required this.game});
  final Item item;
  final GameState game;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Medallion(emoji: item.emoji, icon: item.icon, diameter: 64),
      const SizedBox(height: 6),
      SizedBox(
        width: 72,
        child: Text(
          game.label(item),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.ink2,
            fontSize: 12,
            height: 1.15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}

class _Mystery extends StatelessWidget {
  const _Mystery();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.gold.withValues(alpha: .7)),
          color: AppColors.gold.withValues(alpha: .1),
        ),
        child: Text(
          '?',
          style: serif.copyWith(fontSize: 32, color: AppColors.gold),
        ),
      ),
      const SizedBox(height: 6),
      const SizedBox(width: 72, height: 16),
    ],
  );
}
