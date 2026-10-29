part of 'game_state.dart';

// GameState'in kalıcılığı: kaydı okuma (bozuk ve eski kayıtlar dahil),
// yazma ve okunamayan kaydı saklayıp kurtarma. Alanlar GameState'te durur.

const _prefsKey = 'simya.v1';

/// Kayıt biçiminin sürümü; biçim değişince artırılır. Kayıtta yoksa 1.
const saveVersion = 1;

/// Satın alma ayrıca burada da tutulur: ana kayıt bozulsa ya da silinse de
/// reklamsız hakkı kaybolmaz (iOS'ta ancak oyuncu geri yükleyince dönerdi).
const _adFreeKey = 'simya.adFree';

/// Okunamayan ana kayıt, üzerine yeni oyun yazılmadan önce buraya taşınır.
/// İlk bozuk kayıt burada kalır; sonrakiler [_brokenLastKey]'e yazılır.
const _brokenKey = 'simya.v1.bozuk';
const _brokenLastKey = 'simya.v1.bozuk.son';

/// Kayıttan okunan sayaçların üst sınırı (elle bozulmuş devasa değerler).
const _counterCap = 9999;

T? _pick<T>(Object? v) => v is T ? v : null;

/// Kayıttaki [key]'e karşılık gelen seçenek; tanınmıyorsa null.
E? _byKey<E>(List<E> values, Object? key, String Function(E) keyOf) =>
    values.where((v) => keyOf(v) == key).firstOrNull;

extension _Save on GameState {
  /// [deviceLanguage] dili yalnızca kayıt yokken, okunamadığında
  /// ya da kayıttaki dil tanınmadığında belirler; sonra oyuncunun seçimi
  /// kayıtta kalır.
  void _restore(String? deviceLanguage) {
    Map? d;
    Object? stored;
    try {
      stored = _prefs.get(_prefsKey);
      if (stored is String) d = _pick<Map>(jsonDecode(stored));
      if ((_pick<int>(d?['v']) ?? 1) > saveVersion) {
        _readOnly = true;
        saveNotice = 'saveNewer';
      }
    } catch (e) {
      debugPrint('Kayıt okunamadı: $e');
    }
    if (stored != null && d == null) _salvage(stored);
    if (d == null && deviceLanguage != null) {
      lang = GameState.startLanguage(deviceLanguage);
    }
    try {
      if (d != null) {
        // Her alan ayrı denetlenir: bozuk ya da tanınmayan bir değer yalnızca
        // kendi varsayılanına döner, kaydın geri kalanını götürmez.
        // Sırayı koruyarak tekrarları ve artık olmayan öğeleri at.
        // Yeniden adlandırılan öğe yeni kimliğiyle gelir.
        String? known(Object? id) => switch (id) {
          final String id => book.renamed[id] ?? id,
          _ => null,
        };
        found = {
          for (final id in _pick<List>(d['found']) ?? const [])
            if (known(id) case final id? when book.items.containsKey(id)) id,
        }.toList();
        _fresh = {
          for (final id in _pick<List>(d['fresh']) ?? const [])
            if (known(id) case final id? when has(id)) id,
        };
        // Bu alandan önceki kayıtlar: bulunanlar zaten görülmüş sayılır.
        // Bulunandan fazlası gösterilmiş olamaz; yoksa sonraki evrelerin
        // açılışı oynatılmaz.
        opusShown = (_pick<int>(d['opusShown']) ?? opusLevel).clamp(
          0,
          opusLevel,
        );
        final h = _pick<Map>(d['hints']) ?? const {};
        hintCharges = (_pick<int>(h['charges']) ?? hintCharges).clamp(
          0,
          _counterCap,
        );
        hintProgress = (_pick<int>(h['progress']) ?? 0).clamp(
          0,
          GameState.hintEvery - 1,
        );
        // Gösterilmiş ama çözülmemiş ipucu yeniden hak istemesin.
        final active = _pick<String>(h['active']);
        final res = book.recipes[active];
        if (res != null && !has(res) && active!.split('|').every(has)) {
          _activeHintKey = active;
        }
        adFree = _pick<bool>(d['adFree']) ?? false;
        adsSinceOffer = (_pick<int>(d['adsSinceOffer']) ?? 0).clamp(
          0,
          _counterCap,
        );
        final s = _pick<Map>(d['settings']) ?? const {};
        sound = _pick<bool>(s['sound']) ?? sound;
        reduceMotion = _pick<bool>(s['reduce']) ?? reduceMotion;
        if (languageNames.containsKey(s['lang'])) {
          lang = s['lang'] as String;
        } else if (deviceLanguage != null) {
          lang = GameState.startLanguage(deviceLanguage);
        }
        size = _byKey(PieceSize.values, s['size'], (v) => v.key) ?? size;
        sort = _byKey(SortOrder.values, s['sort'], (v) => v.name) ?? sort;
        // Eski sürümde titreşim yalnızca aç/kapa idi.
        haptic =
            _byKey(HapticLevel.values, s['haptic'], (v) => v.name) ??
            (s['vibrate'] == false ? HapticLevel.off : haptic);
      }
    } catch (e) {
      debugPrint('Kayıt okunamadı: $e');
    }
    // Sonraki bir sürümde eklenen temel öğeler eski kayıtlara da gelir.
    final missing = book.baseItems.where((i) => !has(i.id)).map((i) => i.id);
    found = [...missing, ...found];

    // Bool değilse (elle bozulmuş) yok sayılır; ana kayıtta reklamsız varsa
    // aşağıda doğru tipte yeniden yazılır. getBool burada fırlatırdı.
    final backedUp = _pick<bool>(_prefs.get(_adFreeKey)) ?? false;
    // Bu anahtardan önceki kayıtlarda satın alma yalnızca ana kayıttaydı.
    if (adFree && !backedUp) _prefs.setBool(_adFreeKey, true);
    adFree = adFree || backedUp;
  }

  /// Okunamayan kayıt: ilk kayıtta ezilmeden önce [_brokenKey]'e saklanır,
  /// yarım kalmış JSON'daki tam kimlikler kurtarılır ve oyuncuya not düşer.
  void _salvage(Object stored) {
    final raw = '$stored';
    // Kayıt yeniden bozulursa ilk yedek ezilmesin: kurtarılabilecek en çok
    // keşif çoğu zaman ilkindedir.
    _prefs.setString(
      _prefs.containsKey(_brokenKey) ? _brokenLastKey : _brokenKey,
      raw,
    );
    final list = raw.indexOf('"found":[');
    final ids = list < 0
        ? const <String>[]
        : [
            // Kapanış tırnağı olan kimlikler tamdır; yarım kalan sonuncusu atılır.
            for (final m in RegExp(
              r'"([^"\\]+)"(?=\s*(,|$))',
            ).allMatches(raw.substring(list + 9).split(']').first))
              if (book.items.containsKey(m[1])) m[1]!,
          ];
    found = {...ids}.toList();
    salvaged = found.where((id) => !book.items[id]!.base).length;
    saveNotice = salvaged > 0 ? 'saveRecovered' : 'saveLost';
    debugPrint('Bozuk kayıt saklandı; $salvaged keşif kurtarıldı.');
  }

  void _save() {
    if (_readOnly) return;
    _prefs
        .setString(
          _prefsKey,
          jsonEncode({
            'v': saveVersion,
            'found': found,
            'fresh': _fresh.toList(),
            'opusShown': opusShown,
            'hints': {
              'charges': hintCharges,
              'progress': hintProgress,
              'active': _activeHintKey,
            },
            'adFree': adFree,
            'adsSinceOffer': adsSinceOffer,
            'settings': {
              'sound': sound,
              'haptic': haptic.name,
              'reduce': reduceMotion,
              'lang': lang,
              'size': size.key,
              'sort': sort.name,
            },
          }),
        )
        .then(
          _saved,
          onError: (Object e) {
            debugPrint('Kayıt yazılamadı: $e');
            _saved(false);
          },
        );
  }
}
