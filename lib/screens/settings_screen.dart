import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../game_state.dart';
import '../sfx.dart';
import '../strings.dart';
import '../theme.dart';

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
                _Stat('${game.book.recipes.length}', game.t('combos')),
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
              onTap: () {
                game.tap();
                launchUrl(
                  privacyPolicyUrl(game.lang),
                  mode: LaunchMode.externalApplication,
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

class _Group extends StatelessWidget {
  const _Group({
    required this.lang,
    required this.title,
    required this.children,
  });
  final String lang, title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            upper(lang, title),
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ),
        GlassCard(
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) Divider(height: 1, color: AppColors.cardBorder),
                children[i],
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _RowHead extends StatelessWidget {
  const _RowHead({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
  });
  final String icon, title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _row(box.maxWidth));

  Widget _row(double width) => Row(
    children: [
      SizedBox(
        width: 28,
        child: Text(icon, textAlign: TextAlign.center, style: emojiStyle(22)),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (subtitle case final sub?)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  sub,
                  style: const TextStyle(color: AppColors.ink3, fontSize: 12.5),
                ),
              ),
          ],
        ),
      ),
      // Dar ekranda büyük yazıyla (fiyat düğmesi) başlığı itmesin: en çok
      // satırın yarısı, sığmazsa orantılı küçülür.
      if (trailing case final t?)
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width / 2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: t,
          ),
        ),
    ],
  );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final String icon, title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: _RowHead(
      icon: icon,
      title: title,
      subtitle: subtitle,
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: Colors.white,
        activeTrackColor: AppColors.gold,
        inactiveTrackColor: Colors.white.withValues(alpha: .14),
        inactiveThumbColor: Colors.white,
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
  );
}

/// Birkaç seçenekten birini seçtiren satır; [T] ayarın türü.
class _SegRow<T> extends StatelessWidget {
  const _SegRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final String icon, title;
  final T value;
  final String? subtitle;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        _RowHead(icon: icon, title: title, subtitle: subtitle),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: .28),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              for (final e in options.entries)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(e.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: e.key == value
                            ? AppColors.gold
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        e.value,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: e.key == value
                              ? const Color(0xFF2B1A00)
                              : AppColors.ink2,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Çok seçenekli satır: seçenekler üç sütunlu ızgarada (ör. diller).
class _GridRow<T> extends StatelessWidget {
  const _GridRow({
    required this.icon,
    required this.title,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final String icon, title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  static const _columns = 3, _gap = 6.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        _RowHead(icon: icon, title: title),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, box) {
            final w = (box.maxWidth - _gap * (_columns - 1)) / _columns;
            return Wrap(
              spacing: _gap,
              runSpacing: _gap,
              children: [
                for (final e in options.entries)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(e.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: w,
                      height: 38,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: e.key == value
                            ? AppColors.gold
                            : Colors.black.withValues(alpha: .28),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          e.value,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: e.key == value
                                ? const Color(0xFF2B1A00)
                                : AppColors.ink2,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          Text(
            value,
            style: serif.copyWith(fontSize: 22, color: AppColors.gold2),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.ink3),
          ),
        ],
      ),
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
                    ? FilledButton(
                        key: const ValueKey('buy'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.gold,
                          foregroundColor: const Color(0xFF2B1A00),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        onPressed: game.store.busy.value
                            ? null
                            : () {
                                game.tap();
                                game.store.buy();
                              },
                        child: game.store.busy.value
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(price),
                      )
                    : null,
              ),
            ),
          if (canBuy)
            _LinkRow(
              icon: '🔄',
              title: game.t('restore'),
              onTap: () {
                game.tap();
                game.store.restore();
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

/// Dokununca bir işlem başlatan satır.
class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });
  final String icon, title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: _RowHead(
        icon: icon,
        title: title,
        subtitle: subtitle,
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.ink3,
        ),
      ),
    ),
  );
}
