// QA Aşama 3: kayıt sistemine saldırı. Bilerek bozulmuş kayıtlar, yazma
// hataları, yazma sırasında ölen uygulama ve elle düzenlenmiş kayıtlar.
// Her durumun sonucu qa/asama3_kayit.md'ye yazılır.
import 'dart:async';
import 'dart:convert';

import 'package:alchemy_room/game_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Yalnızca testte: yazmanın başarısız olduğu ya da yarıda kaldığı depo.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/types.dart';

import '../helpers.dart';
import 'report.dart';

const key = 'simya.v1';

final rows = <String>[];

/// Orta yerinde bir oyunun gerçek kaydı: ilk 120 tarif sonucu.
Future<String> midGameSave() async {
  final g = await newGame();
  for (final r in book.recipes.entries) {
    if (g.found.length >= 120) break;
    final [a, b] = r.key.split('|');
    if (g.has(a) && g.has(b)) g.discover(r.value);
  }
  g.useHint();
  g.update(lang: 'de', sound: false);
  return (await SharedPreferences.getInstance()).getString(key)!;
}

/// [saved] ile açılan oyunun sonucu: çöktü mü, ne kadarı kurtarıldı, bozuk
/// kayıt ilk kayıtta silindi mi.
class Outcome {
  Outcome(this.error, this.game, this.found, this.rawKept);
  final Object? error;
  final GameState? game;
  final int found;

  /// Oyuncu bir şey yaptıktan sonra bozuk kaydın metni hâlâ bir yerde mi.
  final bool rawKept;
  bool get crashed => error != null;
}

Future<Outcome> open(Map<String, Object> saved) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();
  try {
    final g = GameState(book, prefs);
    final raw = saved[key];
    // Oyuncu ilk birleştirmeyi yapar: kayıt yeniden yazılır.
    g.discover(book.combine('fire', 'water')!);
    final kept =
        raw == null ||
        prefs.getKeys().any((k) => '${prefs.get(k)}'.contains('$raw'));
    return Outcome(null, g, g.found.length, kept);
  } catch (e) {
    return Outcome(e, null, 0, true);
  }
}

void row(String name, Outcome o, String note) => rows.add(
  '| $name | ${o.crashed ? '**ÇÖKTÜ** `${o.error}`' : 'hayır'} | '
  '${o.crashed ? '-' : o.found} | ${o.rawKept ? 'evet' : 'hayır'} | $note |',
);

void main() {
  late String mid;
  late int midFound;

  /// Bozulmamış orta oyun kaydı açılıp bir birleştirme yapılınca keşif sayısı;
  /// kurtarılan kayıtlar buna eşit olmalı.
  late int clean;
  setUpAll(() async {
    mid = await midGameSave();
    midFound = (jsonDecode(mid)['found'] as List).length;
    clean = (await open({key: mid})).found;
  });

  tearDownAll(() {
    writeReport(
      'qa/asama3_kayit.md',
      '# Aşama 3 – Kayıt saldırısı (otomatik çıktı)\n\n'
          '`flutter test test/qa/save_attack_test.dart --dart-define=QA_REPORT=true` üretir. "Keşif": açılıp '
          'bir birleştirme yapıldıktan sonraki keşif sayısı (yeni oyun = 5). '
          '"Bozuk kayıt duruyor": ilk kayıttan sonra eski metin hâlâ depoda mı.\n\n'
          '| Durum | Çöktü | Keşif | Bozuk kayıt duruyor | Not |\n'
          '|---|---|---|---|---|\n'
          '${rows.join('\n')}\n',
    );
  });

  group('bozuk kayıt kataloğu', () {
    Map<String, Object?> d() =>
        Map<String, Object?>.from(jsonDecode(mid) as Map);
    String enc(Map<String, Object?> m) => jsonEncode(m);

    test(
      'kök düzeyi bozuk: boş, boşluk, null, dizi, sayı, BOM, iç içe',
      () async {
        final cases = {
          'boş metin': '',
          'yalnızca boşluk': '   \n',
          'null': 'null',
          'dizi': '[]',
          'sayı': '42',
          'BOM + geçerli kayıt': '﻿$mid',
          'iç içe 100 bin dizi': '${'[' * 100000}${']' * 100000}',
          'aynı anahtar iki kez (son kazanır)': mid.replaceFirst(
            '{',
            '{"found":["fire"],',
          ),
        };
        for (final e in cases.entries) {
          final o = await open({key: e.value});
          row(e.key, o, '');
          expect(o.crashed, isFalse, reason: e.key);
          expectSaneGame(o.game!);
        }
      },
    );

    test('yarım yazılmış JSON: gerçek kaydın her uzunluktaki başı', () async {
      var crashes = 0, lostAll = 0, kept = 0;
      for (var n = 0; n < mid.length; n++) {
        final o = await open({key: mid.substring(0, n)});
        if (o.crashed) crashes++;
        if (o.found <= 5) lostAll++;
        if (o.rawKept) kept++;
        if (!o.crashed) expectSaneGame(o.game!);
      }
      rows.add(
        '| yarım JSON (${mid.length} kesim noktası, gerçek kayıt $midFound '
        'keşif) | $crashes kez | $lostAll kesimde ilerlemenin tamamı gitti | '
        '$kept kesimde | kesik kayıttan hiçbir şey kurtarılmıyor |',
      );
      expect(crashes, 0);
    });

    test('alan tipleri yanlış', () async {
      final cases =
          <String, Map<String, Object?> Function(Map<String, Object?>)>{
            'found metin': (m) => m..['found'] = 'fire',
            'found nesne': (m) => m..['found'] = {'a': 'fire'},
            'found içinde sayı/null/dizi karışık': (m) =>
                m..['found'] = [...m['found'] as List, 1, null, [], 'steam'],
            'fresh sayı': (m) => m..['fresh'] = 7,
            'hints dizi': (m) => m..['hints'] = [1, 2],
            'charges metin "3"': (m) => m..['hints'] = {'charges': '3'},
            'charges 3.0 (ondalık)': (m) => m..['hints'] = {'charges': 3.0},
            'adFree "true" metin': (m) => m..['adFree'] = 'true',
            'adFree 1': (m) => m..['adFree'] = 1,
            'settings null': (m) => m..['settings'] = null,
            'lang "İ"': (m) => m..['settings'] = {'lang': 'İ'},
            'lang emoji': (m) => m..['settings'] = {'lang': '🇹🇷'},
            'size "xl", haptic "max"': (m) =>
                m..['settings'] = {'size': 'xl', 'haptic': 'max'},
          };
      for (final e in cases.entries) {
        final o = await open({key: enc(e.value(d()))});
        final note = switch (e.key) {
          'charges 3.0 (ondalık)' => 'hak: ${o.game?.hintCharges}',
          'adFree "true" metin' || 'adFree 1' => 'adFree: ${o.game?.adFree}',
          _ => '',
        };
        row(e.key, o, note);
        expect(o.crashed, isFalse, reason: e.key);
        expectSaneGame(o.game!);
      }
    });

    test('found içindeki tek bozuk girdi geri kalanı götürmez', () async {
      final m = d()..['found'] = [...d()['found'] as List, 42, null, 'nope'];
      final o = await open({key: enc(m)});
      expect(o.found, clean, reason: 'geçerli kimlikler korunmalı');
    });

    test('uç sayılar ve tekrarlar', () async {
      final cases =
          <String, Map<String, Object?> Function(Map<String, Object?>)>{
            'charges -5': (m) => m..['hints'] = {'charges': -5},
            'charges 2^62': (m) => m..['hints'] = {'charges': 1 << 62},
            'charges 1e30': (m) => m..['hints'] = {'charges': 1e30},
            'progress 999': (m) =>
                m..['hints'] = {'charges': 1, 'progress': 999},
            'opusShown -3': (m) => m..['opusShown'] = -3,
            'opusShown 99': (m) => m..['opusShown'] = 99,
            'adsSinceOffer -1': (m) => m..['adsSinceOffer'] = -1,
            'steam 10.000 kez': (m) => m
              ..['found'] = [
                'fire',
                'water',
                for (var i = 0; i < 10000; i++) 'steam',
              ],
            'yalnızca var olmayan kimlikler': (m) =>
                m..['found'] = ['x1', 'x2', 'ateş', '🔥', 'fire '],
            'Türkçe/emoji kimlik ve tek vekil karakter': (m) =>
                m..['found'] = ['çağrı', 'İSTANBUL', '🔥💧', '\ud83d', 'fire'],
          };
      for (final e in cases.entries) {
        final o = await open({key: enc(e.value(d()))});
        final g = o.game;
        row(
          e.key,
          o,
          g == null
              ? ''
              : 'hak ${g.hintCharges}, ilerleme ${g.hintProgress}, '
                    'evre gösterildi ${g.opusShown}',
        );
        expect(o.crashed, isFalse, reason: e.key);
        expectSaneGame(g!);
      }
    });

    test('sürüm: kayıtta sürüm alanı yok; gelecekteki biçim', () async {
      final cases = {
        'version 999 (gelecek)': enc(d()..['version'] = 999),
        'version -1 (çok eski)': enc(d()..['version'] = -1),
        'gelecekteki sarmalanmış biçim {v:2,data:{…}}': jsonEncode({
          'v': 2,
          'data': d(),
        }),
        'gelecekteki alan adı (found → items)': enc(() {
          final m = d();
          return m..['items'] = m.remove('found');
        }()),
      };
      for (final e in cases.entries) {
        final o = await open({key: e.value});
        row(
          e.key,
          o,
          o.found > 5
              ? 'ilerleme okundu'
              : 'ilerleme okunmadı, üzerine yazıldı',
        );
        expect(o.crashed, isFalse, reason: e.key);
      }
    });

    test('bozuk kodlama: UTF-8 baytları Latin-1 okunmuş (mojibake)', () async {
      final m = d()..['settings'] = {'lang': 'tr', 'x': 'ışığğüçö 🔥'};
      final bad = latin1.decode(utf8.encode(enc(m)), allowInvalid: true);
      final o = await open({key: bad});
      row('mojibake (Türkçe + emoji)', o, 'keşif ${o.found}/$midFound');
      expect(o.crashed, isFalse);
      expect(o.found, clean, reason: 'yalnızca ASCII alanlar etkilenir');
    });

    test('depoda yanlış tipte değer: kayıt sayı, liste; reklamsız anahtarı '
        'metin', () async {
      final cases = <String, Map<String, Object>>{
        'simya.v1 sayı': {key: 42},
        'simya.v1 metin listesi': {
          key: ['{"found":[]}'],
        },
        'simya.v1 bool': {key: true},
        'simya.adFree metin "true"': {key: mid, 'simya.adFree': 'true'},
        'simya.adFree sayı 1': {key: mid, 'simya.adFree': 1},
      };
      for (final e in cases.entries) {
        final o = await open(e.value);
        row(e.key, o, '');
        expect(o.crashed, isFalse, reason: '${e.key}: ${o.error}');
      }
    });

    test('bozuk kayıt kurtarılamayınca silinmeden saklanır', () async {
      // Oyuncu bilgilendirilemiyorsa en azından veri geri getirilebilmeli.
      final o = await open({key: mid.substring(0, mid.length ~/ 2)});
      // B4 düzeltmesinden önce burada ilerlemenin tamamı gidiyordu (5).
      expect(o.found, greaterThan(5), reason: 'kurtarma');
      expect(
        o.rawKept,
        isTrue,
        reason: 'ilk birleştirmede yarım kayıt yeni oyunla eziliyor',
      );
    });

    test('çok büyük kayıt (10 MB)', () async {
      final m = d()..['junk'] = 'x' * (10 << 20);
      final w = Stopwatch()..start();
      final o = await open({key: enc(m)});
      row('10 MB çöp alan', o, '${w.elapsedMilliseconds} ms');
      expect(o.crashed, isFalse);
      expect(o.found, clean);
    });
  });

  group('yazma hataları ve yarıda kalma', () {
    late FlakyStore store;
    setUp(() {
      store = FlakyStore();
      SharedPreferencesStorePlatform.instance = store;
      SharedPreferences.resetStatic();
    });

    test('disk dolu (yazma false döner): oyun sürer, yer açılınca hiçbir '
        'şey kaybolmaz', () async {
      final g = GameState(book, await SharedPreferences.getInstance());
      store.mode = WriteMode.fail;
      g.discover('steam');
      g.discover('lava');
      await pumpEventQueue();
      expect(g.found, containsAll(['steam', 'lava']));
      // Uygulama şimdi ölürse diskte bu iki keşif yok.
      expect(store.disk['flutter.$key'], isNull);
      // Oyuncu bir kez uyarılır (B7).
      expect(g.saveNotice, 'saveFail');
      rows.add(
        '| disk dolu, sonra öldü | hayır | 4 (2 keşif kayıp) | - | oyuncu '
        'tezgâhta bir kez uyarılıyor ("saveFail"); yer açılınca her şey yazılır |',
      );
      store.mode = WriteMode.ok;
      g.discover('mud');
      await pumpEventQueue();
      final again = await reopen(store);
      expect(again.found, containsAll(['steam', 'lava', 'mud']));
    });

    testWidgets('disk dolu: tezgâhta bir kez uyarı görünür', (tester) async {
      final game = GameState(book, await SharedPreferences.getInstance())
        ..update(reduceMotion: true);
      await openCraft(tester, game);
      store.mode = WriteMode.fail;
      game.discover('steam');
      await tester.pump();
      await tester.pump();
      expect(find.text(game.t('saveFail')), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      game.discover('lava');
      await tester.pump();
      await tester.pump();
      // Söndükten sonra metin saydam olarak ağaçta kalır; ikinci hata yeni
      // bir not üretmemeli.
      expect(game.saveNotice, isNull, reason: 'oturumda bir kez');
    });

    test('yazma istisna fırlatır: yakalanmamış hata oluşmaz', () async {
      final g = GameState(book, await SharedPreferences.getInstance());
      store.mode = WriteMode.throws;
      final errors = <Object>[];
      await runZonedGuarded(() async {
        g.discover('steam');
        await pumpEventQueue();
      }, (e, _) => errors.add(e));
      rows.add(
        '| yazma istisna fırlatır | hayır | - | - | ${errors.length} '
        'yakalanmamış asenkron hata |',
      );
      expect(errors, isEmpty, reason: '_save yazmayı beklemiyor (unawaited)');
    });

    test('yazma sırasında ölüm: açılan kayıt her zaman tutarlı ve eski bir '
        'anın tam hali', () async {
      final g = GameState(book, await SharedPreferences.getInstance());
      final history = <List<String>>[];
      store.mode = WriteMode.hang; // yazmalar kuyrukta bekler
      for (final r in book.recipes.entries) {
        final [a, b] = r.key.split('|');
        if (g.has(a) && g.has(b) && g.discover(r.value)) {
          history.add([...g.found]);
        }
        if (history.length == 40) break;
      }
      // Kuyruktaki 40 yazmanın ilk 23'ü diske ulaştı, sonra uygulama öldü.
      store.flush(23);
      final again = await reopen(store);
      expect(again.found, history[22]);
      rows.add(
        '| yazma sırasında ölüm (40 bekleyen yazmanın 23\'ü bitti) | hayır | '
        '${again.found.length} | - | son 17 keşif kayıp; kayıt yarım değil, '
        'tam bir eski an |',
      );
    });
  });

  group('bozuk kayıttan kurtarma (B4)', () {
    test('yarım kayıt: tam kimlikler kurtarılır, bozuk metin saklanır, not '
        'düşer', () async {
      final half = mid.substring(0, mid.length ~/ 2);
      SharedPreferences.setMockInitialValues({key: half});
      final prefs = await SharedPreferences.getInstance();
      final g = GameState(book, prefs);
      final all = (jsonDecode(mid)['found'] as List).cast<String>();
      expect(g.found.length, greaterThan(book.baseItems.length));
      // Kurtarılan, kaydın baştan aynı sıradaki parçası.
      expect(g.found, orderedEquals(all.take(g.found.length)));
      expect(g.saveNotice, 'saveRecovered');
      expect(g.salvaged, g.found.length - book.baseItems.length);
      g.discover(g.findHint()!.result.id);
      expect(prefs.getString('simya.v1.bozuk'), half);
      rows.add(
        '| kurtarma: kaydın ilk yarısı | hayır | ${g.found.length} | evet '
        '(simya.v1.bozuk) | ${g.salvaged} keşif kurtarıldı, "saveRecovered" notu |',
      );
    });

    test('kayıt ikinci kez bozulursa ilk yedek ezilmez', () async {
      final first = mid.substring(0, mid.length ~/ 2);
      SharedPreferences.setMockInitialValues({key: first});
      var prefs = await SharedPreferences.getInstance();
      GameState(book, prefs).discover('steam');

      SharedPreferences.setMockInitialValues({
        key: '{"fou',
        'simya.v1.bozuk': first,
      });
      prefs = await SharedPreferences.getInstance();
      GameState(book, prefs);
      expect(prefs.getString('simya.v1.bozuk'), first);
      expect(prefs.getString('simya.v1.bozuk.son'), '{"fou');
    });

    test('hiçbir şey kurtarılamazsa yeni oyun ve "okunamadı" notu', () async {
      for (final bad in <Object>['{"fou', '[]', 42]) {
        SharedPreferences.setMockInitialValues({key: bad});
        final prefs = await SharedPreferences.getInstance();
        final g = GameState(book, prefs);
        expect(g.found.length, book.baseItems.length, reason: '$bad');
        expect(g.saveNotice, 'saveLost', reason: '$bad');
        expect(prefs.getString('simya.v1.bozuk'), '$bad');
      }
    });

    test('sağlam kayıtta not ya da yedek yok', () async {
      SharedPreferences.setMockInitialValues({key: mid});
      final prefs = await SharedPreferences.getInstance();
      final g = GameState(book, prefs);
      expect(g.saveNotice, isNull);
      expect(prefs.getString('simya.v1.bozuk'), isNull);
    });
  });

  group('kayıt sürümü (B8)', () {
    test(
      'kayıt sürümünü yazar; sürümsüz eski kayıt 1 sayılıp okunur',
      () async {
        final o = await open({key: mid});
        expect(o.found, clean, reason: 'sürümsüz kayıt okunmalı');
        final saved = jsonDecode(
          (await SharedPreferences.getInstance()).getString(key)!,
        ) as Map;
        expect(saved['v'], saveVersion);
      },
    );

    test('daha yeni sürümün kaydı ezilmez, oyuncuya not düşer', () async {
      final newer = jsonEncode({
        ...jsonDecode(mid) as Map,
        'v': saveVersion + 1,
        'yeniAlan': [1, 2, 3],
      });
      final o = await open({key: newer});
      final g = o.game!;
      expect(g.saveNotice, 'saveNewer');
      g
        ..discover(g.findHint()!.result.id)
        ..update(sound: true)
        ..reset();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(key), newer, reason: 'yeni kayıt ezildi');
      rows.add(
        '| kayıt sürümü v${saveVersion + 1} (gelecek) | hayır | ${o.found} | '
        'evet | okundu, salt okunur; oyuncuya "saveNewer" notu |',
      );
    });

    testWidgets('not ana ekranda bir kez gösterilir ve kapanır', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        key: jsonEncode({'v': saveVersion + 1, 'found': <String>[]}),
      });
      final game = GameState(book, await SharedPreferences.getInstance())
        ..update(reduceMotion: true);
      await openApp(tester, game);
      await tester.pump();
      expect(find.text(game.t('saveNewer')), findsOneWidget);
      await tester.tap(find.text(game.t('close')));
      await tester.pumpAndSettle();
      expect(find.text(game.t('saveNewer')), findsNothing);
      expect(game.saveNotice, isNull);
    });
  });

  group('elle düzenlenmiş kayıt', () {
    test('bütün öğeler açık: oyun kabul eder', () async {
      final m = Map<String, Object?>.from(jsonDecode(mid) as Map)
        ..['found'] = book.items.keys.toList()
        ..remove('opusShown');
      final o = await open({key: jsonEncode(m)});
      final g = o.game!;
      row(
        'elle: bütün öğeler açık',
        o,
        'kazanıldı: ${g.won}, evre ${g.opusLevel}, gösterilen ${g.opusShown}; '
            'hiçbir denetim yok',
      );
      expect(g.won, isTrue);
    });

    test('reklamsız elle açılır: satın alma doğrulanmaz', () async {
      final o = await open({key: mid, 'simya.adFree': true});
      row(
        'elle: simya.adFree = true',
        o,
        'reklamsız: ${o.game!.adFree}; mağazadan doğrulanmıyor',
      );
      expect(o.game!.adFree, isTrue);
    });
  });
}

/// Bozuk kayıttan açılan oyunun yine de uyması gereken kurallar.
void expectSaneGame(GameState g) {
  expect(g.found.toSet(), hasLength(g.found.length));
  expect(g.found.every(book.items.containsKey), isTrue);
  expect(g.found, containsAll(book.baseItems.map((i) => i.id)));
  expect(g.fresh.every(g.has), isTrue);
  expect(g.hintCharges, greaterThanOrEqualTo(0));
  expect(g.hintProgress, inInclusiveRange(0, GameState.hintEvery - 1));
  expect(g.opusShown, inInclusiveRange(0, g.opusLevel));
  expect(g.adsSinceOffer, greaterThanOrEqualTo(0));
}

Future<GameState> reopen(FlakyStore store) async {
  SharedPreferencesStorePlatform.instance = FlakyStore()
    ..disk.addAll(store.disk);
  SharedPreferences.resetStatic();
  return GameState(book, await SharedPreferences.getInstance());
}

enum WriteMode { ok, fail, throws, hang }

/// Diski taklit eden depo. [disk] uygulama ölünce kalan içerik; bekleyen
/// yazmalar [flush] ile sırayla diske iner.
class FlakyStore extends SharedPreferencesStorePlatform {
  final disk = <String, Object>{};
  final _pending = <MapEntry<String, Object>>[];
  WriteMode mode = WriteMode.ok;

  void flush(int n) {
    for (final e in _pending.take(n)) {
      disk[e.key] = e.value;
    }
    _pending.clear();
  }

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    switch (mode) {
      case WriteMode.ok:
        disk[key] = value;
        return true;
      case WriteMode.fail:
        return false;
      case WriteMode.throws:
        throw StateError('ENOSPC');
      case WriteMode.hang:
        _pending.add(MapEntry(key, value));
        return true;
    }
  }

  @override
  Future<Map<String, Object>> getAll() async => {...disk};

  @override
  Future<Map<String, Object>> getAllWithParameters(
    GetAllParameters parameters,
  ) async => {
    for (final e in disk.entries)
      if (e.key.startsWith(parameters.filter.prefix)) e.key: e.value,
  };

  @override
  Future<bool> remove(String key) async => disk.remove(key) != null;

  @override
  Future<bool> clear() async {
    disk.clear();
    return true;
  }
}
