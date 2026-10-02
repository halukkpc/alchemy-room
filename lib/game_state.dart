import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'ranks.dart';
import 'sfx.dart';
import 'strings.dart';

const _prefsKey = 'simya.v1';

/// Dokunsal geri bildirim şiddeti; ayarlardaki seviyeye göre gerçek titreşime çevrilir.
enum Haptic { tick, soft, hard }

/// Bir ipucu: bu iki öğeyi birleştir, henüz keşfedilmemiş [result] çıkar.
class Hint {
  const Hint(this.a, this.b, this.result);
  final Item a, b, result;
  String get key => RecipeBook.pairKey(a.id, b.id);
}

/// Keşifler, ayarlar ve kalıcılık. UI bu nesneyi dinler.
class GameState extends ChangeNotifier {
  GameState(
    this.book,
    this._prefs, {
    this.lore = const Lore.empty(),
    this._player = const SilentSoundPlayer(),
  }) {
    _restore();
  }

  final RecipeBook book;
  final Lore lore;
  final SharedPreferences _prefs;
  final SoundPlayer _player;

  List<String> found = [];
  Set<String> fresh = {};
  bool won = false;

  /// Ana ekrandaki kürede açılışı oynatılmış Büyük Eser adımı (bkz. [opusLevel]).
  int opusShown = 0;

  /// Kutlaması yapılmış en yüksek rütbe (bkz. [rank]).
  int rankShown = 0;
  String? _activeHintKey; // gösterilmiş ama henüz çözülmemiş ipucu

  /// Üst üste yeni öğe çıkarmayan birleştirme sayısı (tarifsiz çift ya da
  /// zaten bilinen sonuç). Kaydedilmez; keşifte ve ipucunda sıfırlanır.
  int misses = 0;

  /// Bu kadar boş denemeden sonra ipucu butonu nabız gibi atıp parlar.
  static const nudgeAfter = 5;

  bool sound = true;
  bool reduceMotion = false;
  String haptic = 'strong'; // off | light | strong
  String lang = 'tr';
  String size = 'm'; // s | m | l
  String sort = 'found'; // found | az

  static Future<GameState> create() async => GameState(
    await RecipeBook.load(),
    await SharedPreferences.getInstance(),
    lore: await Lore.load(),
    player: AudioSoundPlayer(),
  );

  String t(String key) => tr(lang, key);
  String label(Item i) => i.label(lang);
  double get pieceSize => switch (size) {
    's' => 56,
    'l' => 80,
    _ => 66,
  };
  bool get started => found.length > book.baseItems.length;
  bool has(String id) => found.contains(id);

  /// Bulunan Büyük Eser öğesi sayısı: 1-4 evreler (küredeki halkalar),
  /// 5 Felsefe Taşı. Evreler birbirinden yapıldığı için sırayla gelir.
  int get opusLevel => book.opus.where((i) => has(i.id)).length;

  /// Şu anki rütbenin [ranks] içindeki sırası. Rütbeler atlanmaz.
  int get rank {
    var r = 0;
    while (r + 1 < ranks.length && _reached(ranks[r + 1])) {
      r++;
    }
    return r;
  }

  bool _reached(Rank k) => k.stone
      ? has(book.opus.last.id)
      : found.length >= (k.at < 0 ? book.total : k.at);

  /// Sonraki rütbe için kalan keşif sayısı; Taş'la alınan rütbede ya da
  /// son rütbede null.
  int? get toNextRank {
    final r = rank;
    if (r + 1 >= ranks.length) return null;
    final next = ranks[r + 1];
    if (next.stone) return null;
    return (next.at < 0 ? book.total : next.at) - found.length;
  }

  // ---------------- oyun ----------------

  /// Yeni bir öğe bulunduysa true döner. Hedef öğe (Taş) oyunu kazandırır.
  bool discover(String id) {
    final item = book.items[id];
    if (item == null || has(id)) return false;
    found.add(id);
    fresh.add(id);
    if (item.goal) won = true;
    misses = 0;
    _save();
    notifyListeners();
    return true;
  }

  /// Keşif sayısı eşiğe ulaştığı için (ör. Zaman) açılması gereken öğeler.
  List<Item> get dueAutoUnlocks => book.autoUnlocks
      .where((i) => !has(i.id) && found.length >= i.autoUnlockAt!)
      .toList();

  /// Eşiği geçilmiş öğeleri hemen keşfeder ve döner. Biri açılınca sayı
  /// artar ve başka bir eşik de geçilebilir; hepsi bir arada açılır.
  List<Item> unlockDue() {
    final out = <Item>[];
    for (var due = dueAutoUnlocks; due.isNotEmpty; due = dueAutoUnlocks) {
      for (final i in due) {
        if (discover(i.id)) out.add(i);
      }
    }
    return out;
  }

  void markSeen(String id) {
    if (fresh.remove(id)) {
      _save();
      notifyListeners();
    }
  }

  /// Birleştirme yeni öğe vermedi. Eşik aşılınca ipucu butonu uyanır.
  void recordMiss() {
    misses++;
    if (misses == nudgeAfter) notifyListeners();
  }

  /// İpucu butonu dikkat çekmeli mi: yeterince boş deneme oldu ve
  /// önerilebilecek bir tarif var (yoksa oyuncu "öneri yok" görürdü).
  bool get hintNudge => misses >= nudgeAfter && findHint() != null;

  /// Ana ekran bu adıma kadar açılışı gösterdi; tekrar oynatılmaz.
  void markOpusShown(int level) {
    if (opusShown == level) return;
    opusShown = level;
    _save();
  }

  /// Bu rütbenin kutlaması yapıldı; tekrar gösterilmez.
  void markRankShown(int r) {
    if (rankShown == r) return;
    rankShown = r;
    _save();
  }

  void reset() {
    found = book.baseItems.map((i) => i.id).toList();
    fresh = {};
    won = false;
    opusShown = 0;
    rankShown = 0;
    misses = 0;
    _activeHintKey = null;
    _save();
    notifyListeners();
  }

  // ---------------- ipucu ----------------

  /// Eldeki öğelerle yapılabilen, sonucu henüz bulunmamış bir tarif. Yoksa null.
  /// Zamanla açılan öğeler ipucu olarak önerilmez.
  Hint? findHint() {
    final active = _activeHintKey;
    if (active != null) {
      final res = book.recipes[active];
      if (res != null && !has(res)) return _toHint(active, res);
      _activeHintKey = null;
    }
    for (final e in book.recipes.entries) {
      final ids = e.key.split('|');
      final result = book.items[e.value]!;
      if (has(e.value) || result.autoUnlockAt != null) continue;
      if (ids.every(has)) return _toHint(e.key, e.value);
    }
    return null;
  }

  Hint _toHint(String key, String result) {
    final ids = key.split('|');
    return Hint(book.items[ids[0]]!, book.items[ids[1]]!, book.items[result]!);
  }

  /// İpuçları sınırsız ve ücretsiz. Gösterilen ipucu çözülene kadar aynı
  /// kalır; önerilecek tarif yoksa null döner.
  Hint? useHint() {
    final hint = findHint();
    _activeHintKey = hint?.key;
    if (misses > 0) {
      misses = 0;
      notifyListeners();
    }
    return hint;
  }

  // ---------------- ayarlar ----------------

  void update({
    bool? sound,
    bool? reduceMotion,
    String? haptic,
    String? lang,
    String? size,
    String? sort,
  }) {
    this.sound = sound ?? this.sound;
    this.reduceMotion = reduceMotion ?? this.reduceMotion;
    this.haptic = haptic ?? this.haptic;
    this.lang = lang ?? this.lang;
    this.size = size ?? this.size;
    this.sort = sort ?? this.sort;
    _save();
    notifyListeners();
  }

  // ---------------- geri bildirim ----------------

  void sfx(Sfx s) {
    if (sound) _player.play(s);
  }

  void buzz(Haptic h) {
    if (haptic == 'off') return;
    final strong = haptic == 'strong';
    switch (h) {
      case Haptic.tick:
        strong ? HapticFeedback.lightImpact() : HapticFeedback.selectionClick();
      case Haptic.soft:
        strong ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
      case Haptic.hard:
        strong ? HapticFeedback.heavyImpact() : HapticFeedback.mediumImpact();
    }
  }

  /// Arayüz düğmeleri için: hafif ses + hafif titreşim.
  void tap() {
    sfx(Sfx.tap);
    buzz(Haptic.tick);
  }

  // ---------------- kalıcılık ----------------

  void _restore() {
    try {
      final raw = _prefs.getString(_prefsKey);
      if (raw != null) {
        final d = jsonDecode(raw) as Map<String, dynamic>;
        // Sırayı koruyarak tekrarları ve artık olmayan öğeleri at.
        found = {
          for (final id in (d['found'] as List? ?? []))
            if (book.items.containsKey(id)) id as String,
        }.toList();
        fresh = {
          for (final id in (d['fresh'] as List? ?? []))
            if (found.contains(id)) id as String,
        };
        won = d['won'] == true;
        // Bu alandan önceki kayıtlar: bulunanlar zaten görülmüş sayılır.
        opusShown = d['opusShown'] as int? ?? opusLevel;
        rankShown = d['rankShown'] as int? ?? -1; // aşağıda: şimdiki rütbe
        final s = (d['settings'] as Map?) ?? {};
        sound = s['sound'] as bool? ?? sound;
        reduceMotion = s['reduce'] as bool? ?? reduceMotion;
        lang = s['lang'] as String? ?? lang;
        size = s['size'] as String? ?? size;
        sort = s['sort'] as String? ?? sort;
        // Eski sürümde titreşim yalnızca aç/kapa idi.
        haptic =
            s['haptic'] as String? ?? (s['vibrate'] == false ? 'off' : haptic);
      }
    } catch (e) {
      debugPrint('Kayıt okunamadı: $e');
    }
    // Sonraki bir sürümde eklenen temel öğeler eski kayıtlara da gelir.
    final missing = book.baseItems.where((i) => !has(i.id)).map((i) => i.id);
    found = [...missing, ...found];
    // Rütbelerden önceki kayıtlar: ulaşılmış rütbeler kutlanmış sayılır.
    if (rankShown < 0) rankShown = rank;
  }

  void _save() {
    _prefs.setString(
      _prefsKey,
      jsonEncode({
        'found': found,
        'fresh': fresh.toList(),
        'won': won,
        'opusShown': opusShown,
        'rankShown': rankShown,
        'settings': {
          'sound': sound,
          'haptic': haptic,
          'reduce': reduceMotion,
          'lang': lang,
          'size': size,
          'sort': sort,
        },
      }),
    );
  }
}
