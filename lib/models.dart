import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class Item {
  const Item({
    required this.id,
    required this.name,
    required this.nameTr,
    required this.emoji,
    this.icon,
    required this.category,
    required this.layer,
    this.base = false,
    this.catalyst = false,
    this.goal = false,
    this.autoUnlockAt,
  });

  final String id;
  final String name;
  final String nameTr;
  final String emoji;

  /// Varsa emoji yerine bu görsel (asset yolu) gösterilir.
  final String? icon;
  final String category;
  final int layer;
  final bool base;
  final bool catalyst;
  final bool goal;
  final int? autoUnlockAt;

  String label(String lang) => lang == 'tr' ? nameTr : name;
}

/// `recipes.json` içeriğinin bellekteki hali.
class RecipeBook {
  RecipeBook._({
    required this.version,
    required this.items,
    required this.itemList,
    required this.recipes,
  });

  final String version;
  final Map<String, Item> items;
  final List<Item> itemList;
  final Map<String, String> recipes;

  List<Item> get baseItems => itemList.where((i) => i.base).toList();
  List<Item> get autoUnlocks =>
      itemList.where((i) => i.autoUnlockAt != null).toList();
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
          emoji: raw['emoji'] as String,
          icon: raw['icon'] as String?,
          category: raw['category'] as String,
          layer: layerOfCat[raw['category']] ?? 1,
          base: raw['base'] == true,
          catalyst: raw['catalyst'] == true,
          goal: raw['goal'] == true,
          autoUnlockAt: raw['auto_unlock_at'] as int?,
        ),
    ];
    return RecipeBook._(
      version: json['version'] as String,
      items: {for (final i in list) i.id: i},
      itemList: list,
      recipes: {
        for (final r in json['recipes'] as List)
          pairKey((r as Map)['a'] as String, r['b'] as String):
              r['result'] as String,
      },
    );
  }
}
