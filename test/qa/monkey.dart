// QA Aşama 2: seed'li "maymun". GameState'i arayüzün çağırdığı gibi rastgele
// hamlelerle sürer ve her hamleden sonra değişmezleri denetler. Hamleler
// somut veridir (hangi öğe, hangi ayar); bozulan bir dizi yeniden oynatılıp
// kısaltılabilir.
import 'dart:math';

import 'package:alchemy_room/ads.dart';
import 'package:alchemy_room/game_state.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

/// Tek bir hamle. [a] ve [b] hamleye göre öğe kimliği, ayar adı ya da sayı.
class Move {
  const Move(this.kind, [this.a = '', this.b = '']);
  final String kind;
  final String a, b;
  @override
  String toString() =>
      b.isEmpty ? (a.isEmpty ? kind : '$kind($a)') : '$kind($a, $b)';
}

/// Her zaman hazır reklamlar; geçiş reklamı bazen gösterilemez.
class MonkeyAds implements Ads {
  MonkeyAds(this.rnd);
  final Random rnd;
  static final _yes = ValueNotifier(true);
  @override
  ValueListenable<bool> get rewardedReady => _yes;
  @override
  bool get interstitialReady => true;
  @override
  ValueListenable<bool> get privacyOptionsRequired => _yes;
  @override
  Future<void> start() async {}
  @override
  Future<bool> showRewarded() async => rnd.nextBool();
  @override
  Future<bool> showInterstitial() async => rnd.nextInt(4) != 0;
  @override
  Future<void> showPrivacyOptions() async {}
}

/// Bir değişmez bozuldu: hangi hamlede ve neden.
class Violation implements Exception {
  Violation(this.at, this.what);
  final int at;
  final String what;
  @override
  String toString() => '$at. hamlede: $what';
}

/// Kaydın ve oyuncunun gördüğü durumun karşılaştırılabilir kopyası.
Map<String, Object?> snapshot(GameState g) => {
  'found': [...g.found],
  'fresh': [...g.fresh]..sort(),
  'opusShown': g.opusShown,
  'hintCharges': g.hintCharges,
  'hintProgress': g.hintProgress,
  'adFree': g.adFree,
  'adsSinceOffer': g.adsSinceOffer,
  'sound': g.sound,
  'reduceMotion': g.reduceMotion,
  'haptic': g.haptic,
  'lang': g.lang,
  'size': g.size,
  'sort': g.sort,
};

/// Oyunu [Move]'larla sürer ve değişmezleri denetler.
class Monkey {
  Monkey._(this.prefs, int seed)
    : rnd = Random(seed),
      _adRnd = Random(seed ^ 0xAD) {
    _open();
    _order = [...game.found];
  }

  static Future<Monkey> start(int seed) async {
    SharedPreferences.setMockInitialValues({});
    return Monkey._(await SharedPreferences.getInstance(), seed);
  }

  final SharedPreferences prefs;

  /// Hamleleri üretir. Reklamların ayrı üreteci var: kaydedilen dizi
  /// yeniden oynatılınca reklam sonuçları da aynı gelir.
  final Random rnd;
  final Random _adRnd;
  late GameState game;
  DateTime now = DateTime(2026, 1, 1);
  int moves = 0;

  /// Kurallarca yapılmış sayılan keşifler, sırasıyla; oyunun bulduklarının
  /// başı bununla aynı olmalı.
  late List<String> _order;
  int _lastOpus = 0;

  void _open() {
    game = GameState(book, prefs, ads: MonkeyAds(_adRnd), clock: () => now);
  }

  static const _settings = [
    'sound',
    'reduce',
    'haptic',
    'lang',
    'size',
    'sort',
  ];
  static const _langs = [
    'tr',
    'en',
    'de',
    'el',
    'es',
    'fr',
    'it',
    'ja',
    'pt',
    'ru',
    'xx',
  ];

  /// Şu anki durumda rastgele bir hamle üretir.
  Move next() {
    final found = game.found;
    String any() => found[rnd.nextInt(found.length)];
    final r = rnd.nextInt(1000);
    if (r < 600) return Move('combine', any(), any());
    if (r < 800) {
      // İlerlemek için: yapılabilir bir yeni tarif (oyuncu sonunda bulur).
      final open = [
        for (final e in book.recipes.entries)
          if (!game.has(e.value) && e.key.split('|').every(game.has)) e.key,
      ];
      if (open.isEmpty) return Move('combine', any(), any());
      final [a, b] = open[rnd.nextInt(open.length)].split('|');
      return rnd.nextBool() ? Move('combine', a, b) : Move('combine', b, a);
    }
    if (r < 820) {
      // Tezgâhta yalnızca bulunmuş öğeler olur; burada bozuk kimlikler denenir.
      // Bulunmamış gerçek öğeyle birleştirme ayrı testte (property_test).
      const junk = ['', 'nope', 'fire|water', 'İ', '🔥', 'FIRE'];
      return Move('combine', junk[rnd.nextInt(junk.length)], any());
    }
    if (r < 860) return Move('hint', rnd.nextBool() ? 'rewarded' : '');
    if (r < 880) return Move('seen', any());
    if (r < 890) return const Move('opusShown');
    if (r < 910) {
      final s = _settings[rnd.nextInt(_settings.length)];
      final v = switch (s) {
        'lang' => _langs[rnd.nextInt(_langs.length)],
        _ => '${rnd.nextInt(3)}',
      };
      return Move('setting', s, v);
    }
    if (r < 930) return Move('clock', '${rnd.nextInt(3600)}');
    if (r < 945) return const Move('pause');
    if (r < 960) return const Move('resume');
    if (r < 975) return const Move('adBreak');
    if (r < 985) return const Move('reload');
    if (r < 990) return const Move('buy');
    // Sıfırlama seyrek: oyun arada bir sonuna kadar oynansın.
    if (r < 998 || rnd.nextInt(20) != 0) return const Move('workbench');
    return const Move('reset');
  }

  Future<void> apply(Move m) async {
    moves++;
    final g = game;
    switch (m.kind) {
      case 'combine':
        // Tezgâhın yaptığı: kilit, tarif, keşif, eşikler.
        final res = g.combine(m.a, m.b);
        if (res == null) {
          if (g.lockedUntil(m.a, m.b) == null) g.recordMiss();
        } else if (g.discover(res)) {
          g.celebrate(Celebration(book.items[res]!));
          g.unlockDue();
        } else {
          g.recordMiss();
        }
        while (g.nextCelebration() != null) {}
      case 'hint':
        final before = g.hintCharges;
        final access = g.hintAccess;
        final h = g.useHint(rewarded: m.a == 'rewarded');
        final spent = before - g.hintCharges;
        if (spent < 0 || spent > 1) _fail('ipucu $spent hak harcadı');
        if (m.a == 'rewarded' && spent != 0) _fail('ödüllü ipucu hak harcadı');
        if (access == HintAccess.none && h != null) _fail('"yok" ama ipucu');
        if (h != null && g.has(h.result.id)) _fail('bilinen ipucu: ${h.key}');
      case 'seen':
        g.markSeen(m.a);
      case 'opusShown':
        g.markOpusShown(g.opusLevel);
      case 'setting':
        final i = int.tryParse(m.b) ?? 0;
        switch (m.a) {
          case 'sound':
            g.update(sound: i.isOdd);
          case 'reduce':
            g.update(reduceMotion: i.isOdd);
          case 'haptic':
            g.update(haptic: HapticLevel.values[i]);
          case 'size':
            g.update(size: PieceSize.values[i]);
          case 'sort':
            g.update(sort: SortOrder.values[i % SortOrder.values.length]);
          case 'lang':
            // Ayarlar ekranı yalnızca tanınan dilleri sunar.
            if (m.b != 'xx') g.update(lang: m.b);
        }
      case 'clock':
        now = now.add(Duration(seconds: int.parse(m.a)));
      case 'pause':
        g.paused();
      case 'resume':
        g.resumed();
      case 'adBreak':
        await g.adBreak();
        if (g.adFreeOfferDue) g.markAdFreeOffered();
      case 'buy':
        g.grantAdFree();
      case 'workbench':
        g.unlockDue();
      case 'reset':
        g.reset();
        _order = [...g.found];
        _lastOpus = 0;
      case 'reload':
        final before = snapshot(g);
        final text = prefs.getString('simya.v1');
        _open();
        final after = snapshot(game);
        for (final k in before.keys) {
          if ('${before[k]}' != '${after[k]}') {
            _fail('kaydet→yükle "$k" değişti: ${before[k]} → ${after[k]}');
          }
        }
        // Açılan oyun ilk kaydında okuduğu metnin aynısını yazmalı.
        game.update();
        // Hiç kaydedilmemiş oyunda karşılaştırılacak metin yok.
        if (text != null && prefs.getString('simya.v1') != text) {
          _fail('yeniden kaydedilen metin farklı');
        }
    }
    _check();
  }

  Never _fail(String what) => throw Violation(moves, what);

  void _check() {
    final g = game;
    final found = g.found;
    if (found.toSet().length != found.length) _fail('yinelenen keşif');
    if (found.length < _order.length) {
      _fail('keşif sayısı azaldı: ${_order.length} → ${found.length}');
    }
    for (var i = 0; i < _order.length; i++) {
      if (found[i] != _order[i]) _fail('keşif sırası değişti ($i)');
    }
    // Yeni keşifler, keşfedildikleri anda kurallarca yapılabilir olmalı.
    final have = _order.toSet();
    for (final id in found.skip(_order.length)) {
      final item = book.items[id];
      if (item == null) _fail('bilinmeyen öğe $id');
      final byRecipe = book
          .recipesFor(id)
          .any(
            (r) =>
                have.contains(r.$1) &&
                have.contains(r.$2) &&
                (item.craftMinFound == null ||
                    have.length >= item.craftMinFound!),
          );
      final byCount =
          item.autoUnlockAt != null && have.length >= item.autoUnlockAt!;
      if (!byRecipe && !byCount) {
        _fail('$id kurallarca yapılamazken keşfedildi (${have.length})');
      }
      have.add(id);
      _order.add(id);
    }
    final opus = g.opusLevel;
    if (opus < 0 || opus > book.opus.length) _fail('evre $opus');
    if (opus < _lastOpus) _fail('evre geriledi: $_lastOpus → $opus');
    _lastOpus = opus;
    if (g.opusShown > opus) _fail('gösterilen evre ${g.opusShown} > $opus');
    if (g.hintCharges < 0) _fail('ipucu hakkı ${g.hintCharges}');
    if (g.hintProgress < 0 || g.hintProgress >= GameState.hintEvery) {
      _fail('ipucu ilerlemesi ${g.hintProgress}');
    }
    if (!g.fresh.every(g.has)) _fail('bulunmamış öğe "yeni" işaretli');
    if (g.won != g.has(book.goal!.id)) _fail('kazanma durumu tutarsız');
  }
}

/// [moves] dizisini sıfırdan oynatır; bir değişmez bozulursa onu döner.
Future<Violation?> replay(int seed, List<Move> moves) async {
  final m = await Monkey.start(seed);
  try {
    for (final mv in moves) {
      await m.apply(mv);
    }
  } on Violation catch (v) {
    return v;
  }
  return null;
}

/// Bozan diziyi kısaltır (delta debugging): parçaları atıp hâlâ bozuluyorsa
/// kısa haliyle devam eder. Aynı türde bozulma aranır.
Future<List<Move>> shrink(int seed, List<Move> moves, Violation v) async {
  String kind(Violation x) => x.what.split(':').first;
  var cur = moves.sublist(0, v.at);
  for (var n = 2; cur.length >= 2;) {
    final chunk = (cur.length / n).ceil();
    var cut = false;
    for (var i = 0; i < cur.length; i += chunk) {
      final cand = [
        ...cur.sublist(0, i),
        ...cur.sublist(min(i + chunk, cur.length)),
      ];
      final got = await replay(seed, cand);
      if (got != null && kind(got) == kind(v)) {
        cur = cand.sublist(0, got.at);
        n = max(n - 1, 2);
        cut = true;
        break;
      }
    }
    if (!cut) {
      if (chunk == 1) break;
      n = min(n * 2, cur.length);
    }
  }
  return cur;
}
