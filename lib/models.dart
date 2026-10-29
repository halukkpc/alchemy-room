import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;

class Item {
  const Item({
    required this.id,
    required this.name,
    required this.nameTr,
    this.names = const {},
    this.sortKeys = const {},
    required this.emoji,
    this.icon,
    required this.category,
    required this.layer,
    this.base = false,
    this.catalyst = false,
    this.goal = false,
    this.autoUnlockAt,
    this.craftMinFound,
  });

  final String id;
  final String name;
  final String nameTr;

  /// Türkçe ve İngilizce dışındaki dillerde adı (`name_de` → `de`).
  final Map<String, String> names;

  /// Adın harf sırası işe yaramayan dillerde sıralama anahtarı
  /// (`sort_ja` → `ja`: hiragana okunuş).
  final Map<String, String> sortKeys;
  final String emoji;

  /// Varsa emoji yerine bu görsel (asset yolu) gösterilir.
  final String? icon;
  final String category;
  final int layer;
  final bool base;
  final bool catalyst;
  final bool goal;
  final int? autoUnlockAt;

  /// Tarifle yapılabilmesi için gereken en az keşif sayısı. Altındayken
  /// tarif sonuç vermez; Büyük Eser'in kısa yoldan erken açılmasını önler.
  final int? craftMinFound;

  /// Dildeki adı; çevirisi yoksa İngilizcesi.
  String label(String lang) => switch (lang) {
    'tr' => nameTr,
    'en' => name,
    _ => names[lang] ?? name,
  };

  /// A–Z sıralamasında kullanılan anahtar; yoksa dildeki adı.
  String sortKey(String lang) => sortKeys[lang] ?? label(lang);

  /// Aramada eşlenen metin: İngilizce, Türkçe ve dildeki adı, okunuşu.
  /// [searchKey] ile normalleştirilip aranır.
  String searchText(String lang) =>
      '$name $nameTr ${label(lang)} ${sortKey(lang)}';

  /// Büyük Eser'in bir evresi ya da Felsefe Taşı'nın kendisi.
  bool get opus => category == 'magnum_opus';
}

/// `recipes.json` içeriğinin bellekteki hali.
class RecipeBook {
  RecipeBook._({
    required this.version,
    required this.categories,
    required this.items,
    required this.itemList,
    required this.recipes,
    this.renamed = const {},
  });

  final String version;

  /// Yeniden adlandırılan öğeler: eski kimlik → yeni kimlik. Yayınlanmış bir
  /// kimlik değişirse eski kayıtlardaki keşif kaybolmasın diye buraya yazılır
  /// (`recipes.json` → `renamed`).
  final Map<String, String> renamed;

  /// Kategori kimlikleri, dosyadaki sırayla.
  final List<String> categories;
  final Map<String, Item> items;
  final List<Item> itemList;
  final Map<String, String> recipes;

  /// Bütün tarifler (a, b, sonuç); anahtarları her taramada yeniden
  /// bölmemek için bir kez kurulur.
  late final List<(String, String, String)> pairs = [
    for (final e in recipes.entries)
      if (e.key.split('|') case [final a, final b]) (a, b, e.value),
  ];

  /// [id] öğesini veren tarifler: (a, b).
  List<(String, String)> recipesFor(String id) => _makes[id] ?? const [];

  /// [id] öğesinin girdiği tarifler: (diğer öğe, sonuç).
  List<(String, String)> usesOf(String id) => _uses[id] ?? const [];

  late final _makes = () {
    final m = <String, List<(String, String)>>{};
    for (final e in recipes.entries) {
      final [a, b] = e.key.split('|');
      (m[e.value] ??= []).add((a, b));
    }
    return m;
  }();

  late final _uses = () {
    final m = <String, List<(String, String)>>{};
    for (final e in recipes.entries) {
      final [a, b] = e.key.split('|');
      (m[a] ??= []).add((b, e.value));
      if (a != b) (m[b] ??= []).add((a, e.value));
    }
    return m;
  }();

  /// Katman sayısı (1'den başlar); süzgeç bu kadar katman düğmesi gösterir.
  late final int layerCount = itemList.fold(0, (m, i) => math.max(m, i.layer));

  List<Item> get baseItems => itemList.where((i) => i.base).toList();
  List<Item> get autoUnlocks =>
      itemList.where((i) => i.autoUnlockAt != null).toList();

  /// Büyük Eser öğeleri, dosyadaki sırayla: Nigredo → … → Felsefe Taşı.
  late final List<Item> opus = itemList.where((i) => i.opus).toList();

  /// Oyunun hedefi (Felsefe Taşı); bulununca oyun kazanılır.
  late final Item? goal = itemList.where((i) => i.goal).firstOrNull;
  int get total => itemList.length;

  /// Sıralı çift anahtarı: (a,b) ile (b,a) aynı tarife gider.
  static String pairKey(String a, String b) =>
      a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';

  String? combine(String a, String b) => recipes[pairKey(a, b)];

  static Future<RecipeBook> load() async => RecipeBook.fromJson(
    jsonDecode(await rootBundle.loadString('recipes.json'))
        as Map<String, dynamic>,
  );

  factory RecipeBook.fromJson(Map<String, dynamic> json) {
    final layerOfCat = {
      for (final c in json['categories'] as List)
        (c as Map)['id'] as String: c['layer'] as int,
    };
    final list = [
      for (final raw in json['items'] as List)
        Item(
          id: raw['id'] as String,
          name: raw['name'] as String,
          nameTr: raw['name_tr'] as String,
          names: {
            for (final e in (raw as Map).entries)
              if (e.key case final String k
                  when k.startsWith('name_') && k != 'name_tr')
                k.substring(5): e.value as String,
          },
          sortKeys: {
            for (final e in raw.entries)
              if (e.key case final String k when k.startsWith('sort_'))
                k.substring(5): e.value as String,
          },
          emoji: raw['emoji'] as String,
          icon: raw['icon'] as String?,
          category: raw['category'] as String,
          layer: layerOfCat[raw['category']] ?? 1,
          base: raw['base'] == true,
          catalyst: raw['catalyst'] == true,
          goal: raw['goal'] == true,
          autoUnlockAt: raw['auto_unlock_at'] as int?,
          craftMinFound: raw['craft_min_found'] as int?,
        ),
    ];
    return RecipeBook._(
      version: json['version'] as String,
      categories: [...layerOfCat.keys],
      items: {for (final i in list) i.id: i},
      itemList: list,
      recipes: {
        for (final r in json['recipes'] as List)
          pairKey((r as Map)['a'] as String, r['b'] as String):
              r['result'] as String,
      },
      renamed: {
        for (final e in ((json['renamed'] as Map?) ?? const {}).entries)
          e.key as String: e.value as String,
      },
    );
  }
}

/// Ansiklopedinin "Simya" sekmesindeki bir başlık ve maddeleri.
class GuideSection {
  const GuideSection(this.title, this.items);
  final String title;
  final List<String> items;
}

/// `encyclopedia.json`: her öğe için iki dilde ansiklopedi metni ve simya
/// üzerine genel bilgiler (`guide`).
class Lore {
  const Lore(this._entries, [this._guide = const {}]);
  const Lore.empty() : _entries = const {}, _guide = const {};

  final Map<String, Map<String, String>> _entries;
  final Map<String, List<GuideSection>> _guide;

  /// Metin yoksa null; sayfa açıklama kısmını gizler.
  String? text(String id, String lang) => _entries[id]?[lang];

  /// Simya üzerine genel bilgiler; dilde yoksa İngilizcesi, o da yoksa boş.
  List<GuideSection> guide(String lang) =>
      _guide[lang] ?? _guide['en'] ?? const [];

  Iterable<String> get ids => _entries.keys;

  static Future<Lore> load() async {
    try {
      return Lore.fromJson(
        jsonDecode(await rootBundle.loadString('encyclopedia.json'))
            as Map<String, dynamic>,
      );
    } catch (e) {
      // Ansiklopedi metinsiz açılır; oyun sürer ama hata görünür olsun.
      debugPrint('Ansiklopedi okunamadı: $e');
      return const Lore.empty();
    }
  }

  factory Lore.fromJson(Map<String, dynamic> json) => Lore(
    {
      for (final e in (json['entries'] as Map).entries)
        e.key as String: {
          for (final t in (e.value as Map).entries)
            t.key as String: t.value as String,
        },
    },
    {
      for (final e in ((json['guide'] as Map?) ?? const {}).entries)
        e.key as String: [
          for (final s in e.value as List)
            GuideSection((s as Map)['title'] as String, [
              for (final i in s['items'] as List) i as String,
            ]),
        ],
    },
  );
}
