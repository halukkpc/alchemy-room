// Tarif kitabı, ansiklopedi ve emoji fontu: oyun verisinin tutarlılığı.
import 'dart:convert';
import 'dart:io';

import 'package:alchemy_room/models.dart';
import 'package:alchemy_room/strings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('tarif kitabı yüklenir, tarifler sıradan bağımsızdır', () {
    expect(book.total, greaterThan(300));
    expect(
      book.baseItems.map((i) => i.id),
      containsAll(['air', 'earth', 'fire', 'water']),
    );
    expect(book.combine('fire', 'water'), 'steam');
    expect(book.combine('water', 'fire'), 'steam');
    expect(book.combine('air', 'air'), 'wind');
  });

  test('tüm tarifler geçerli öğelere işaret eder', () {
    for (final r in book.recipes.entries) {
      for (final id in [...r.key.split('|'), r.value]) {
        expect(
          book.items.containsKey(id),
          isTrue,
          reason: '$id bulunamadı (${r.key})',
        );
      }
    }
  });

  test('aynı çift iki kez tanımlanmaz', () {
    // Kitap yüklenirken sonraki tarif öncekini sessizce ezer; ham dosyaya bak.
    final raw = jsonDecode(
      File('recipes.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final seen = <String>{};
    final dups = [
      for (final r in raw['recipes'] as List)
        if (!seen.add(RecipeBook.pairKey(r['a'] as String, r['b'] as String)))
          '${r['a']}+${r['b']}',
    ];
    expect(dups, isEmpty);
  });

  test('hiçbir tarif kendi girdisini vermez', () {
    for (final r in book.recipes.entries) {
      expect(r.key.split('|'), isNot(contains(r.value)), reason: r.key);
    }
  });

  test('her öğeye başlangıç öğelerinden ulaşılır', () {
    // Zamanla açılanlar eşik geçince kendiliğinden gelir.
    final known = {
      ...book.baseItems.map((i) => i.id),
      ...book.autoUnlocks.map((i) => i.id),
    };
    for (var grew = true; grew;) {
      grew = false;
      for (final r in book.recipes.entries) {
        if (r.key.split('|').every(known.contains) && known.add(r.value)) {
          grew = true;
        }
      }
    }
    expect(book.items.keys.where((id) => !known.contains(id)), isEmpty);
  });

  /// Temel öğelerden oyun sırasıyla ulaşılan öğeler: zamanla açılanlar sayı
  /// eşiğe gelince eklenir. [without] verilirse o öğe hiç bulunmamış sayılır.
  Set<String> reachable({String? without}) {
    final known = {...book.baseItems.map((i) => i.id)};
    for (var grew = true; grew;) {
      grew = false;
      for (final r in book.recipes.entries) {
        if (r.value != without &&
            r.key.split('|').every(known.contains) &&
            known.add(r.value)) {
          grew = true;
        }
      }
      for (final i in book.autoUnlocks) {
        // Bir evre çıkarılınca evrelerin kendiliğinden açılması ayrıca, eşik
        // sırasıyla denetlenir; burada yalnızca tarifler sayılır.
        if (without != null && i.opus) continue;
        if (i.id != without &&
            known.length >= i.autoUnlockAt! &&
            known.add(i.id)) {
          grew = true;
        }
      }
    }
    return known;
  }

  test('zamanla açılma eşikleri dahil oyun sırasıyla her öğeye ulaşılır', () {
    // Eşikler gerçekten aşılabilmeli; yoksa oyuncu ipucusuz takılır.
    final known = reachable();
    expect(book.items.keys.where((id) => !known.contains(id)), isEmpty);
  });

  test('Büyük Eser evreleri sırayla gelir: her evre öncekini gerektirir', () {
    // Kürede halkalar bulunan evre sayısına göre dolar; evre atlanırsa
    // bulunmamış evrenin halkası dolu görünür.
    final opus = book.opus;
    for (var k = 1; k < opus.length; k++) {
      expect(
        reachable(without: opus[k - 1].id),
        isNot(contains(opus[k].id)),
        reason:
            '${opus[k].id}, ${opus[k - 1].id} olmadan yapılabiliyor: '
            '${book.recipesFor(opus[k].id)}',
      );
    }
    final at = [for (final i in opus) i.autoUnlockAt ?? 1 << 30];
    expect(at, orderedEquals([...at]..sort()), reason: 'eşikler artan');
  });

  test('her dilde öğe adları benzersiz', () {
    for (final lang in languageNames.keys) {
      final seen = <String, String>{};
      for (final i in book.itemList) {
        final name = searchKey(i.label(lang));
        expect(
          seen[name],
          isNull,
          reason: '$lang: ${i.id} ile ${seen[name]} aynı adda',
        );
        seen[name] = i.id;
      }
    }
  });

  test('başlangıç ve zamanla açılanlar dışında her öğenin iki tarifi var', () {
    final thin = [
      for (final i in book.itemList)
        if (!i.base &&
            i.autoUnlockAt == null &&
            book.recipesFor(i.id).length < 2)
          i.id,
    ];
    expect(thin, isEmpty);
  });

  test('tarif dizinleri: bir öğeyi veren ve onun girdiği tarifler', () {
    expect(book.recipesFor('steam'), contains(('fire', 'water')));
    expect(book.usesOf('fire'), contains(('water', 'steam')));
    expect(book.usesOf('water'), contains(('fire', 'steam')));
    // Kendisiyle birleşen öğe kendi listesinde bir kez görünür
    expect(book.usesOf('air').where((u) => u == ('air', 'wind')).length, 1);
  });

  test('Büyük Eser: beş öğe, sırayla ve Taş en sonda', () {
    expect(book.opus.map((i) => i.id), [
      'nigredo',
      'albedo',
      'citrinitas',
      'rubedo',
      'philosopher_stone',
    ]);
    expect(book.goal, book.opus.last);
  });

  test('emojiler benzersiz ve boş değil', () {
    final seen = <String, String>{};
    for (final i in book.itemList) {
      expect(i.emoji.trim(), isNotEmpty, reason: i.id);
      expect(
        seen.containsKey(i.emoji),
        isFalse,
        reason: '${i.id} ile ${seen[i.emoji]} aynı emojiyi kullanıyor',
      );
      seen[i.emoji] = i.id;
    }
  });

  test('emoji fontu tüm öğe emojilerini içerir', () {
    // Font kullanılan emojilere indirildi (tool/subset_emoji.py). Yeni bir
    // emoji eklenip betik çalıştırılmazsa o öğe boş halka olarak görünür.
    final cmap = fontCodepoints(
      File('assets/fonts/NotoColorEmoji-Regular.ttf').readAsBytesSync(),
    );
    expect(cmap, isNotEmpty);
    const joiners = {0x200D, 0xFE0F, 0xFE0E};
    final missing = [
      for (final i in book.itemList)
        for (final c in i.emoji.runes)
          if (c > 0x7F && !joiners.contains(c) && !cmap.contains(c))
            '${i.id} U+${c.toRadixString(16).toUpperCase()}',
    ];
    expect(missing, isEmpty, reason: 'python tool/subset_emoji.py çalıştır');
  });

  test('her öğenin her dilde adı var', () {
    for (final lang in languageNames.keys) {
      final missing = book.itemList.where(
        (i) => switch (lang) {
          'tr' || 'en' => i.label(lang).trim().isEmpty,
          _ => i.names[lang]?.trim().isNotEmpty != true,
        },
      );
      expect(missing.map((i) => i.id), isEmpty, reason: lang);
    }
  });

  test('Japonca sıralama okunuşları: her öğede, yalnızca hiragana', () {
    // ゔ ve ー kod sırasında yanlış yere düşer; okunuşta kullanılmaz.
    final kana = RegExp('^[ぁ-ん]+\$');
    expect(
      book.itemList
          .where((i) => !kana.hasMatch(i.sortKeys['ja'] ?? ''))
          .map((i) => i.id),
      isEmpty,
    );
    final az = [book.items['water']!, book.items['air']!, book.items['fire']!]
      ..sort((a, b) => compareText('ja', a.sortKey('ja'), b.sortKey('ja')));
    expect(az.map((i) => i.label('ja')), ['空気', '火', '水']); // く, ひ, み
  });

  test('ansiklopedi kayıtları geçerli öğelere ait ve her dilde dolu', () {
    // Her öğenin bir sayfası olmalı
    expect(
      book.itemList
          .where((i) => lore.text(i.id, 'tr') == null)
          .map((i) => i.id),
      isEmpty,
    );
    for (final id in lore.ids) {
      expect(book.items.containsKey(id), isTrue, reason: '$id öğe değil');
      for (final lang in languageNames.keys) {
        expect(lore.text(id, lang)?.trim(), isNotEmpty, reason: '$id/$lang');
      }
    }
  });

  test('simya rehberi: her dilde aynı başlık ve madde sayısı, boş değil', () {
    final tr = lore.guide('tr');
    expect(tr, isNotEmpty);
    for (final lang in languageNames.keys) {
      final other = lore.guide(lang);
      expect(other.length, tr.length, reason: lang);
      for (final (i, s) in other.indexed) {
        expect(s.title.trim(), isNotEmpty, reason: lang);
        expect(s.items.length, tr[i].items.length, reason: '$lang ${s.title}');
        expect(s.items.every((m) => m.trim().isNotEmpty), isTrue);
      }
    }
  });

  test('ansiklopedi uygulamanın yükleme yolundan (paket) okunur', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final loaded = await Lore.load();
    expect(loaded.guide('tr').length, lore.guide('tr').length);
    expect(loaded.text('air', 'tr'), isNotNull);
  });

  test('yayınlanmış öğe kimlikleri kaybolmaz (silinirse ya da değişirse '
      '"renamed" içine yazılmalı)', () {
    // Oyuncuların kayıtlarında bu kimlikler var. Yeni öğe eklenince bu
    // listeye de eklenir; listeden çıkarılmaz.
    final released = (jsonDecode(
      File('test/data/released_ids.json').readAsStringSync(),
    ) as List).cast<String>();
    expect(
      released.where((id) => !book.items.containsKey(book.renamed[id] ?? id)),
      isEmpty,
    );
    for (final MapEntry(key: old, value: now) in book.renamed.entries) {
      expect(book.items.containsKey(now), isTrue, reason: '$old → $now');
      expect(book.items.containsKey(old), isFalse, reason: old);
    }
  });

  test('katman sayısı kategorilerden gelir', () {
    expect(book.layerCount, 6);
  });
}
