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
              game.t('hintNone'),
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
            '${game.t('hintClose')}  ·  ${_left(game)}',
            style: const TextStyle(color: AppColors.ink2),
          ),
        ),
      ],
    ),
  );
}

/// Kalan hak ya da sınırsız ipucu.
String _left(GameState game) => game.premium
    ? game.t('hintUnlimited')
    : game.t('hintLeft').replaceAll('{n}', '${game.hintCharges}');

/// İpucu hakkı bitince oyuncunun seçimi.
enum HintChoice { ad, buy }

/// Hak bitti penceresi: reklam izleyip ipucu almayı ya da sınırsız ipucu
/// satın almayı önerir. Kapatılırsa null döner.
Future<HintChoice?> showHintOutSheet(BuildContext context, GameState game) {
  return showModalBottomSheet<HintChoice>(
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
          game.t('hintNext').replaceAll('{n}', '${game.hintProgress}'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.ink2, fontSize: 14),
        ),
        const SizedBox(height: 10),
        GoldBar(value: game.hintProgress / GameState.hintEvery),
        const SizedBox(height: 20),
        ValueListenableBuilder(
          valueListenable: game.ads.rewardedReady,
          builder: (context, ready, _) => _WideButton(
            key: const ValueKey('hint-ad'),
            filled: true,
            onPressed: ready ? () => Navigator.pop(ctx, HintChoice.ad) : null,
            label: game.t(ready ? 'hintAd' : 'hintAdWait'),
            icon: Icons.play_circle_fill_rounded,
          ),
        ),
        ValueListenableBuilder(
          valueListenable: game.store.price,
          builder: (context, price, _) => price == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _WideButton(
                    key: const ValueKey('hint-buy'),
                    filled: false,
                    onPressed: () => Navigator.pop(ctx, HintChoice.buy),
                    label: '${game.t('buyTitle')}  ·  $price',
                    icon: Icons.all_inclusive_rounded,
                  ),
                ),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(
            game.t('hintClose'),
            style: const TextStyle(color: AppColors.ink2),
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
    child: Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A1A5E), Color(0xFF160D38)],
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
                foregroundColor: const Color(0xFF2B1A00),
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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.ink2,
            fontSize: 12,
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
