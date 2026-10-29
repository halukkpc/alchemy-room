import 'package:flutter/material.dart';

import '../game_state.dart';
import '../theme.dart';

/// "Reklamsız" satın almasını anlatan ve satın aldıran pencere. Ana ekrandaki
/// bağlantı ve geçiş reklamından sonraki öneri bunu açar.
Future<void> showAdFreeOffer(BuildContext context, GameState game) =>
    showDialog<void>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        // Satın alma mağaza penceresinden dönünce gelir; pencere açık kalır
        // ve teşekkür eder.
        listenable: Listenable.merge([game, game.store.price]),
        builder: (ctx, _) {
          final price = game.store.price.value;
          return AlertDialog(
            key: const ValueKey('ad-free-offer'),
            // Kısa ekranda (bölünmüş ekran, büyük yazı) metin kaydırılır,
            // düğmeler ekranın altına taşmaz.
            scrollable: true,
            icon: Text('✨', style: emojiStyle(44)),
            title: Text(
              game.t('offerTitle'),
              textAlign: TextAlign.center,
              style: serif.copyWith(color: AppColors.gold2),
            ),
            content: Text(
              game.t(game.adFree ? 'buyOwned' : 'offerText'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.ink2),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(game.t(game.adFree ? 'close' : 'offerLater')),
              ),
              if (!game.adFree && price != null)
                BuyButton(
                  key: const ValueKey('offer-buy'),
                  game: game,
                  price: price,
                ),
            ],
          );
        },
      ),
    );

/// "Reklamsız"ı satın aldıran altın düğme: fiyatı yazar; mağaza penceresi
/// açıkken döner, satın alma onay beklerken "Onay bekleniyor" der.
class BuyButton extends StatelessWidget {
  const BuyButton({super.key, required this.game, required this.price});
  final GameState game;
  final String price;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([game.store.busy, game.store.pending]),
    builder: (context, _) {
      final busy = game.store.busy.value, pending = game.store.pending.value;
      return FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.onGold,
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
        onPressed: busy || pending
            ? null
            : () {
                game.tap();
                game.store.buy();
              },
        child: busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(pending ? game.t('buyPending') : price),
      );
    },
  );
}
