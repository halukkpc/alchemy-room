// Oyun kuralları ve kayıt: keşif, ipucu, zamanla açılma, kalıcılık.
import 'dart:convert';

import 'package:alchemy_room/game_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  group('keşif', () {
    test('keşif, sıfırlama ve kalıcılık', () async {
      final game = await newGame();
      expect(game.found.length, 4);
      expect(game.started, isFalse);

      expect(game.discover('steam'), isTrue);
      expect(game.discover('steam'), isFalse);
      expect(game.started, isTrue);

      game.update(
        lang: 'en',
        size: PieceSize.large,
        haptic: HapticLevel.light,
      );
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

    test('ipuçları sınırsız', () async {
      final game = await newGame();
      for (var i = 0; i < 30; i++) {
        final h = game.useHint();
        if (h == null) break;
        game.discover(h.result.id);
      }
      expect(game.found.length, greaterThanOrEqualTo(30));
    });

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
  });
}
