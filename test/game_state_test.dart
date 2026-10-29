// Oyun kuralları ve kayıt: keşif, ipucu, zamanla açılma, kalıcılık.
import 'dart:convert';
import 'dart:io';

import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  group('keşif', () {
    test('bilinen tarif: iki girdi ve sonuç bulunmuş', () async {
      final game = await newGame();
      expect(game.knownRecipes, 0);
      game.discover('steam');
      expect(game.knownRecipes, 1, reason: 'ateş + su = buhar');
      game.discover('wind');
      expect(game.knownRecipes, 2);
      expect(game.knownRecipes, lessThan(game.book.recipes.length));
    });

    test('keşif, sıfırlama ve kalıcılık', () async {
      final game = await newGame();
      expect(game.found.length, 4);
      expect(game.started, isFalse);

      expect(game.discover('steam'), isTrue);
      expect(game.discover('steam'), isFalse);
      expect(game.started, isTrue);

      game.update(lang: 'en', size: PieceSize.large, haptic: HapticLevel.light);
      final again = await reload();
      expect(again.has('steam'), isTrue);
      expect(again.lang, 'en');
      expect(again.pieceSize, 80);
      expect(again.haptic, HapticLevel.light);

      again.reset();
      expect(again.found.length, 4);
    });

    test('bulunanlar listesi dışarıdan değiştirilemez', () async {
      final game = await newGame();
      expect(() => game.found.add('steam'), throwsUnsupportedError);
    });

    test('Taş bulununca oyun kazanılır', () async {
      final game = await newGame();
      expect(game.won, isFalse);
      game.discover('philosopher_stone');
      expect(game.won, isTrue);
      game.reset();
      expect(game.won, isFalse);
    });

    test('zamanla açılanlar zincirleme ve hemen kaydedilir', () async {
      final game = await newGame();
      // Zaman (100) açılmadan önce 100 keşfe ulaş.
      for (final i in book.itemList) {
        if (game.found.length >= 100) break;
        if (i.autoUnlockAt == null && !i.goal) game.discover(i.id);
      }
      expect(game.has('time'), isFalse);
      expect(game.unlockDue().map((i) => i.id), contains('time'));
      expect(game.unlockDue(), isEmpty);
      expect((await reload()).has('time'), isTrue);
    });

    test('Kararma tarifi 50 keşiften önce sonuç vermez', () async {
      final game = await newGame(found: ['coal', 'crucible']);
      expect(book.combine('coal', 'crucible'), 'nigredo');
      expect(game.combine('coal', 'crucible'), isNull);
      // Kilitsiz tarifler etkilenmez.
      expect(game.combine('fire', 'water'), book.combine('fire', 'water'));
      for (final i in book.itemList) {
        if (game.found.length >= 50) break;
        if (i.autoUnlockAt == null && !i.goal) game.discover(i.id);
      }
      expect(game.combine('coal', 'crucible'), 'nigredo');
    });

    test('kutlamalar sırayla verilir, sıfırlamada silinir', () async {
      final game = await newGame();
      final steam = book.items['steam']!, time = book.items['time']!;
      game
        ..celebrate(Celebration(steam))
        ..celebrate(Celebration(time, byTime: true));
      expect(game.nextCelebration()!.item, steam);
      expect(game.hasCelebrations, isTrue);
      game.reset();
      expect(game.hasCelebrations, isFalse);
      expect(game.nextCelebration(), isNull);
    });

    test('Büyük Eser: küredeki ilerleme kaydedilir ve sıfırlanır', () async {
      final game = await newGame();
      expect(game.opusLevel, 0);
      game
        ..discover('nigredo')
        ..discover('albedo');
      expect(game.opusLevel, 2);
      expect(game.opusShown, 0);
      game.markOpusShown(2);
      expect((await reload()).opusShown, 2);
      game.reset();
      expect(game.opusLevel, 0);
      expect(game.opusShown, 0);
    });
  });

  group('ipucu', () {
    test(
      'sadece eldeki öğelerle yapılabilen, bulunmamış bir tarif önerir',
      () async {
        final game = await newGame();
        final h = game.useHint()!;
        expect(game.has(h.a.id) && game.has(h.b.id), isTrue);
        expect(game.has(h.result.id), isFalse);
        expect(book.combine(h.a.id, h.b.id), h.result.id);
        // Aynı ipucu çözülene kadar değişmez
        expect(game.useHint()!.result.id, h.result.id);
        // Çözülünce bir sonrakine geçer
        game.discover(h.result.id);
        expect(game.useHint()!.result.id, isNot(h.result.id));
      },
    );

    test('dürtme: 5 boş denemede uyanır, keşifte ve ipucunda söner', () async {
      final game = await newGame();
      for (var i = 0; i < GameState.nudgeAfter - 1; i++) {
        game.recordMiss();
      }
      expect(game.hintNudge, isFalse);
      game.recordMiss();
      expect(game.hintNudge, isTrue);

      game.discover('steam');
      expect(game.hintNudge, isFalse, reason: 'yeni keşif sayacı sıfırlar');

      for (var i = 0; i < GameState.nudgeAfter; i++) {
        game.recordMiss();
      }
      expect(game.hintNudge, isTrue);
      game.useHint();
      expect(game.hintNudge, isFalse, reason: 'ipucuna basmak sayacı sıfırlar');
    });

    test('dürtme: önerilecek tarif yoksa parlamaz', () async {
      final game = await newGame();
      game.found = [for (final i in book.itemList) i.id];
      for (var i = 0; i < GameState.nudgeAfter; i++) {
        game.recordMiss();
      }
      expect(game.findHint(), isNull);
      expect(game.hintNudge, isFalse);
    });
  });

  group('kayıt', () {
    test('ilk açılışta telefonun dili seçilir, kayıtlı dil korunur', () async {
      Future<GameState> open(
        String device, [
        Map<String, Object>? saved,
      ]) async {
        SharedPreferences.setMockInitialValues(saved ?? {});
        return GameState(
          book,
          await SharedPreferences.getInstance(),
          deviceLanguage: device,
        );
      }

      expect((await open('ja')).lang, 'ja');
      expect((await open('de')).lang, 'de');
      expect((await open('ko')).lang, 'en'); // desteklenmeyen dil
      final saved = {
        'flutter.simya.v1': jsonEncode({
          'found': ['air'],
          'settings': {'lang': 'tr'},
        }),
      };
      expect((await open('ja', saved)).lang, 'tr');
      // Okunamayan kayıt ilk açılış gibi davranır.
      expect((await open('de', {'flutter.simya.v1': '{bozuk'})).lang, 'de');
      expect((await open('de', {'flutter.simya.v1': '[1]'})).lang, 'de');
    });

    test('tekrarlar ve eski öğeler atılır, eksik temel öğe eklenir', () async {
      final game = await newGame(
        saved: {
          'simya.v1': jsonEncode({
            'found': ['fire', 'steam', 'steam', 'gone_item'],
            'fresh': ['steam', 'gone_item', 'mud'],
          }),
        },
      );
      expect(game.found.where((i) => i == 'steam').length, 1);
      expect(game.has('gone_item'), isFalse);
      for (final b in book.baseItems) {
        expect(game.has(b.id), isTrue, reason: b.id);
      }
      expect(game.fresh, {'steam'});
    });

    test('bozuk bir alan diğerlerini götürmez', () async {
      final game = await newGame(
        saved: {
          'simya.v1': jsonEncode({
            'found': ['fire', 'steam', 42],
            'fresh': 'bozuk',
            'opusShown': 'iki',
            'settings': {'sound': 'evet', 'lang': 'en', 'size': 'xl'},
          }),
        },
      );
      expect(game.has('steam'), isTrue);
      expect(game.fresh, isEmpty);
      expect(game.lang, 'en');
      expect(game.sound, isTrue);
      expect(game.size, PieceSize.medium);
    });

    test('eski sürümün titreşim aç/kapa ayarı okunur', () async {
      final game = await newGame(
        saved: {
          'simya.v1': jsonEncode({
            'settings': {'vibrate': false},
          }),
        },
      );
      expect(game.haptic, HapticLevel.off);
    });

    test(
      'yanlış tipler ve uç sayılar varsayılana ya da sınıra döner',
      () async {
        final game = await newGame(
          saved: {
            'simya.v1': jsonEncode({
              'found': ['steam'],
              'opusShown': 99,
              'hints': {'charges': -5, 'progress': 999},
              'adsSinceOffer': -1,
            }),
          },
        );
        // Gösterilen evre, bulunan evreden (burada hiç) fazla olamaz;
        // 5'e kırpılsaydı sonraki evrelerin açılışı hiç oynatılmazdı.
        expect(game.opusShown, game.opusLevel);
        expect(game.opusShown, 0);
        expect(game.hintCharges, 0);
        expect(game.hintProgress, GameState.hintEvery - 1);
        expect(game.adsSinceOffer, 0);

        // Metin ya da kesirli sayı: alan yok sayılır.
        final other = await newGame(
          saved: {
            'simya.v1':
                '{"found":["steam"],"hints":{"charges":"7","progress":2.0},'
                '"adsSinceOffer":1e30,"adFree":"true"}',
          },
        );
        expect(other.has('steam'), isTrue);
        expect(other.hintCharges, GameState.startHints);
        expect(other.hintProgress, 0);
        expect(other.adsSinceOffer, 0);
        expect(other.adFree, isFalse, reason: 'oyunun yazdığı kayıt hep bool');
      },
    );

    test('eski sürüm kaydı: yeni alanlar yoksa ilerleme korunur', () async {
      final game = await newGame(
        reduceMotion: false,
        saved: {
          'simya.v1': jsonEncode({
            'found': ['fire', 'water', 'nigredo', 'albedo'],
            'settings': {'lang': 'en', 'sound': false},
          }),
        },
      );
      expect(game.has('albedo'), isTrue);
      expect(game.opusShown, 2, reason: 'eski evreler yeniden oynatılmaz');
      expect(game.hintCharges, GameState.startHints);
      expect(game.hintProgress, 0);
      expect(game.adFree, isFalse);
      expect(game.adsSinceOffer, 0);
      expect(game.lang, 'en');
      expect(game.sound, isFalse);
    });

    test('bozuk alanlar satın almayı götürmez; ilk kayıtta da kalır', () async {
      final game = await newGame(
        saved: {
          'simya.v1': jsonEncode({
            'found': 'bozuk',
            'fresh': 7,
            'hints': [1, 2],
            'settings': 'bozuk',
            'adFree': true,
          }),
        },
      );
      expect(game.adFree, isTrue);
      expect(game.found.length, book.baseItems.length);
      game.discover('steam');
      expect((await reload()).adFree, isTrue);
    });

    test('kayıt tamamen bozulsa da satın alma kalır', () async {
      final game = await newGame();
      game.grantAdFree();
      final prefs = await SharedPreferences.getInstance();
      // Ör. kayıt yazılırken uygulama öldürüldü.
      await prefs.setString('simya.v1', '{"found":["air"');
      expect((await reload()).adFree, isTrue);
      await prefs.remove('simya.v1');
      expect((await reload()).adFree, isTrue);
    });

    test('eski kayıttaki satın alma ayrı anahtara da yazılır', () async {
      await newGame(
        saved: {
          'simya.v1': jsonEncode({
            'found': ['steam'],
            'adFree': true,
          }),
        },
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('simya.v1');
      expect((await reload()).adFree, isTrue);
    });

    test('kayıttaki dil tanınmıyorsa telefonun dili seçilir', () async {
      Future<String> langOf(Object? saved, String device) async {
        SharedPreferences.setMockInitialValues({
          'simya.v1': jsonEncode({
            'found': ['steam'],
            'settings': {'lang': saved},
          }),
        });
        return GameState(
          book,
          await SharedPreferences.getInstance(),
          deviceLanguage: device,
        ).lang;
      }

      // Ör. gelecekte eklenip sonra kaldırılan bir dil ya da bozuk değer.
      expect(await langOf('ko', 'de'), 'de');
      expect(await langOf('ko', 'ko'), 'en');
      expect(await langOf(null, 'ja'), 'ja');
      expect(await langOf('fr', 'ja'), 'fr', reason: 'geçerli seçim korunur');
    });
  });

  group('sıfırlama', () {
    test(
      'ilerleme ve ipucu durumu baştan, satın alma ve ayarlar kalır',
      () async {
        final game = await newGame(found: ['steam', 'nigredo', 'albedo']);
        for (var i = 0; i < 25; i++) {
          game.discover(game.findHint()!.result.id);
        }
        game
          ..useHint()
          ..recordMiss()
          ..markOpusShown(2)
          ..celebrate(Celebration(book.items['steam']!))
          ..grantAdFree()
          ..update(lang: 'en', sound: false);
        expect(game.hintCharges, isNot(GameState.startHints));

        game.reset();
        for (final g in [game, await reload()]) {
          expect(g.found, [for (final i in book.baseItems) i.id]);
          expect(g.fresh, isEmpty);
          expect(g.opusLevel, 0);
          expect(g.opusShown, 0);
          expect(g.hintCharges, GameState.startHints);
          expect(g.hintProgress, 0);
          expect(g.misses, 0);
          expect(g.hintAccess, HintAccess.charge, reason: 'açık ipucu kalmaz');
          expect(g.hasCelebrations, isFalse);
          expect(g.adFree, isTrue, reason: 'satın alma sıfırlanmaz');
          expect(g.lang, 'en');
          expect(g.sound, isFalse);
        }
      },
    );
  });

  group('Büyük Eser sırası', () {
    test(
      'evreler başından kesintisiz bulunur (Albedo, Nigredo olmadan gelmez)',
      () async {
        final game = await newGame();
        // Oyuncunun ilk dakikalarda yapabileceği 10 keşif.
        for (final id in [
          'lava', 'stone', 'metal', 'land', 'mountain', //
          'river', 'quicksilver', 'lake', 'sea', 'salt',
        ]) {
          expect(
            book.recipesFor(id).any((r) => game.has(r.$1) && game.has(r.$2)),
            isTrue,
            reason: '$id eldekilerle yapılabilmeli',
          );
          game.discover(id);
        }
        final res = book.combine('quicksilver', 'salt');
        if (res != null) game.discover(res);
        // Küre halkaları bulunan evre sayısına göre dolar.
        expect(
          book.opus.take(game.opusLevel).every((i) => game.has(i.id)),
          isTrue,
          reason: 'bulunan: ${book.opus.where((i) => game.has(i.id))}',
        );
      },
    );
  });

  group('oyunun sonu', () {
    /// Bütün öğeleri birer birer keşfeden (her biri kaydedilen) oyun.
    Future<GameState> finished() async {
      final game = await newGame();
      for (final i in book.itemList) {
        game.discover(i.id);
      }
      return game;
    }

    test('hepsi bulununca ipucu, sayaçlar ve kayıt tutarlı', () async {
      final game = await finished();
      final charges = game.hintCharges;
      expect(game.found.length, book.total);
      expect(game.won, isTrue);
      expect(game.opusLevel, book.opus.length);
      expect(game.hintProgress, inInclusiveRange(0, GameState.hintEvery - 1));
      expect(game.unlockDue(), isEmpty);
      expect(game.discover('steam'), isFalse);
      expect(game.hintAccess, HintAccess.none);
      expect(game.useHint(), isNull);
      expect(game.useHint(rewarded: true), isNull);
      expect(game.hintCharges, charges);
      for (var i = 0; i < GameState.nudgeAfter * 2; i++) {
        game.recordMiss();
      }
      expect(game.hintNudge, isFalse);

      final again = await reload();
      expect(again.found, game.found);
      expect(again.hintCharges, charges);
      expect(again.opusShown, 0, reason: 'küre ana ekranda oynatılır');
    });

    testWidgets('hepsi bulununca ana ekran, tezgâh ve ipucu çalışır', (
      tester,
    ) async {
      final game = await finished();
      final charges = game.hintCharges;
      await openCraft(tester, game);
      expect(find.text('${book.total} / ${book.total}'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('hint-button')));
      await tester.pumpAndSettle();
      expect(find.text(game.t('hintDone')), findsOneWidget);
      expect(game.hintCharges, charges);
      await tester.tap(find.textContaining(game.t('close')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.textContaining('${book.total}'), findsWidgets);
    });

    testWidgets('hepsi bulununca ipucu penceresi "yeni öğe keşfet" demez', (
      tester,
    ) async {
      final game = await finished();
      await openCraft(tester, game);
      await tester.tap(find.byKey(const ValueKey('hint-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('keşfedince'), findsNothing);
    });
  });

  test('yeniden adlandırılan öğenin keşfi eski kayıttan gelir', () async {
    final raw = jsonDecode(
      File('recipes.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    raw['renamed'] = {'vapour': 'steam'};
    final renamedBook = RecipeBook.fromJson(raw);
    SharedPreferences.setMockInitialValues({
      'simya.v1': jsonEncode({
        'found': ['air', 'earth', 'fire', 'water', 'vapour'],
        'fresh': ['vapour'],
      }),
    });
    final g = GameState(renamedBook, await SharedPreferences.getInstance());
    expect(g.has('steam'), isTrue);
    expect(g.fresh, contains('steam'));
  });
}
