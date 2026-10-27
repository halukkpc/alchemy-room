// QA Aşama 1: tarif evreni bir graf olarak. Ham dosyanın tutarlılığı,
// ulaşılabilirlik, çıkmazlar, döngüler, kilitlenme, ipucunun doğruluğu ve
// Taş'a giden en kısa / en uzun yol. Sayılar qa/asama1_graf.md'ye, bütün
// çiftler qa/combinations.csv'ye yazılır.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

final raw =
    jsonDecode(File('recipes.json').readAsStringSync()) as Map<String, dynamic>;
final rawItems = [for (final i in raw['items'] as List) i as Map];
final rawRecipes = [for (final r in raw['recipes'] as List) r as Map];

final report = StringBuffer();
void say(String line) => report.writeln(line);

String trName(String id) => book.items[id]?.nameTr ?? '?$id';
Set<String> get baseIds => {for (final i in book.baseItems) i.id};
final goal = book.goal!.id;

/// Oyunun kurallarıyla, en az keşifle ulaşılan durum: tarifler (keşif sayısı
/// kilidiyle) ve sayı eşiğinde kendiliğinden açılanlar, artık bir şey
/// eklenmeyene kadar. [without] içindekiler hiç bulunmamış sayılır.
Set<String> fixpoint(Set<String> start, {Set<String> without = const {}}) {
  final s = {...start};
  for (var grew = true; grew;) {
    grew = false;
    for (final r in book.recipes.entries) {
      final res = r.value;
      if (s.contains(res) || without.contains(res)) continue;
      final min = book.items[res]!.craftMinFound;
      if (min != null && s.length < min) continue;
      final [a, b] = r.key.split('|');
      if (s.contains(a) && s.contains(b)) {
        s.add(res);
        grew = true;
      }
    }
    for (final i in book.autoUnlocks) {
      if (!without.contains(i.id) &&
          s.length >= i.autoUnlockAt! &&
          s.add(i.id)) {
        grew = true;
      }
    }
  }
  return s;
}

/// Bu oyunda şimdi yapılabilecek yeni keşifler: kilidi açık tarif sonuçları
/// ve eşiği geçilmiş kendiliğinden açılanlar.
Set<String> frontier(GameState g) => {
  for (final r in book.recipes.entries)
    if (!g.has(r.value) &&
        r.key.split('|').every(g.has) &&
        g.combine(r.key.split('|')[0], r.key.split('|')[1]) != null)
      r.value,
  for (final i in g.dueAutoUnlocks) i.id,
};

/// [id]'yi oyunun yaptığı gibi keşfeder: kendiliğinden açılanlar ayrıca açılır.
void step(GameState g, String id) {
  expect(g.discover(id), isTrue, reason: id);
  g.unlockDue();
}

void main() {
  tearDownAll(() {
    Directory('qa').createSync();
    File('qa/asama1_graf.md').writeAsStringSync(
      '# Aşama 1 – Tarif grafı (otomatik çıktı)\n\n'
      '`flutter test test/qa/graph_test.dart` üretir; elle düzenlemeyin.\n\n'
      '$report',
    );
  });

  test('ham dosya: yinelenen kimlik, bilinmeyen kimlik, çakışan çift yok', () {
    say('## Ham dosya\n');
    say(
      '- Öğe: ${rawItems.length}, tarif satırı: ${rawRecipes.length}, '
      'yüklenen tarif: ${book.recipes.length}',
    );

    final seenIds = <String>{};
    final dupIds = [
      for (final i in rawItems)
        if (!seenIds.add(i['id'] as String)) i['id'],
    ];
    say('- Yinelenen öğe kimliği: ${dupIds.isEmpty ? 'yok' : dupIds}');

    final unknown = [
      for (final r in rawRecipes)
        for (final k in ['a', 'b', 'result'])
          if (!seenIds.contains(r[k]))
            '${r['a']}+${r['b']}→${r['result']} ($k)',
    ];
    say(
      '- Var olmayan kimliğe işaret eden tarif: '
      '${unknown.isEmpty ? 'yok' : unknown}',
    );

    // Aynı sırasız çift birden çok kez: aynı sonuç gereksiz, farklı sonuç
    // çakışma (yüklemede sonuncusu sessizce kazanır). A+B ile B+A da burada.
    final byPair = <String, List<String>>{};
    for (final r in rawRecipes) {
      (byPair[RecipeBook.pairKey(r['a'] as String, r['b'] as String)] ??= [])
          .add('${r['a']}+${r['b']}→${r['result']}');
    }
    final multi = {
      for (final e in byPair.entries)
        if (e.value.length > 1) e.key: e.value,
    };
    say(
      '- Birden çok tanımlı çift (A+B / B+A dahil): '
      '${multi.isEmpty ? 'yok' : multi}',
    );

    final selfResult = [
      for (final r in rawRecipes)
        if (r['result'] == r['a'] || r['result'] == r['b'])
          '${r['a']}+${r['b']}→${r['result']}',
    ];
    say(
      '- Kendi girdisini veren tarif: '
      '${selfResult.isEmpty ? 'yok' : selfResult}',
    );

    final cats = {for (final c in raw['categories'] as List) c['id']};
    final badCat = [
      for (final i in rawItems)
        if (!cats.contains(i['category'])) i['id'],
    ];
    say(
      '- Tanımsız kategorili öğe (katmanı sessizce 1 olur): '
      '${badCat.isEmpty ? 'yok' : badCat}',
    );

    final badThreshold = [
      for (final i in book.itemList)
        for (final t in [i.autoUnlockAt, i.craftMinFound])
          if (t != null && (t < 1 || t >= book.total)) '${i.id}: $t',
    ];
    say(
      '- Ulaşılamaz eşik (≥ öğe sayısı): '
      '${badThreshold.isEmpty ? 'yok' : badThreshold}',
    );

    final missingIcon = [
      for (final i in book.itemList)
        if (i.icon != null && !File(i.icon!).existsSync()) '${i.id}: ${i.icon}',
    ];
    say(
      '- Dosyası olmayan görsel: '
      '${missingIcon.isEmpty ? 'yok' : missingIcon}',
    );

    expect(dupIds, isEmpty);
    expect(unknown, isEmpty);
    expect(multi, isEmpty);
    expect(selfResult, isEmpty);
    expect(badCat, isEmpty);
    expect(badThreshold, isEmpty);
    expect(missingIcon, isEmpty);
  });

  test('adlar: her dilde boş değil, kenar boşluğu yok, büyük/küçük harf '
      'duyarsız benzersiz', () {
    // Türkçede I/ı ve İ/i ayrı harfler; Dart'ın toLowerCase'i bunu bilmez.
    String fold(String s, String lang) =>
        (lang == 'tr' ? s.replaceAll('I', 'ı').replaceAll('İ', 'i') : s)
            .toLowerCase();
    final langs = {'tr', 'en', for (final i in book.itemList) ...i.names.keys};
    final problems = <String>[];
    for (final lang in langs) {
      final seen = <String, String>{};
      for (final i in book.itemList) {
        final name = i.label(lang);
        if (name.trim().isEmpty) problems.add('$lang/${i.id}: boş');
        if (name != name.trim() || name.contains('  ')) {
          problems.add('$lang/${i.id}: boşluk "$name"');
        }
        final prev = seen[fold(name, lang)];
        if (prev != null) problems.add('$lang: ${i.id} ile $prev aynı "$name"');
        seen[fold(name, lang)] = i.id;
      }
    }
    final longest = book.itemList
        .map((i) => i.nameTr)
        .reduce((a, b) => a.length >= b.length ? a : b);
    say('\n## Adlar\n');
    say(
      '- Diller: ${langs.length}; sorun: '
      '${problems.isEmpty ? 'yok' : problems}',
    );
    say('- En uzun Türkçe ad: "$longest" (${longest.length} harf)');
    expect(problems, isEmpty);
  });

  test('kilitlenme yok: oyunun her durumunda yeni bir keşif yapılabilir', () {
    // Kanıt: bir durumda hiçbir yeni keşif yapılamıyorsa o durum, temel
    // öğeleri içeren ve kurallarla büyümeyen bir kümedir. Kurallar yalnızca
    // eldekiler ve keşif sayısı arttıkça açılır (monoton); bu yüzden böyle
    // her küme en küçüğünü, temel öğelerden kurallarla ulaşılan sabit
    // noktayı içerir. O sabit nokta bütün öğelerse takılınan tek durum oyunun
    // tamamlanmış halidir.
    final least = fixpoint(baseIds);
    final missing = book.items.keys.where((id) => !least.contains(id));
    say('\n## Kilitlenme\n');
    say(
      '- Temel öğelerden kurallarla ulaşılan en küçük sabit nokta: '
      '${least.length}/${book.total} öğe. Eksik: '
      '${missing.isEmpty ? 'yok → hiçbir durumda takılma olmaz' : missing}',
    );
    expect(missing, isEmpty);
  });

  test('100 rastgele oyun: her adımda yeni keşif var, ipucu yapılabilir bir '
      'tarif önerir', () async {
    var minFrontier = 1 << 30;
    var minAt = '';
    var noHintSteps = 0, hintSteps = 0;
    final badHints = <String>{};
    for (var seed = 0; seed < 100; seed++) {
      final rnd = Random(seed);
      final g = await newGame();
      while (g.found.length < book.total) {
        final f = frontier(g);
        expect(
          f,
          isNotEmpty,
          reason:
              'seed $seed, ${g.found.length} keşifte '
              'takıldı',
        );
        if (f.length < minFrontier) {
          minFrontier = f.length;
          minAt = 'seed $seed, ${g.found.length}. öğede: $f';
        }
        final hint = g.findHint();
        if (hint == null) {
          noHintSteps++;
        } else {
          hintSteps++;
          if (g.combine(hint.a.id, hint.b.id) != hint.result.id) {
            badHints.add(
              'seed $seed, ${g.found.length} keşif: '
              '${hint.a.id}+${hint.b.id}→${hint.result.id}',
            );
          }
        }
        step(g, f.elementAt(rnd.nextInt(f.length)));
      }
      expect(g.won, isTrue);
    }
    say('\n## Rastgele oyunlar (100 seed)\n');
    say('- Takılma: yok. En dar an: $minFrontier seçenek ($minAt)');
    say(
      '- İpucu sorulan adım: ${hintSteps + noHintSteps}; "öneri yok" '
      'dönen: $noHintSteps',
    );
    say(
      '- Yapılamayan tarif öneren ipucu: '
      '${badHints.isEmpty ? 'yok' : badHints.take(10)}',
    );
    expect(badHints, isEmpty);
  });

  test('daraltan oyuncu: her adımda seçeneği en aza indireni seçse de '
      'takılmaz', () async {
    // Rastgele oyunların bulamayabileceği dar geçitler için açgözlü düşman.
    final g = await newGame();
    var minFrontier = 1 << 30, minAt = 0;
    var hintless = 0, longestHintless = 0;
    while (g.found.length < book.total) {
      final f = frontier(g);
      expect(f, isNotEmpty, reason: '${g.found.length} keşifte takıldı');
      if (f.length < minFrontier) {
        minFrontier = f.length;
        minAt = g.found.length;
      }
      // İpucu "öneri yok" derken oyuncu yalnızca sayı eşiğini bekleyebilir.
      if (g.findHint() == null) {
        longestHintless = max(longestHintless, ++hintless);
      } else {
        hintless = 0;
      }
      final pick = f.reduce((a, b) {
        int next(String id) {
          final s = {...g.found, id};
          return book.recipes.entries
              .where(
                (r) =>
                    !s.contains(r.value) && r.key.split('|').every(s.contains),
              )
              .length;
        }

        return next(a) <= next(b) ? a : b;
      });
      step(g, pick);
    }
    say('\n## Daraltan oyuncu\n');
    say(
      '- Takılma: yok. En dar an: $minFrontier seçenek, '
      '$minAt keşifteyken',
    );
    say('- İpucunun "öneri yok" dediği en uzun ardışık adım: $longestHintless');
    expect(g.won, isTrue);
  });

  test('Felsefe Taşı: en kısa ve en uzun yol', () async {
    // Kilitsiz en küçük tarif kümesi (yukarıdan sınır): her öğe için
    // girdilerinin kümeleri birleşince en küçük çıkan tarif seçilir.
    final need = <String, Set<String>>{for (final b in baseIds) b: {}};
    for (var better = true; better;) {
      better = false;
      for (final r in book.recipes.entries) {
        final [a, b] = r.key.split('|');
        final na = need[a], nb = need[b];
        if (na == null || nb == null) continue;
        final cand = {...na, ...nb, r.value};
        final cur = need[r.value];
        if (cur == null || cand.length < cur.length) {
          need[r.value] = cand;
          better = true;
        }
      }
    }
    final chain = need[goal]!;

    // Gerçek kurallarla en kısa: Taş zincirindekileri önce yapar; Kararma
    // kilidi beklerken zincir dışından keşif yapar.
    final g = await newGame();
    final order = <String>[];
    while (!g.won) {
      final f = frontier(g);
      final pick =
          f.where(chain.contains).firstOrNull ??
          f.where((id) => !book.items[id]!.opus && id != 'time').firstOrNull ??
          f.first;
      step(g, pick);
      order.add(pick);
    }
    final discoveries = g.found.length - baseIds.length;
    // Alt sınır: Kararma en az 50 öğe varken yapılır; ardından Ağartma,
    // Sarartma, Kızartma ve Taş en az birer keşif daha.
    final nigredoMin = book.items['nigredo']!.craftMinFound!;
    final lowerBound = nigredoMin + 5 - baseIds.length;

    // En uzun: Taş hiç yapılmadan bulunabilen her şey, sonra Taş.
    final withoutGoal = fixpoint(baseIds, without: {goal});
    final afterGoal = book.items.keys.where((id) => !withoutGoal.contains(id));
    final g2 = await newGame(found: [...withoutGoal]);
    expect(frontier(g2), contains(goal), reason: 'en sonda Taş yapılabilmeli');

    // Derinlik: aynı anda yapılabilenler bir tur sayılırsa kaçıncı turda.
    final depth = <String, int>{for (final b in baseIds) b: 0};
    for (var grew = true; grew;) {
      grew = false;
      for (final r in book.recipes.entries) {
        final [a, b] = r.key.split('|');
        if (depth[a] == null || depth[b] == null) continue;
        final d = max(depth[a]!, depth[b]!) + 1;
        if (depth[r.value] == null || d < depth[r.value]!) {
          depth[r.value] = d;
          grew = true;
        }
      }
    }
    final deepest = depth.entries.reduce((a, b) => a.value >= b.value ? a : b);

    say('\n## Felsefe Taşı yolları\n');
    say(
      '- Kilit olmasaydı en küçük tarif kümesi (üst sınır): ${chain.length} '
      'keşif: ${chain.map(trName).join(', ')}',
    );
    say(
      '- Gerçek kurallarla en kısa: $discoveries keşif (alt sınır '
      '$lowerBound${discoveries == lowerBound ? ', yani kesin en kısa' : ''}). '
      'Sıra: ${order.map(trName).join(' → ')}',
    );
    say(
      '- En uzun: Taş\'tan önce ${withoutGoal.length - baseIds.length} '
      'keşif, Taş ${withoutGoal.length - baseIds.length + 1}. keşif',
    );
    say(
      '- Yalnızca Taş\'tan sonra yapılabilenler (oyun sonu içeriği): '
      '${afterGoal.where((id) => id != goal).map(trName).join(', ')}',
    );
    say(
      '- Taş\'ın derinliği: ${depth[goal]} tur; en derin öğe '
      '${trName(deepest.key)} (${deepest.value} tur)',
    );
    expect(g.won, isTrue);
    expect(discoveries, greaterThanOrEqualTo(lowerBound));
  });

  test('graf yapısı: çıkmazlar, tek tarifliler, döngüler', () {
    final usedAsInput = {for (final k in book.recipes.keys) ...k.split('|')};
    final deadEnds = [
      for (final i in book.itemList)
        if (!usedAsInput.contains(i.id)) i,
    ];
    final singleRecipe = [
      for (final i in book.itemList)
        if (!i.base && book.recipesFor(i.id).length == 1) i,
    ];
    final baseAsResult = [
      for (final r in book.recipes.entries)
        if (baseIds.contains(r.value)) '${r.key}→${r.value}',
    ];

    // Tarjan: öğe → girdisi olduğu tariflerin sonuçları.
    final edges = <String, Set<String>>{};
    for (final r in book.recipes.entries) {
      for (final id in r.key.split('|')) {
        (edges[id] ??= {}).add(r.value);
      }
    }
    var index = 0;
    final idx = <String, int>{}, low = <String, int>{};
    final stack = <String>[], onStack = <String>{};
    final sccs = <List<String>>[];
    void visit(String v) {
      idx[v] = low[v] = index++;
      stack.add(v);
      onStack.add(v);
      for (final w in edges[v] ?? const <String>{}) {
        if (!idx.containsKey(w)) {
          visit(w);
          low[v] = min(low[v]!, low[w]!);
        } else if (onStack.contains(w)) {
          low[v] = min(low[v]!, idx[w]!);
        }
      }
      if (low[v] == idx[v]) {
        final c = <String>[];
        String w;
        do {
          w = stack.removeLast();
          onStack.remove(w);
          c.add(w);
        } while (w != v);
        if (c.length > 1) sccs.add(c);
      }
    }

    for (final v in book.items.keys) {
      if (!idx.containsKey(v)) visit(v);
    }
    sccs.sort((a, b) => b.length - a.length);

    say('\n## Graf yapısı\n');
    say(
      '- Hiçbir tarife girmeyen (çıkmaz) öğe: ${deadEnds.length}: '
      '${deadEnds.map((i) => i.nameTr).join(', ')}',
    );
    say(
      '- Tek tarifle yapılan öğe: ${singleRecipe.length}'
      '${singleRecipe.isEmpty ? '' : ': ${singleRecipe.map((i) => i.nameTr).join(', ')}'}',
    );
    say(
      '- Sonucu temel öğe olan tarif: '
      '${baseAsResult.isEmpty ? 'yok' : baseAsResult}',
    );
    say(
      '- Döngü (birbirini yapan öğe grupları): ${sccs.length} grup; en '
      'büyüğü ${sccs.isEmpty ? 0 : sccs.first.length} öğe. Keşif bir küme '
      'olduğu için döngüler sonsuz döngü yaratmaz; yalnızca zaten bilinen '
      'sonucu verir.',
    );
    expect(baseAsResult, isEmpty);
  });

  test('N×N: bütün sırasız çiftler CSV\'ye; her iki yön aynı sonuç', () {
    final ids = book.items.keys.toList();
    String q(String s) => '"${s.replaceAll('"', '""')}"';
    final out = StringBuffer('﻿a,b,a_tr,b_tr,sonuc,sonuc_tr,kilit\n');
    var rows = 0, hits = 0;
    final asym = <String>[];
    for (var i = 0; i < ids.length; i++) {
      for (var j = i; j < ids.length; j++) {
        final a = ids[i], b = ids[j];
        final r = book.combine(a, b);
        if (book.combine(b, a) != r) asym.add('$a+$b');
        final lock = r == null ? null : book.items[r]!.craftMinFound;
        out.writeln(
          [
            a,
            b,
            q(trName(a)),
            q(trName(b)),
            r ?? '',
            r == null ? '' : q(trName(r)),
            lock == null ? '' : 'en az $lock keşif',
          ].join(','),
        );
        rows++;
        if (r != null) hits++;
      }
    }
    Directory('qa').createSync();
    File('qa/combinations.csv').writeAsStringSync(out.toString());
    say('\n## N×N tarama\n');
    say(
      '- ${ids.length} öğe → $rows sırasız çift (kendisiyle dahil); sonuç '
      'veren $hits (%${(100 * hits / rows).toStringAsFixed(2)}). '
      'A+B ≠ B+A: ${asym.isEmpty ? 'yok' : asym}',
    );
    expect(asym, isEmpty);
    expect(hits, book.recipes.length);
  });
}
