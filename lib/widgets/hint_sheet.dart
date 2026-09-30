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
  required bool outOfHints,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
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
            const Text('💡', style: TextStyle(fontSize: 40)),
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
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        '+',
                        style: TextStyle(
                          color: AppColors.gold,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _Tile(item: hint.b, game: game),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        '=',
                        style: TextStyle(
                          color: AppColors.gold,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const _Mystery(),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: const Color(0xFF2B1A00),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(game.t('hintPlace')),
                ),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  game.t(outOfHints ? 'hintEmpty' : 'hintNone'),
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
                '${game.t('hintClose')}  ·  ${game.t('hintLeft')}: ${game.hints}',
                style: const TextStyle(color: AppColors.ink2),
              ),
            ),
          ],
        ),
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
