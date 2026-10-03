// Metinler: çeviriler, Türkçe büyük/küçük harf, arama ve sıralama.
import 'package:alchemy_room/strings.dart';
import 'package:alchemy_room/theme.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('iki dil aynı metin anahtarlarına sahip', () {
    expect(translations('en').keys.toSet(), translations('tr').keys.toSet());
    // Kodda adıyla kurulan anahtarlar (kategori, katman, evre) da var olmalı.
    for (final lang in languageNames.keys) {
      final keys = translations(lang).keys.toSet();
      expect(
        [
          for (final c in book.categories) 'cat.$c',
          for (var i = 0; i <= 6; i++) 'layer.$i',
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

  test('A–Z: Türkçe harfler kendi yerinde sıralanır', () {
    final words = ['Zaman', 'Çamur', 'Işık', 'İnsan', 'Hava', 'Şarap', 'Su'];
    words.sort((a, b) => compareText('tr', a, b));
    expect(words, ['Çamur', 'Hava', 'Işık', 'İnsan', 'Su', 'Şarap', 'Zaman']);
    final en = ['water', 'Air', 'fire', 'Earth'];
    en.sort((a, b) => compareText('en', a, b));
    expect(en, ['Air', 'Earth', 'fire', 'water']);
  });

  test('tema emoji fontunu yedek yapmaz (boşluklar ondan çizilmesin)', () {
    final t = buildTheme().textTheme;
    for (final style in [t.bodyMedium!, t.bodyLarge!, t.titleMedium!]) {
      expect(style.fontFamilyFallback ?? const [], isNot(contains(emojiFont)));
    }
  });
}
