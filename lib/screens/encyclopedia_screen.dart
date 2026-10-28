import 'package:flutter/material.dart';

import '../game_state.dart';
import '../main.dart' show fadeRoute;
import '../models.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/filters.dart';
import '../widgets/medallion.dart';

/// Ansiklopedide [item] sayfasını açar.
void openEntry(BuildContext context, GameState game, Item item) {
  game.tap();
  Navigator.push(context, fadeRoute(EntryScreen(game: game, item: item)));
}

/// Tüm öğeler, kategori kategori. Keşfedilmemişler "???" olarak durur;
/// arama yalnızca keşfedilenlerde yapılır ki isimler ele verilmesin.
class EncyclopediaScreen extends StatefulWidget {
  const EncyclopediaScreen({super.key, required this.game});
  final GameState game;

  @override
  State<EncyclopediaScreen> createState() => _EncyclopediaScreenState();
}

class _EncyclopediaScreenState extends State<EncyclopediaScreen> {
  GameState get game => widget.game;

  String _query = '';
  Set<int> _layers = {}; // boşsa hepsi

  late final _byCategory = {
    for (final c in game.book.categories)
      c: [
        for (final i in game.book.itemList)
          if (i.category == c) i,
      ],
  };

  /// İki sekme: öğe listesi ve simya üzerine genel bilgiler.
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: game,
          builder: (context, _) => Column(
            children: [
              _TopBar(game: game),
              _Tabs(game: game),
              const SizedBox(height: 10),
              Expanded(
                child: TabBarView(
                  children: [
                    _itemsTab(context),
                    _Guide(sections: game.lore.guide(game.lang), game: game),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _itemsTab(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: SearchField(
          hint: game.t('encSearch'),
          onChanged: (v) => setState(() => _query = searchKey(v)),
        ),
      ),
      LayerChips(
        game: game,
        selected: _layers,
        onChanged: (next) => setState(() => _layers = next),
      ),
      const SizedBox(height: 4),
      Expanded(child: _list(context)),
    ],
  );

  Widget _list(BuildContext context) {
    final slivers = <Widget>[];
    for (final MapEntry(key: cat, value: all) in _byCategory.entries) {
      if (all.isEmpty) continue;
      if (_layers.isNotEmpty && !_layers.contains(all.first.layer)) continue;
      final shown = _query.isEmpty
          ? all
          : [
              for (final i in all)
                if (game.has(i.id) &&
                    searchKey(
                      '${i.name} ${i.nameTr} ${game.label(i)} ${i.sortKey(game.lang)}',
                    ).contains(_query))
                  i,
            ];
      if (shown.isEmpty) continue;
      slivers
        ..add(
          SliverToBoxAdapter(
            child: _CategoryHeader(
              title: game.t('cat.$cat'),
              found: all.where((i) => game.has(i.id)).length,
              total: all.length,
            ),
          ),
        )
        ..add(
          SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 84,
              mainAxisExtent: 82,
              crossAxisSpacing: 6,
              mainAxisSpacing: 4,
            ),
            itemCount: shown.length,
            itemBuilder: (_, i) => _tile(shown[i]),
          ),
        );
    }
    if (slivers.isEmpty) {
      return Center(
        child: Text(
          game.t('none'),
          style: const TextStyle(color: AppColors.ink3),
        ),
      );
    }
    return CustomScrollView(
      slivers: [
        for (final s in slivers)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: s,
          ),
        SliverToBoxAdapter(
          child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
        ),
      ],
    );
  }

  Widget _tile(Item it) {
    final known = game.has(it.id);
    return GestureDetector(
      key: ValueKey('enc-${it.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: known ? () => openEntry(context, game, it) : null,
      // Üstten hizalı: iki satırlı ad madalyonu yukarı itmesin, satır düz kalsın.
      child: Column(
        children: [
          const SizedBox(height: 3),
          known
              ? Medallion(emoji: it.emoji, icon: it.icon, diameter: 54)
              : const _Unknown(diameter: 54),
          const SizedBox(height: 4),
          Flexible(
            child: MedallionLabel(
              known ? game.label(it) : '???',
              lang: game.lang,
              fontSize: 10.5,
              color: known ? AppColors.ink2 : AppColors.ink3,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tek bir öğenin sayfası: açıklama, bilinen tarifler ve gizli tarif sayısı.
class EntryScreen extends StatefulWidget {
  const EntryScreen({super.key, required this.game, required this.item});
  final GameState game;
  final Item item;

  @override
  State<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen> {
  /// Uzun listeler önce bu kadar satırla açılır.
  static const _cap = 6;
  bool _allMade = false, _allUses = false;

  @override
  Widget build(BuildContext context) {
    final g = widget.game, it = widget.item, book = g.book;
    Item item(String id) => book.items[id]!;

    // Bir tarif, içindeki üç öğe de keşfedilmişse "bilinir".
    final made = [
      for (final (a, b) in book.recipesFor(it.id))
        if (g.has(a) && g.has(b)) (item(a), item(b), it),
    ];
    final uses = book.usesOf(it.id);
    final known = [
      for (final (other, res) in uses)
        if (g.has(other) && g.has(res)) (it, item(other), item(res)),
    ];
    final hidden = uses.length - known.length;

    final name = g.label(it);
    // Altında İngilizce adı; İngilizcede Türkçesi.
    final otherName = g.lang == 'en' ? it.nameTr : it.name;
    final text = g.lore.text(it.id, g.lang);
    final nth = g.found.indexOf(it.id) + 1;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _TopBar(game: g),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  28 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  Center(
                    child: Medallion(
                      emoji: it.emoji,
                      icon: it.icon,
                      diameter: 120,
                      glow: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: serif.copyWith(
                      fontSize: 30,
                      color: AppColors.gold,
                      height: 1.15,
                    ),
                  ),
                  if (otherName != name) ...[
                    const SizedBox(height: 4),
                    Text(
                      otherName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.ink3,
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _Tag(g.t('cat.${it.category}')),
                      if (it.base) _Tag(g.t('encBase'), gold: true),
                      if (it.catalyst) _Tag(g.t('encCatalyst'), gold: true),
                      if (it.goal) _Tag(g.t('encGoal'), gold: true),
                      if (it.autoUnlockAt != null)
                        _Tag(g.t('unlocked'), gold: true),
                    ],
                  ),
                  if (!it.base && nth > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      g.t('encNth').replaceAll('{n}', '$nth'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.ink3,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  if (text != null) ...[
                    const SizedBox(height: 22),
                    GlassCard(
                      padding: const EdgeInsets.all(18),
                      child: Text(
                        text,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 15.5,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                  if (made.isNotEmpty) ...[
                    _SectionTitle(g.t('encMade')),
                    _recipes(made, it, _allMade, () {
                      g.tap();
                      setState(() => _allMade = !_allMade);
                    }),
                  ],
                  if (uses.isNotEmpty) ...[
                    _SectionTitle(g.t('encUses')),
                    if (known.isNotEmpty)
                      _recipes(known, it, _allUses, () {
                        g.tap();
                        setState(() => _allUses = !_allUses);
                      }),
                    if (hidden > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              emojiSpan('🔒'),
                              TextSpan(
                                text:
                                    ' ${g.t('encHidden').replaceAll('{n}', '$hidden')}',
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.ink3,
                            fontSize: 13,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "a + b → sonuç" satırları; [self] dışındaki öğelere dokununca sayfaları açılır.
  Widget _recipes(
    List<(Item, Item, Item)> rows,
    Item self,
    bool all,
    VoidCallback toggle,
  ) {
    final g = widget.game;
    final shown = all ? rows : rows.take(_cap).toList();
    Widget tile(Item i) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: i.id == self.id ? null : () => openEntry(context, g, i),
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            Medallion(emoji: i.emoji, icon: i.icon, diameter: 42),
            const SizedBox(height: 3),
            MedallionLabel(
              g.label(i),
              lang: g.lang,
              fontSize: 9.5,
              color: AppColors.ink2,
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
    const op = TextStyle(
      color: AppColors.ink3,
      fontSize: 18,
      fontWeight: FontWeight.w700,
    );
    return GlassCard(
      child: Column(
        children: [
          for (final (i, (a, b, r)) in shown.indexed) ...[
            if (i > 0) Divider(height: 1, color: AppColors.cardBorder),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              // Çok dar ekranda tarif satırı orantılı küçülür.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    tile(a),
                    const Text('+', style: op),
                    tile(b),
                    const Text('→', style: op),
                    tile(r),
                  ],
                ),
              ),
            ),
          ],
          if (rows.length > _cap)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: toggle,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.cardBorder)),
                ),
                child: Text(
                  all
                      ? g.t('encLess')
                      : g.t('encMore').replaceAll('{n}', '${rows.length}'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.gold2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) => Padding(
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
            game.t('encTitle'),
            textAlign: TextAlign.center,
            style: serif.copyWith(fontSize: 18, letterSpacing: 1.5),
          ),
        ),
        const SizedBox(width: 44),
      ],
    ),
  );
}

/// "Öğeler | Simya" sekme seçicisi; seçili sekme altın dolgulu.
class _Tabs extends StatelessWidget {
  const _Tabs({required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) => Container(
    height: 40,
    margin: const EdgeInsets.symmetric(horizontal: 12),
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.cardBorder),
    ),
    child: TabBar(
      onTap: (_) => game.tap(),
      dividerColor: Colors.transparent,
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: BoxDecoration(
        color: AppColors.gold,
        borderRadius: BorderRadius.circular(9),
      ),
      labelColor: const Color(0xFF2B1A00),
      unselectedLabelColor: AppColors.ink2,
      labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      splashFactory: NoSplash.splashFactory,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      tabs: [
        Tab(key: const ValueKey('tab-items'), text: game.t('encTabItems')),
        Tab(key: const ValueKey('tab-guide'), text: game.t('encTabGuide')),
      ],
    ),
  );
}

/// Simya sekmesi: başlık başlık, madde madde genel bilgiler.
class _Guide extends StatelessWidget {
  const _Guide({required this.sections, required this.game});
  final List<GuideSection> sections;
  final GameState game;

  @override
  Widget build(BuildContext context) {
    if (sections.isEmpty) {
      return Center(
        child: Text(
          game.t('none'),
          style: const TextStyle(color: AppColors.ink3),
        ),
      );
    }
    return ListView(
      key: const ValueKey('guide'),
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        for (final s in sections) ...[
          _SectionTitle(s.title),
          GlassCard(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              children: [
                for (final (i, item) in s.items.indexed) ...[
                  if (i > 0) const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Madde işareti: küçük altın eşkenar dörtgen.
                      Padding(
                        padding: const EdgeInsets.only(top: 8, right: 12),
                        child: Transform.rotate(
                          angle: .785398,
                          child: Container(
                            width: 6,
                            height: 6,
                            color: AppColors.gold,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          item,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({
    required this.title,
    required this.found,
    required this.total,
  });
  final String title;
  final int found, total;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(
            title,
            style: serif.copyWith(fontSize: 16, color: AppColors.ink),
          ),
        ),
        Text(
          '$found / $total',
          style: serif.copyWith(
            fontSize: 14,
            color: found == total ? AppColors.gold : AppColors.gold2,
          ),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 26, 4, 10),
    child: Text(
      text,
      style: serif.copyWith(fontSize: 17, color: AppColors.gold2),
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.gold = false});
  final String text;
  final bool gold;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
    decoration: BoxDecoration(
      color: gold ? AppColors.gold.withValues(alpha: .14) : AppColors.card,
      borderRadius: BorderRadius.circular(99),
      border: Border.all(
        color: gold
            ? AppColors.gold.withValues(alpha: .6)
            : AppColors.cardBorder,
      ),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: gold ? AppColors.gold2 : AppColors.ink2,
      ),
    ),
  );
}

/// Keşfedilmemiş öğenin yerini tutan boş madalyon.
class _Unknown extends StatelessWidget {
  const _Unknown({required this.diameter});
  final double diameter;

  @override
  Widget build(BuildContext context) => Container(
    width: diameter,
    height: diameter,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: .04),
      border: Border.all(
        color: Colors.white.withValues(alpha: .14),
        width: 1.5,
      ),
    ),
    child: Text(
      '?',
      style: serif.copyWith(fontSize: diameter * .38, color: AppColors.ink3),
    ),
  );
}
