// Metinler: çeviriler, Türkçe büyük/küçük harf, arama ve sıralama.
import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/models.dart';
import 'package:alchemy_room/strings.dart';
import 'package:alchemy_room/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('bütün diller aynı metin anahtarlarına sahip ve boş metin yok', () {
    final keys = translations('tr').keys.toSet();
    for (final lang in languageNames.keys) {
      expect(translations(lang).keys.toSet(), keys, reason: lang);
      expect(
        translations(lang).entries
            .where((e) => e.value.trim().isEmpty)
            .map((e) => e.key),
        isEmpty,
        reason: lang,
      );
    }
    // Kodda adıyla kurulan anahtarlar (kategori, katman, evre) da var olmalı.
    for (final lang in languageNames.keys) {
      final keys = translations(lang).keys.toSet();
      expect(
        [
          for (final c in book.categories) 'cat.$c',
          for (var i = 0; i <= book.layerCount; i++) 'layer.$i',
          for (final o in book.opus) 'opus.${o.id}',
        ].where((k) => !keys.contains(k)),
        isEmpty,
        reason: lang,
      );
    }
  });

  test('arama Türkçe I/ı harflerini eşler', () {
    for (final q in ['ışık', 'IŞIK', 'Işık', 'işik']) {
      expect(searchKey('Light Işık').contains(searchKey(q)), isTrue, reason: q);
    }
    expect(searchKey('Hayat İksiri').contains(searchKey('iksir')), isTrue);
    expect(searchKey('Iron Demir').contains(searchKey('iron')), isTrue);
  });

  test('büyük harf dile göre: Türkçede i → İ, ı → I', () {
    expect(upper('tr', 'Ses ve his'), 'SES VE HİS');
    expect(upper('tr', 'Işık ve İksir'), 'IŞIK VE İKSİR');
    expect(upper('en', 'Iron fire'), 'IRON FIRE');
  });

  test('Yunanca büyük harfte vurgu kalkar', () {
    expect(upper('el', 'Ρυθμίσεις ήχου'), 'ΡΥΘΜΙΣΕΙΣ ΗΧΟΥ');
    expect(upper('el', 'ΐ ΰ'), 'Ϊ Ϋ');
  });

  test('arama vurguları yok sayar, Türkçe harfleri ayırır', () {
    expect(searchKey('Café Νερό').contains(searchKey('cafe νερο')), isTrue);
    expect(searchKey('Ёлка').contains(searchKey('елка')), isTrue);
    expect(searchKey('Şarap').contains(searchKey('sarap')), isFalse);
    // Japonca evre adlarındaki görünmez birleştirici aramayı bozmaz.
    expect(searchKey('黄\u2060化').contains(searchKey('黄化')), isTrue);
  });

  test('A–Z: Türkçe harfler kendi yerinde sıralanır', () {
    final words = ['Zaman', 'Çamur', 'Işık', 'İnsan', 'Hava', 'Şarap', 'Su'];
    words.sort((a, b) => compareText('tr', a, b));
    expect(words, ['Çamur', 'Hava', 'Işık', 'İnsan', 'Su', 'Şarap', 'Zaman']);
    final en = ['water', 'Air', 'fire', 'Earth'];
    en.sort((a, b) => compareText('en', a, b));
    expect(en, ['Air', 'Earth', 'fire', 'water']);
    final fr = ['Été', 'eau', 'Fer', 'école'];
    fr.sort((a, b) => compareText('fr', a, b));
    expect(fr, ['eau', 'école', 'Été', 'Fer']);
  });

  test('tema emoji fontunu yedek yapmaz (boşluklar ondan çizilmesin)', () {
    final t = buildTheme().textTheme;
    for (final style in [t.bodyMedium!, t.bodyLarge!, t.titleMedium!]) {
      expect(style.fontFamilyFallback ?? const [], isNot(contains(emojiFont)));
    }
  });

  test('yer tutucular ({n} gibi) her dilde aynı', () {
    final slot = RegExp(r'\{\w+\}');
    Set<String> slots(String text) =>
        slot.allMatches(text).map((m) => m[0]!).toSet();
    for (final lang in languageNames.keys) {
      for (final e in translations('tr').entries) {
        expect(
          slots(tr(lang, e.key)),
          slots(e.value),
          reason: '$lang/${e.key}',
        );
      }
    }
  });

  test('öğe adlarında baştaki/sondaki ya da çift boşluk yok', () {
    for (final lang in languageNames.keys) {
      for (final i in book.itemList) {
        final name = i.label(lang);
        expect(name, name.trim(), reason: '$lang/${i.id}');
        expect(name.contains('  '), isFalse, reason: '$lang/${i.id}');
      }
    }
  });

  /// Envanter ve ansiklopedi aramasının bir öğede baktığı metin.
  String haystack(Item i, String lang) =>
      searchKey('${i.name} ${i.nameTr} ${i.label(lang)} ${i.sortKey(lang)}');

  test('her dilde her öğe büyük ya da küçük harfle yazılan adıyla bulunur', () {
    for (final lang in languageNames.keys) {
      for (final i in book.itemList) {
        final name = i.label(lang).replaceAll('⁠', '');
        for (final q in [upper(lang, name), lowerText(lang, name)]) {
          expect(
            haystack(i, lang).contains(searchKey(q)),
            isTrue,
            reason: '$lang/${i.id}: "$q"',
          );
        }
      }
    }
  });

  test('Yunanca: büyük harf, vurgusuz ve son sigma ile arama', () {
    expect(searchKey('Νερό').contains(searchKey('ΝΕΡΟ')), isTrue);
    expect(searchKey('Ατμός').contains(searchKey('ατμοσ')), isTrue);
    expect(searchKey('ΑΤΜΟΣ').contains(searchKey('ατμός')), isTrue);
  });

  test('Japonca: hiragana yazarken uzatma işaretli katakana ad bulunur', () {
    // Klavye "bi-ru" için dönüştürmeden önce "びーる" yazar; arama anlık.
    for (final (id, q) in [('beer', 'びーる'), ('golem', 'ごーれむ')]) {
      expect(
        haystack(book.items[id]!, 'ja').contains(searchKey(q)),
        isTrue,
        reason: '$id: $q',
      );
    }
    // Katakana yazınca da bulunur.
    expect(
      haystack(book.items['beer']!, 'ja').contains(searchKey('ビー')),
      isTrue,
    );
  });

  testWidgets('oyun açıkken dil değişince ekran ve A–Z sırası yenilenir', (
    tester,
  ) async {
    final game = await newGame(found: ['steam']);
    game.update(sort: SortOrder.az);
    await openCraft(tester, game);

    List<String> order() {
      final ids = ['air', 'earth', 'fire', 'water'];
      Offset at(String id) =>
          tester.getCenter(find.byKey(ValueKey('chip-$id')));
      return ids..sort((a, b) {
        // Ray yatay kayar: sıra sütun sütun ilerler.
        final d = at(a).dx.compareTo(at(b).dx);
        return d != 0 ? d : at(a).dy.compareTo(at(b).dy);
      });
    }

    expect(order(), [
      'fire',
      'air',
      'water',
      'earth',
    ]); // Ateş, Hava, Su, Toprak
    game.update(lang: 'en');
    await tester.pumpAndSettle();
    expect(order(), ['air', 'earth', 'fire', 'water']);
    expect(find.text('FIRE'), findsOneWidget);
    expect(find.text('ATEŞ'), findsNothing);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(upper('en', tr('en', 'continue'))),
      findsOneWidget,
    );
    expect(
      find.textContaining(upper('tr', tr('tr', 'continue'))),
      findsNothing,
    );
  });

  test('metindeki yer tutucular doldurulur', () async {
    final game = await newGame();
    expect(game.t('hintLeft', {'n': 2}), 'Kalan ipucu: 2');
    expect(
      game.t('hintNext', {'n': 3, 'm': GameState.hintEvery}),
      'Yeni hak: 3/${GameState.hintEvery} keşif',
    );
    expect(game.t('hintLeft'), contains('{n}'), reason: 'değer yoksa dokunmaz');
  });
}
