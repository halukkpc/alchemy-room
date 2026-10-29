import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ads.dart';
import 'models.dart';
import 'sfx.dart';
import 'store.dart';
import 'strings.dart';

part 'game_save.dart';

/// Dokunsal geri bildirim şiddeti; ayarlardaki seviyeye göre gerçek titreşime çevrilir.
enum Haptic { tick, soft, hard }

/// Titreşim şiddeti ayarı; kayıtta adıyla tutulur.
enum HapticLevel { off, light, strong }

/// Çalışma alanındaki parça boyutu; kayıtta [key] ile tutulur.
enum PieceSize {
  small('s', 56),
  medium('m', 66),
  large('l', 80);

  const PieceSize(this.key, this.px);
  final String key;
  final double px;
}

/// Envanter sırası: keşif sırası ya da alfabetik; kayıtta adıyla tutulur.
enum SortOrder { found, az }

/// Bir ipucu: bu iki öğeyi birleştir, henüz keşfedilmemiş [result] çıkar.
class Hint {
  const Hint(this.a, this.b, this.result);
  final Item a, b, result;
  String get key => RecipeBook.pairKey(a.id, b.id);
}

/// İpucu butonuna basılınca ne olur.
enum HintAccess {
  /// Ücretsiz: gösterilen ipucu henüz çözülmemiş.
  free,

  /// Bir ipucu hakkı harcanır.
  charge,

  /// Hak kalmadı: ipucu için reklam izlenmeli.
  locked,

  /// Önerilebilecek tarif yok; hak harcanmaz.
  none,
}

/// Gösterilmeyi bekleyen bir keşif kutlaması.
class Celebration {
  const Celebration(this.item, {this.from, this.byTime = false});
  final Item item;

  /// Keşfi veren tarif; zamanla açılanlarda yok.
  final (Item, Item)? from;
  final bool byTime;
}

/// Keşifler, ayarlar ve kalıcılık. UI bu nesneyi dinler.
class GameState extends ChangeNotifier {
  GameState(
    this.book,
    this._prefs, {
    this.lore = const Lore.empty(),
    this._player = const SilentSoundPlayer(),
    this.ads = const NoAds(),
    this.store = const NoStore(),
    this.appVersion = '',
    DateTime Function()? clock,
    DateTime Function()? steady,
    String? deviceLanguage,
  }) : _clock = clock ?? DateTime.now,
       _steady = steady ?? clock ?? _monotonic() {
    _sessionStart = _steady();
    _restore(deviceLanguage);
  }

  final RecipeBook book;
  final Lore lore;
  final SharedPreferences _prefs;
  final SoundPlayer _player;
  final Ads ads;
  final Store store;

  /// Uygulamanın mağaza sürümü (pubspec'teki); testlerde boş.
  final String appVersion;
  final DateTime Function() _clock;

  /// Cihaz saatinden bağımsız ilerleyen saat: reklam aralıkları ve oturum
  /// süresi bununla ölçülür, oyuncu saati geri alınca susmaz. Testlerde
  /// verilmezse [_clock] kullanılır.
  final DateTime Function() _steady;

  static DateTime Function() _monotonic() {
    final start = DateTime.now();
    final watch = Stopwatch()..start();
    return () => start.add(watch.elapsed);
  }

  /// Keşif sırasıyla bulunan öğeler; yalnızca okunur, eklemek için
  /// [discover]. Üyelik [has] ile, kümeden sorulur: ipucu araması tüm
  /// tarifleri dolaşır.
  List<String> get found => UnmodifiableListView(_found);

  /// Bulunanları baştan kurar (sıfırlama, kayıttan okuma). Liste kopyalanır:
  /// çağıranın listesi sonradan değişse de liste ile küme ayrışmaz.
  @visibleForTesting
  set found(Iterable<String> ids) {
    _found = [...ids];
    _foundSet = _found.toSet();
    _forgetHint();
  }

  List<String> _found = [];
  Set<String> _foundSet = {};

  /// Bulunmuş ama oyuncunun henüz dokunmadığı öğeler (envanterdeki nokta);
  /// yalnızca okunur, görüldü saymak için [markSeen].
  Set<String> get fresh => UnmodifiableSetView(_fresh);
  Set<String> _fresh = {};

  /// Hedef öğe (Taş) bulunduysa oyun kazanılmıştır.
  bool get won => book.goal != null && has(book.goal!.id);

  /// Ana ekrandaki kürede açılışı oynatılmış Büyük Eser adımı (bkz. [opusLevel]).
  int opusShown = 0;

  /// Sırada bekleyen kutlamalar. Ekranda değil burada durur: birleştirme
  /// ekranından erken çıkılırsa ana ekran gösterir. Kaydedilmez.
  final _celebrations = Queue<Celebration>();

  /// Bir keşif ekranı açık; sıradakiler o kapanınca gelir.
  bool celebrating = false;

  String? _activeHintKey; // gösterilmiş ama henüz çözülmemiş ipucu

  /// Açılışta oyuncuya gösterilecek kayıt notu (metin anahtarı), ör.
  /// `saveNewer`. Ana ekran bir kez gösterip [saveNotice]'ı temizler.
  String? saveNotice;

  /// Bozuk kayıttan kurtarılan keşif sayısı (temel öğeler hariç).
  int salvaged = 0;

  /// Kayıt bu sürümden daha yeni bir biçimde: okunduğu kadar okunur ama
  /// üzerine yazılmaz (eski sürüme dönen oyuncunun ilerlemesi silinmesin).
  bool _readOnly = false;

  /// Üst üste yeni öğe çıkarmayan birleştirme sayısı (tarifsiz çift ya da
  /// zaten bilinen sonuç). Kaydedilmez; keşifte ve ipucunda sıfırlanır.
  int misses = 0;

  /// Bu kadar boş denemeden sonra ipucu butonu nabız gibi atıp parlar.
  static const nudgeAfter = 5;

  /// Kalan ipucu hakkı. Yeni oyunda [startHints]; her [hintEvery] keşifte
  /// bir artar.
  int hintCharges = startHints;
  static const startHints = 3;

  /// Son ipucu hakkından beri yapılan keşif sayısı.
  int hintProgress = 0;
  static const hintEvery = 10;

  /// "Reklamsız" satın alındı: geçiş reklamı gösterilmez. Ödüllü reklam
  /// isteğe bağlı olduğundan ipucu için yine izlenebilir.
  bool adFree = false;

  // Geçiş reklamı kuralları: oyunu tanımayan oyuncuya gösterilmez, oturumun
  // başında ve sık sık gösterilmez; ödüllü reklamdan hemen sonra da.
  static const adFreeDiscoveries = 30;
  static const adSessionGrace = Duration(minutes: 3);
  static const adGap = Duration(minutes: 5);
  late DateTime _sessionStart;
  DateTime? _lastAd;

  // "Reklamsız" önerisi geçiş reklamından sonra açılır: her [offerEvery]
  // reklamda bir ve oturumda en fazla bir kez.
  static const offerEvery = 3;

  /// Son öneriden beri gösterilen geçiş reklamı sayısı.
  int adsSinceOffer = 0;
  bool _offeredThisSession = false;

  /// Arka planda bu kadar kalan uygulamaya dönüş yeni oturum sayılır:
  /// oturum başı reklamsız geçer ve öneri yeniden yapılabilir.
  static const newSessionAfter = Duration(minutes: 30);
  DateTime? _pausedAt;

  bool sound = true;
  bool reduceMotion = false;
  HapticLevel haptic = HapticLevel.strong;
  String lang = 'tr'; // [languageNames] anahtarlarından biri
  PieceSize size = PieceSize.medium;
  SortOrder sort = SortOrder.found;

  static Future<GameState> create() async => GameState(
    await RecipeBook.load(),
    await SharedPreferences.getInstance(),
    lore: await Lore.load(),
    player: AudioSoundPlayer(),
    ads: switch (AdUnits.forPlatform()) {
      final units? => AdMobAds(units),
      null => const NoAds(),
    },
    store: _mobile ? AppStore() : const NoStore(),
    // Sürüm yalnızca ayarlarda gösterilir; okunamazsa açılış durmasın.
    appVersion: await PackageInfo.fromPlatform().then(
      (i) => i.version,
      onError: (_) => '',
    ),
    deviceLanguage: PlatformDispatcher.instance.locale.languageCode,
  );

  static bool get _mobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Mağazayı ve reklamları başlatır. Rıza penceresi açılabileceği için
  /// ilk kare çizildikten sonra çağrılır. Biri takılırsa öteki beklemez:
  /// mağaza cevap vermese de ödüllü reklamla ipucu alınabilmeli.
  Future<void> startServices() async {
    // Hata yukarı çıkmaz: main bunu beklemeden çağırır.
    Future<void> guard(String what, Future<void> f) =>
        f.catchError((Object e) => debugPrint('$what başlatılamadı: $e'));
    await Future.wait([
      guard('Mağaza', store.start(grantAdFree)),
      guard('Reklamlar', ads.start()),
    ]);
  }

  /// İlk açılışta oyunun dili: telefonun dili destekleniyorsa o,
  /// değilse İngilizce.
  static String startLanguage(String code) =>
      languageNames.containsKey(code) ? code : 'en';

  /// [key]'in oyunun dilindeki metni; [args]'taki `{ad}` yer tutucuları
  /// doldurulur: `t('hintLeft', {'n': 3})`.
  String t(String key, [Map<String, Object> args = const {}]) {
    var text = tr(lang, key);
    for (final MapEntry(key: name, :value) in args.entries) {
      text = text.replaceAll('{$name}', '$value');
    }
    return text;
  }

  String label(Item i) => i.label(lang);
  double get pieceSize => size.px;
  bool get started => found.length > book.baseItems.length;
  bool has(String id) => _foundSet.contains(id);

  /// Oyuncunun bildiği tarif sayısı: iki girdisi de sonucu da bulunmuş
  /// (ansiklopedideki "bilinen tarif" ile aynı ölçü).
  int get knownRecipes => book.recipes.entries
      .where((e) => has(e.value) && e.key.split('|').every(has))
      .length;

  /// Bulunan Büyük Eser öğesi sayısı: 1-4 evreler (küredeki halkalar),
  /// 5 Felsefe Taşı. Evreler birbirinden yapıldığı için sırayla gelir.
  int get opusLevel => book.opus.where((i) => has(i.id)).length;

  // ---------------- oyun ----------------

  /// Yeni bir öğe bulunduysa true döner. Kutlamayı sıraya koymaz; onu
  /// çağıran ekran [celebrate] ile yapar.
  bool discover(String id) {
    final item = book.items[id];
    if (item == null || has(id)) return false;
    _found.add(id);
    _foundSet.add(id);
    _forgetHint();
    _fresh.add(id);
    // Çözülen ipucu artık gösterilen ipucu değil; kayda da eskisi yazılmasın.
    if (_activeHintKey case final k? when book.recipes[k] == id) {
      _activeHintKey = null;
    }
    misses = 0;
    if (++hintProgress >= hintEvery) {
      hintProgress = 0;
      hintCharges++;
    }
    _save();
    notifyListeners();
    return true;
  }

  /// İki öğenin birleşimi; tarif yoksa, öğelerden biri henüz bulunmamışsa
  /// ya da sonucun keşif sayısı kilidi açılmadıysa null. Daha önce bulunmuş
  /// sonuç her zaman çıkar.
  String? combine(String a, String b) =>
      has(a) && has(b) && lockedUntil(a, b) == null ? book.combine(a, b) : null;

  /// Tarif doğru ama sonuç keşif sayısı kilidinde bekliyorsa gereken keşif
  /// sayısı; değilse null. Oyuncuya "henüz erken" demek için.
  int? lockedUntil(String a, String b) {
    final res = book.combine(a, b);
    if (res == null || has(res)) return null;
    final min = book.items[res]!.craftMinFound;
    return min != null && found.length < min ? min : null;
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

  /// Kutlamayı sıraya koyar; gösterimi `showCelebrations` yapar.
  void celebrate(Celebration c) => _celebrations.add(c);

  bool get hasCelebrations => _celebrations.isNotEmpty;

  /// Sıradaki kutlamayı çıkarıp verir; sıra boşsa null.
  Celebration? nextCelebration() =>
      _celebrations.isEmpty ? null : _celebrations.removeFirst();

  void markSeen(String id) {
    if (_fresh.remove(id)) {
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

  void reset() {
    found = book.baseItems.map((i) => i.id).toList();
    _fresh = {};
    _celebrations.clear();
    opusShown = 0;
    misses = 0;
    _activeHintKey = null;
    _forgetHint();
    hintCharges = startHints;
    hintProgress = 0;
    _save();
    notifyListeners();
  }

  // ---------------- ipucu ----------------

  /// Eldeki öğelerle yapılabilen, sonucu henüz bulunmamış bir tarif. Yoksa null.
  /// Zamanla açılan öğeler ipucu olarak önerilmez.
  Hint? findHint() {
    if (_hintKnown) return _hint;
    _hintKnown = true;
    return _hint = _searchHint();
  }

  /// [findHint]'in son sonucu. Tarifler taranırken bütün liste dolaşılır;
  /// ipucu butonu ve nabzı bunu art arda sorar. Keşif, sıfırlama ve ipucu
  /// kullanımı sonucu geçersiz kılar ([_forgetHint]).
  Hint? _hint;
  bool _hintKnown = false;
  void _forgetHint() => _hintKnown = false;

  Hint? _searchHint() {
    final active = _activeHintKey;
    if (active != null) {
      final res = book.recipes[active];
      if (res != null && !has(res)) return _toHint(active, res);
      _activeHintKey = null;
    }
    for (final (a, b, result) in book.pairs) {
      if (has(result) || book.items[result]!.autoUnlockAt != null) continue;
      if (has(a) && has(b)) return _toHint(RecipeBook.pairKey(a, b), result);
    }
    return null;
  }

  Hint _toHint(String key, String result) {
    final ids = key.split('|');
    return Hint(book.items[ids[0]]!, book.items[ids[1]]!, book.items[result]!);
  }

  HintAccess get hintAccess {
    final hint = findHint();
    if (hint == null) return HintAccess.none;
    if (hint.key == _activeHintKey) return HintAccess.free;
    return hintCharges > 0 ? HintAccess.charge : HintAccess.locked;
  }

  /// İpucunu verir; gerekirse bir hak harcar. [rewarded] ise oyuncu reklam
  /// izledi ve hak harcanmaz. Hak yoksa ya da önerilecek tarif yoksa null.
  /// Gösterilen ipucu çözülene kadar aynı kalır ve yeniden hak istemez.
  Hint? useHint({bool rewarded = false}) {
    final access = hintAccess;
    if (access == HintAccess.locked && !rewarded) return null;
    final hint = findHint();
    _activeHintKey = hint?.key;
    _forgetHint();
    if (access == HintAccess.charge && !rewarded) hintCharges--;
    misses = 0;
    _save();
    notifyListeners();
    return hint;
  }

  /// İpucu butonuna basıldı: nabız durur (hak kalmasa da).
  void ackHint() {
    if (misses == 0) return;
    misses = 0;
    notifyListeners();
  }

  // ---------------- reklam ve satın alma ----------------

  void grantAdFree() {
    if (adFree) return;
    adFree = true;
    _prefs.setBool(_adFreeKey, true);
    _save();
    notifyListeners();
  }

  /// Ödüllü reklam izletir; ödül hak edildiyse true.
  Future<bool> watchRewarded() async {
    try {
      final earned = await ads.showRewarded();
      _lastAd = _steady();
      return earned;
    } catch (e) {
      // Reklam gösterilemedi: ödül yok, aralık başlamaz.
      debugPrint('Ödüllü reklam gösterilemedi: $e');
      return false;
    }
  }

  /// Şimdi bir geçiş reklamı gösterilebilir mi.
  bool get interstitialDue {
    final now = _steady();
    final last = _lastAd;
    return !adFree &&
        found.length - book.baseItems.length >= adFreeDiscoveries &&
        !hasCelebrations &&
        !celebrating &&
        now.difference(_sessionStart) >= adSessionGrace &&
        (last == null || now.difference(last) >= adGap);
  }

  /// Doğal bir molada (ör. tezgâhtan ana ekrana dönüş) çağrılır; kurallar
  /// uygunsa ve reklam yüklüyse geçiş reklamı gösterir. Gösterdiyse true.
  Future<bool> adBreak() async {
    if (!interstitialDue || !ads.interstitialReady) return false;
    // Gösterim sürerken ikinci bir mola reklam açmasın; gösterilemezse
    // aralık başlamamış sayılır.
    final previous = _lastAd;
    _lastAd = _steady();
    var shown = false;
    try {
      shown = await ads.showInterstitial();
    } catch (e) {
      debugPrint('Geçiş reklamı gösterilemedi: $e');
    }
    if (!shown) {
      _lastAd = previous;
      return false;
    }
    adsSinceOffer++;
    _save();
    return true;
  }

  /// Reklamsız sürüm satın alınabilir: mağaza fiyatı biliyor ve henüz
  /// alınmadı.
  bool get canBuyAdFree => !adFree && store.price.value != null;

  /// Geçiş reklamından sonra "Reklamsız" önerisi açılmalı mı.
  bool get adFreeOfferDue =>
      canBuyAdFree && !_offeredThisSession && adsSinceOffer >= offerEvery;

  void markAdFreeOffered() {
    _offeredThisSession = true;
    adsSinceOffer = 0;
    _save();
  }

  /// Uygulama arka plana gitti.
  void paused() {
    _pausedAt = _clock();
    _pausedSteady = _steady();
  }

  DateTime? _pausedSteady;

  /// Reklamları yeniden başlatmayı dener: ilk açılış çevrimdışıysa hiç
  /// başlamamış olabilirler; yüklenmemiş reklam varsa hemen yeniden istenir.
  void retryAds() {
    ads.start().catchError(
      (Object e) => debugPrint('Reklamlar başlatılamadı: $e'),
    );
  }

  /// Mağazayı yeniden başlatmayı dener: ilk açılış çevrimdışıysa fiyat
  /// alınamamış, satın alma düğmesi gizli kalmış olabilir.
  void retryStore() {
    if (adFree) return;
    store
        .start(grantAdFree)
        .catchError((Object e) => debugPrint('Mağaza başlatılamadı: $e'));
  }

  /// Uygulama öne geldi; uzun süre arka plandaysa yeni oturum başlar.
  void resumed() {
    retryAds();
    retryStore();
    final at = _pausedAt, atSteady = _pausedSteady;
    _pausedAt = _pausedSteady = null;
    if (at == null || atSteady == null) return;
    // Uyuyan telefonda monoton saat durur, cihaz saati geri alınabilir:
    // ikisinin büyüğü arka planda geçen süredir.
    final wall = _clock().difference(at),
        steady = _steady().difference(atSteady);
    if ((wall > steady ? wall : steady) < newSessionAfter) return;
    _sessionStart = _steady();
    _offeredThisSession = false;
  }

  // ---------------- ayarlar ----------------

  void update({
    bool? sound,
    bool? reduceMotion,
    HapticLevel? haptic,
    String? lang,
    PieceSize? size,
    SortOrder? sort,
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
    if (haptic == HapticLevel.off) return;
    final strong = haptic == HapticLevel.strong;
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
  // Okuma, yazma ve bozuk kayıt kurtarma: game_save.dart.

  /// Yazma sonucu. Başarısızsa (ör. depolama dolu) oyuncu oturumda bir kez
  /// uyarılır; sonraki her kayıt yine bütün durumu yazar, yer açılınca hiçbir
  /// şey kaybolmaz.
  void _saved(bool ok) {
    if (ok || _warnedSaveFail) return;
    _warnedSaveFail = true;
    saveNotice = 'saveFail';
    notifyListeners();
  }

  bool _warnedSaveFail = false;
}
