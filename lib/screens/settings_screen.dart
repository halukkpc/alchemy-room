import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../game_state.dart';
import '../sfx.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/ad_free_offer.dart' show BuyButton;
import '../widgets/notice.dart';

part 'settings_rows.dart';

/// bobigames.net'teki gizlilik politikası. Sayfada oyunun her dili için
/// dil koduyla adlanmış bir bölüm var; tanınmayan dilde İngilizcesi açılır.
Uri privacyPolicyUrl(String lang) => Uri.parse(
  'https://bobigames.net/alchemy-room/privacy/'
  '#${languageNames.containsKey(lang) ? lang : 'en'}',
);

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: game,
        builder: (context, _) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: Row(
                children: [
                  SquareButton(
                    onTap: () {
                      game.tap();
                      Navigator.pop(context);
                    },
                    label: game.t('back'),
                    child: const Icon(Icons.arrow_back_rounded, size: 22),
                  ),
                  Expanded(
                    child: Text(
                      game.t('sTitle'),
                      textAlign: TextAlign.center,
                      style: serif.copyWith(fontSize: 18, letterSpacing: 1.5),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Expanded(child: _body(context)),
          ],
        ),
      ),
    ),
  );

  Widget _body(BuildContext context) {
    final n = game.found.length, total = game.book.total;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        _Group(
          lang: game.lang,
          title: game.t('gSound'),
          children: [
            _SwitchRow(
              icon: '🔊',
              title: game.t('lSound'),
              subtitle: game.t('dSound'),
              value: game.sound,
              onChanged: (v) {
                game.update(sound: v);
                game.sfx(Sfx.merge);
              },
            ),
            _SegRow(
              icon: '📳',
              title: game.t('lVib'),
              subtitle: game.t('dVib'),
              options: {
                for (final k in HapticLevel.values) k: game.t('hap.${k.name}'),
              },
              value: game.haptic,
              onChanged: (v) {
                game.update(haptic: v);
                game.buzz(Haptic.hard); // seçilen şiddeti hemen hissettir
              },
            ),
          ],
        ),
        _Group(
          lang: game.lang,
          title: game.t('gView'),
          children: [
            _GridRow(
              icon: '🌐',
              title: game.t('lLang'),
              options: languageNames,
              value: game.lang,
              onChanged: (v) => game.update(lang: v),
            ),
            _SegRow(
              icon: '🔎',
              title: game.t('lSize'),
              subtitle: game.t('dSize'),
              options: {
                for (final k in PieceSize.values) k: game.t('size.${k.key}'),
              },
              value: game.size,
              onChanged: (v) => game.update(size: v),
            ),
            _SegRow(
              icon: '↕️',
              title: game.t('lSort'),
              options: {
                for (final k in SortOrder.values) k: game.t('sort.${k.name}'),
              },
              value: game.sort,
              onChanged: (v) => game.update(sort: v),
            ),
            _SwitchRow(
              icon: '🎞️',
              title: game.t('lReduce'),
              subtitle: game.t('dReduce'),
              value: game.reduceMotion,
              onChanged: (v) => game.update(reduceMotion: v),
            ),
          ],
        ),
        _Group(
          lang: game.lang,
          title: game.t('gStats'),
          children: [
            Row(
              children: [
                _Stat('$n', game.t('items')),
                _Stat('${(n / total * 100).round()}%', game.t('pct')),
                _Stat('${game.knownRecipes}', game.t('combos')),
                _Stat('${game.hintCharges}', game.t('hints')),
              ],
            ),
          ],
        ),
        _ShopGroup(game: game),
        _Group(
          lang: game.lang,
          title: game.t('gData'),
          children: [
            _LinkRow(
              icon: '📜',
              title: game.t('policy'),
              onTap: () async {
                game.tap();
                final url = privacyPolicyUrl(game.lang);
                var opened = false;
                try {
                  opened = await launchUrl(
                    url,
                    mode: LaunchMode.externalApplication,
                  );
                } catch (e) {
                  debugPrint('Gizlilik sayfası açılamadı: $e');
                }
                // Tarayıcı yoksa oyuncu adresi elle açabilsin.
                if (opened || !context.mounted) return;
                showNotice(
                  context,
                  game,
                  game.t('policyFail', {'url': '${url.host}${url.path}'}),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: GestureDetector(
                onTap: () => _confirmReset(context),
                child: Container(
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: .4),
                    ),
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        emojiSpan('🗑️'),
                        TextSpan(text: '  ${game.t('reset')}'),
                      ],
                    ),
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        Center(
          child: Text(
            game.appVersion.isEmpty
                ? 'Alchemy Room'
                : 'Alchemy Room · v${game.appVersion}',
            style: const TextStyle(
              color: AppColors.ink3,
              fontSize: 12,
              height: 1.7,
            ),
          ),
        ),
      ],
    );
  }

  void _confirmReset(BuildContext context) => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Text('⚠️', style: emojiStyle(44)),
      title: Text(
        game.t('rTitle'),
        style: serif.copyWith(color: AppColors.gold2),
      ),
      content: Text(
        game.t('rText'),
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.ink2),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(game.t('cancel')),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            game.reset();
            Navigator.pop(ctx);
          },
          child: Text(game.t('ok')),
        ),
      ],
    ),
  );
}

/// Satın alma, geri yükleme ve (AB'de) reklam gizlilik seçenekleri. Mağaza
/// ya da reklam yoksa (web) hiç görünmez.
class _ShopGroup extends StatelessWidget {
  const _ShopGroup({required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      game.store.price,
      game.store.busy,
      game.ads.privacyOptionsRequired,
    ]),
    builder: (context, _) {
      final price = game.store.price.value;
      final privacy = game.ads.privacyOptionsRequired.value;
      final canBuy = price != null && !game.adFree;
      if (!canBuy && !game.adFree && !privacy) return const SizedBox.shrink();
      return _Group(
        lang: game.lang,
        title: game.t('gShop'),
        children: [
          if (canBuy || game.adFree)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: _RowHead(
                icon: '✨',
                title: game.t('buyTitle'),
                subtitle: game.t(game.adFree ? 'buyOwned' : 'buyDesc'),
                trailing: canBuy
                    ? BuyButton(
                        key: const ValueKey('buy'),
                        game: game,
                        price: price,
                      )
                    : null,
              ),
            ),
          if (canBuy)
            _LinkRow(
              icon: '🔄',
              title: game.t('restore'),
              onTap: () async {
                if (game.store.busy.value) return;
                game.tap();
                final reached = await game.store.restore();
                // Bulunduysa satır "Satın alındı"ya döner; bulunmadıysa
                // oyuncu boşuna beklediğini sanmasın.
                if (game.adFree || !context.mounted) return;
                showNotice(
                  context,
                  game,
                  game.t(reached ? 'restoreNone' : 'restoreFail'),
                );
              },
            ),
          if (privacy)
            _LinkRow(
              icon: '🛡️',
              title: game.t('privacy'),
              subtitle: game.t('dPrivacy'),
              onTap: () {
                game.tap();
                game.ads.showPrivacyOptions();
              },
            ),
        ],
      );
    },
  );
}
