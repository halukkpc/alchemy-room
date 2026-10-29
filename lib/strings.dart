import 'package:flutter/foundation.dart' show visibleForTesting;

import 'l10n/de.dart';
import 'l10n/es.dart';
import 'l10n/ru.dart';
import 'l10n/it.dart';
import 'l10n/el.dart';
import 'l10n/fr.dart';
import 'l10n/pt.dart';
import 'l10n/ja.dart';

// Anahtar adları: ayarlarda g… grup başlığı, l… satır adı, d… satır
// açıklaması (ör. gSound, lSound, dSound); r… sıfırlama penceresi; enc…
// ansiklopedi; hint… ipucu; buy…/offer… satın alma. Noktalı anahtarlar
// koddan kurulur: cat.<kategori>, layer.<n>, opus.<öğe>, hap.<seviye>,
// size.<boy>, sort.<sıra>.
const _tr = <String, String>{
  'title': 'ALCHEMY\nROOM',
  'tag': 'FELSEFE TAŞI’NI KEŞFET',
  'discovered': 'Keşfedilen',
  'play': 'OYNA',
  'continue': 'DEVAM ET',
  'settings': 'Ayarlar',
  'back': 'Geri',
  'clear': 'Çalışma alanını temizle',
  'found': 'Keşif',
  'search': 'Öğe ara…',
  'hint': 'Öğelere dokun ya da aşağıdan sürükle.\nİki öğeyi üst üste bırakarak birleştir.\nAnsiklopedide okumak için öğeye uzun bas.',
  'none': 'Sonuç yok',
  'unlocked': 'Zamanla açıldı',
  'layer.0': 'Tümü',
  'layer.1': 'Doğa',
  'layer.2': 'Yaşam',
  'layer.3': 'Medeniyet',
  'layer.4': 'Toplum',
  'layer.5': 'Kozmik',
  'layer.6': 'Simya',
  'sTitle': 'AYARLAR',
  'gSound': 'Ses ve his',
  'lSound': 'Ses efektleri',
  'dSound': 'Birleştirme ve keşif sesleri',
  'lVib': 'Haptik geri bildirim',
  'dVib': 'Dokunma, birleştirme ve keşiflerde titreşim',
  'hap.off': 'Kapalı',
  'hap.light': 'Hafif',
  'hap.strong': 'Güçlü',
  'hintTitle': 'İpucu',
  'hintText': 'Şu ikisini birleştirmeyi dene',
  'hintPlace': 'Çalışma alanına koy',
  'close': 'Kapat',
  'hintNone': 'Şu an önerebileceğim bir birleştirme yok. Yeni öğeler keşfedince tekrar dene.',
  'hintDone': 'Bütün öğeleri buldun! Önerebileceğim bir birleştirme kalmadı.',
  'hintLeft': 'Kalan ipucu: {n}',
  'hintOut': 'İpucu hakların bitti.',
  'hintNext': 'Yeni hak: {n}/{m} keşif',
  'tooEarly': 'Henüz erken: bu dönüşüm {n} keşiften sonra mümkün',
  'hintAd': 'Reklam izle, ipucu al',
  'hintAdWait': 'Reklam hazırlanıyor…',
  'hintAdSlow': 'Reklam yüklenemiyor. Bağlantını denetle; yeni keşifler de ipucu hakkı kazandırır.',
  'gShop': 'Mağaza',
  'buyTitle': 'Reklamsız',
  'buyDesc': 'Tek seferlik satın alma',
  'buyOwned': 'Satın alındı. Teşekkürler!',
  'buyPending': 'Onay bekleniyor',
  'offerTitle': 'Reklamsız oyna',
  'offerText': 'Oyun aralarındaki reklamlar tek seferlik satın almayla kalkar. İpucu videoları isteğe bağlı kalır.',
  'offerLater': 'Şimdi değil',
  'removeAds': 'Reklamları kaldır',
  'restore': 'Satın almaları geri yükle',
  'restoreNone': 'Bu hesapta geri yüklenecek satın alma bulunamadı.',
  'restoreFail': 'Mağazaya bağlanılamadı. Bağlantını denetleyip yeniden dene.',
  'privacy': 'Gizlilik seçenekleri',
  'dPrivacy': 'Reklam izinlerini değiştir',
  'policy': 'Gizlilik politikası',
  'policyFail': 'Sayfa açılamadı. Tarayıcıda şu adresi açabilirsin: {url}',
  'saveFail': 'Depolama dolu olabilir: ilerleme kaydedilemiyor. Biraz yer aç.',
  'saveLost': 'Kayıt okunamadı, yeni bir oyun başladı.',
  'saveRecovered': 'Kayıt bozulmuştu; keşiflerinden {n} tanesi kurtarıldı.',
  'bootFail':
      'Oyun yüklenemedi. Yeniden dene; sorun sürerse uygulamayı güncelle.',
  'retry': 'Yeniden dene',
  'saveNewer': 'Bu kayıt oyunun daha yeni bir sürümünden. İlerlemen korunuyor ama bu sürüm onu kaydetmeyecek; lütfen oyunu güncelle.',
  'discTitle': 'YENİ ÖĞE KEŞFEDİLDİ',
  'discTap': 'Devam etmek için dokun',
  'discAuto': 'ZAMANLA AÇILDI',
  'hints': 'İpucu',
  'gView': 'Görünüm',
  'lLang': 'Dil',
  'lSize': 'Öğe boyutu',
  'dSize': 'Çalışma alanındaki kutular',
  'size.s': 'Küçük',
  'size.m': 'Orta',
  'size.l': 'Büyük',
  'lSort': 'Envanter sırası',
  'sort.found': 'Keşif sırası',
  'sort.az': 'A – Z',
  'lReduce': 'Animasyonları azalt',
  'dReduce': 'Daha sakin bir arayüz',
  'gStats': 'İstatistikler',
  'items': 'Öğe',
  'pct': 'Tamamlanma',
  'combos': 'Tarif',
  'gData': 'Veri',
  'reset': 'İlerlemeyi sıfırla',
  'rTitle': 'Sıfırlansın mı?',
  'rText': 'Tüm keşifler silinecek ve sadece dört element kalacak. Bu işlem geri alınamaz.',
  'cancel': 'Vazgeç',
  'ok': 'Sıfırla',
  'opusStage': 'BÜYÜK ESER · {n}. EVRE',
  'opusDone': 'BÜYÜK ESER TAMAMLANDI',
  'opus.nigredo': 'Madde çürür ve kararır.\nHer dönüşüm bir ölümle başlar.',
  'opus.albedo': 'Karanlık yıkanıp arınır,\nay ışığı gibi ağarır.',
  'opus.citrinitas': 'Ağarmış madde güneşte sararır.\nŞafak söker.',
  'opus.rubedo': 'Karşıtlar ateşte birleşir,\nmadde kıpkırmızı kesilir.',
  'opus.philosopher_stone':
      'Simya odasının efendisi sensin.\nKeşfe devam edebilirsin.',
  'encyclopedia': 'Ansiklopedi',
  'encTitle': 'ANSİKLOPEDİ',
  'encSearch': 'Keşfedilenlerde ara…',
  'encTabItems': 'Öğeler',
  'encTabGuide': 'Simya',
  'encRead': 'Ansiklopedide oku',
  'encMade': 'Nasıl elde edilir',
  'encUses': 'Neye dönüşür',
  'encHidden': '+{n} gizli tarif',
  'encMore': 'Tümünü göster ({n})',
  'encLess': 'Daha az göster',
  'encNth': '{n}. keşfin',
  'encBase': 'Temel element',
  'encCatalyst': 'Katalizör',
  'encGoal': 'Büyük Eser',
  'cat.primordial': 'İlk Elementler',
  'cat.atmosphere_weather': 'Atmosfer ve Hava Olayları',
  'cat.landforms_geography': 'Yeryüzü Şekilleri',
  'cat.rocks_minerals': 'Kayalar ve Mineraller',
  'cat.waters_liquids': 'Sular ve Sıvılar',
  'cat.micro_organisms': 'Mikroorganizmalar',
  'cat.botany_plants': 'Bitkiler',
  'cat.zoology_animals': 'Hayvanlar',
  'cat.organic_materials': 'Organik Maddeler',
  'cat.materials_building': 'Malzeme ve Yapı',
  'cat.tools_machines': 'Aletler ve Makineler',
  'cat.electronics_digital': 'Elektronik ve Dijital',
  'cat.dwellings_infrastructure': 'Yerleşim ve Altyapı',
  'cat.transportation': 'Ulaşım',
  'cat.humanity_base': 'İnsanlık',
  'cat.professions_skills': 'Meslekler ve Beceriler',
  'cat.food_gastronomy': 'Yemek ve Mutfak',
  'cat.arts_leisure': 'Sanat ve Eğlence',
  'cat.society_history': 'Toplum ve Tarih',
  'cat.science_physics': 'Bilim ve Fizik',
  'cat.supernatural_magic': 'Doğaüstü ve Büyü',
  'cat.morality_philosophy': 'Ahlak ve Felsefe',
  'cat.cosmos_space': 'Kozmos ve Uzay',
  'cat.alchemical_apparatus': 'Simya Aletleri',
  'cat.alchemical_principles': 'Simya İlkeleri',
  'cat.magnum_opus': 'Büyük Eser',
};

const _en = <String, String>{
  'title': 'ALCHEMY\nROOM',
  'tag': "FIND THE PHILOSOPHER'S STONE",
  'discovered': 'Discovered',
  'play': 'PLAY',
  'continue': 'CONTINUE',
  'settings': 'Settings',
  'back': 'Back',
  'clear': 'Clear the workbench',
  'found': 'Found',
  'search': 'Search items…',
  'hint': 'Tap items or drag them from below.\nDrop one onto another to combine.\nLong-press an item to read about it.',
  'none': 'No results',
  'unlocked': 'Unlocked by time',
  'layer.0': 'All',
  'layer.1': 'Nature',
  'layer.2': 'Life',
  'layer.3': 'Tech',
  'layer.4': 'Society',
  'layer.5': 'Cosmos',
  'layer.6': 'Alchemy',
  'sTitle': 'SETTINGS',
  'gSound': 'Sound & feel',
  'lSound': 'Sound effects',
  'dSound': 'Combine and discovery sounds',
  'lVib': 'Haptic feedback',
  'dVib': 'Vibration on taps, combines and discoveries',
  'hap.off': 'Off',
  'hap.light': 'Light',
  'hap.strong': 'Strong',
  'hintTitle': 'Hint',
  'hintText': 'Try combining these two',
  'hintPlace': 'Place on workbench',
  'close': 'Close',
  'hintNone':
      "I have no suggestion right now. Discover more items and try again.",
  'hintDone':
      'You have found every item! There are no combinations left to suggest.',
  'hintLeft': 'Hints left: {n}',
  'hintOut': "You're out of hints.",
  'hintNext': 'Next hint: {n}/{m} discoveries',
  'tooEarly': 'Too early: this transformation needs {n} discoveries',
  'hintAd': 'Watch an ad for a hint',
  'hintAdWait': 'Loading ad…',
  'hintAdSlow': 'The ad can’t load right now. Check your connection; new discoveries also earn hints.',
  'gShop': 'Store',
  'buyTitle': 'No ads',
  'buyDesc': 'One-time purchase',
  'buyOwned': 'Purchased. Thank you!',
  'buyPending': 'Awaiting approval',
  'offerTitle': 'Play without ads',
  'offerText': 'A one-time purchase removes the ads during breaks in play. Hint videos stay optional.',
  'offerLater': 'Not now',
  'removeAds': 'Remove ads',
  'restore': 'Restore purchases',
  'restoreNone': 'No purchases to restore were found for this account.',
  'restoreFail':
      'Couldn’t reach the store. Check your connection and try again.',
  'privacy': 'Privacy options',
  'dPrivacy': 'Change ad consent',
  'policy': 'Privacy policy',
  'policyFail':
      'Couldn’t open the page. You can open this address in a browser: {url}',
  'saveFail': 'Storage may be full: your progress can’t be saved. Please free up some space.',
  'saveLost': 'Your save couldn’t be read, so a new game has started.',
  'saveRecovered':
      'Your save was damaged; {n} of your discoveries were recovered.',
  'bootFail': 'The game couldn’t load. Try again; if it keeps happening, update the app.',
  'retry': 'Try again',
  'saveNewer': 'This save comes from a newer version of the game. Your progress is safe, but this version won’t save it — please update the game.',
  'discTitle': 'NEW ITEM DISCOVERED',
  'discTap': 'Tap to continue',
  'discAuto': 'UNLOCKED BY TIME',
  'hints': 'Hints',
  'gView': 'Display',
  'lLang': 'Language',
  'lSize': 'Item size',
  'dSize': 'Tiles on the workbench',
  'size.s': 'Small',
  'size.m': 'Medium',
  'size.l': 'Large',
  'lSort': 'Inventory order',
  'sort.found': 'Discovery order',
  'sort.az': 'A – Z',
  'lReduce': 'Reduce motion',
  'dReduce': 'A calmer interface',
  'gStats': 'Statistics',
  'items': 'Items',
  'pct': 'Complete',
  'combos': 'Recipes',
  'gData': 'Data',
  'reset': 'Reset progress',
  'rTitle': 'Reset progress?',
  'rText': 'All discoveries will be erased, leaving only the four elements. This cannot be undone.',
  'cancel': 'Cancel',
  'ok': 'Reset',
  'opusStage': 'GREAT WORK · STAGE {n}',
  'opusDone': 'THE GREAT WORK IS COMPLETE',
  'opus.nigredo':
      'Matter rots and blackens.\nEvery transformation begins with a death.',
  'opus.albedo': 'The darkness is washed clean\nand whitens like moonlight.',
  'opus.citrinitas': 'The whitened matter yellows in the sun.\nDawn breaks.',
  'opus.rubedo':
      'The opposites unite in the fire\nand the matter turns crimson.',
  'opus.philosopher_stone':
      'You are master of the alchemy room.\nKeep exploring if you like.',
  'encyclopedia': 'Encyclopedia',
  'encTitle': 'ENCYCLOPEDIA',
  'encSearch': 'Search discoveries…',
  'encTabItems': 'Items',
  'encTabGuide': 'Alchemy',
  'encRead': 'Read in the encyclopedia',
  'encMade': 'How to make it',
  'encUses': 'What it becomes',
  'encHidden': '+{n} hidden recipes',
  'encMore': 'Show all ({n})',
  'encLess': 'Show less',
  'encNth': 'Discovery #{n}',
  'encBase': 'Base element',
  'encCatalyst': 'Catalyst',
  'encGoal': 'Great Work',
  'cat.primordial': 'First Elements',
  'cat.atmosphere_weather': 'Atmosphere & Weather',
  'cat.landforms_geography': 'Landforms',
  'cat.rocks_minerals': 'Rocks & Minerals',
  'cat.waters_liquids': 'Waters & Liquids',
  'cat.micro_organisms': 'Micro-Organisms',
  'cat.botany_plants': 'Plants',
  'cat.zoology_animals': 'Animals',
  'cat.organic_materials': 'Organic Materials',
  'cat.materials_building': 'Materials & Building',
  'cat.tools_machines': 'Tools & Machines',
  'cat.electronics_digital': 'Electronics & Digital',
  'cat.dwellings_infrastructure': 'Dwellings & Infrastructure',
  'cat.transportation': 'Transportation',
  'cat.humanity_base': 'Humanity',
  'cat.professions_skills': 'Professions & Skills',
  'cat.food_gastronomy': 'Food & Gastronomy',
  'cat.arts_leisure': 'Arts & Leisure',
  'cat.society_history': 'Society & History',
  'cat.science_physics': 'Science & Physics',
  'cat.supernatural_magic': 'Supernatural & Magic',
  'cat.morality_philosophy': 'Morality & Philosophy',
  'cat.cosmos_space': 'Cosmos & Space',
  'cat.alchemical_apparatus': 'Alchemical Apparatus',
  'cat.alchemical_principles': 'Alchemical Principles',
  'cat.magnum_opus': 'Great Work',
};

/// Desteklenen diller ve ayarlarda görünen adları (her biri kendi dilinde).
const languageNames = {
  'tr': 'Türkçe',
  'en': 'English',
  'de': 'Deutsch',
  'es': 'Español',
  'ru': 'Русский',
  'it': 'Italiano',
  'el': 'Ελληνικά',
  'fr': 'Français',
  'pt': 'Português (BR)',
  'ja': '日本語',
};

const _byLang = {
  'tr': _tr,
  'en': _en,
  'de': de,
  'es': es,
  'ru': ru,
  'it': it,
  'el': el,
  'fr': fr,
  'pt': pt,
  'ja': ja,
};

String tr(String lang, String key) => translations(lang)[key] ?? key;

/// Bir dilin tüm metinleri; testler bütün dillerin aynı anahtarlara sahip
/// olduğunu denetler (eksik anahtar ekranda adıyla görünürdü).
@visibleForTesting
Map<String, String> translations(String lang) => _byLang[lang] ?? _en;

/// Dile göre büyük harf. `toUpperCase` Türkçeyi bilmez ('his' → 'HIS');
/// Türkçede i → İ, ı → I olur. Yunancada büyük harfle yazılan sözcük
/// vurgu işareti almaz ('Ρύθμιση' → 'ΡΥΘΜΙΣΗ').
String upper(String lang, String s) => switch (lang) {
  'tr' => s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase(),
  'el' => _fold(s.toUpperCase(), _greekTonos),
  _ => s.toUpperCase(),
};

/// Arama için küçük harf. `toLowerCase` Türkçeyi bilmez ('Işık' → 'işık'),
/// bu yüzden I/ı/İ/i aynı harf sayılır: "ışık", "ISIK" ve "Işık" eşleşir;
/// İngilizce isimler ("Iron") de bozulmaz. Vurgu işaretleri de yok sayılır
/// ("cafe" → "Café", "νερο" → "Νερό"); Türkçe harfler (ç, ş, ö, ü) kalır.
///
/// Katakana hiraganaya döner: klavye dönüştürmeden önce "びーる" yazar,
/// "ビール" bulunmalı.
String searchKey(String s) => _fold(
  _hiragana(s)
      .replaceAll('İ', 'i')
      .toLowerCase()
      .replaceAll('ı', 'i')
      // Japonca adlarda satırın bölünmesini engelleyen görünmez birleştirici.
      .replaceAll('\u2060', ''),
  _accents,
);

/// Katakana (ァ–ヶ) harflerini hiragana eşlerine çevirir.
String _hiragana(String s) => String.fromCharCodes(
  s.runes.map((c) => c >= 0x30A1 && c <= 0x30F6 ? c - 0x60 : c),
);

/// Türk alfabesinin sırası; İngilizce isimlerde fazladan q, w, x de var.
const _trAlphabet = 'abcçdefgğhıijklmnoöpqrsştuüvwxyz';

/// Alfabetik sıralama. `compareTo` karakter koduna bakar ve Ç, Ğ, İ, Ö, Ş, Ü
/// ile başlayanları Z'nin arkasına atar; Türkçede her harf kendi yerinde
/// durur. Diğer dillerde vurgulu harf vurgusuz eşinin yanında sıralanır
/// (é → e, ä → a, ё → е); eşitlikte vurgusuz önce gelir.
int compareText(String lang, String a, String b) {
  if (lang != 'tr') {
    String key(String s) => _fold(lowerText(lang, s), _sortFold);
    final d = key(a).compareTo(key(b));
    return d != 0 ? d : lowerText(lang, a).compareTo(lowerText(lang, b));
  }
  int rank(int c) {
    final ch = String.fromCharCode(c);
    final i = _trAlphabet.indexOf(ch);
    // Alfabe dışındakiler (rakam, boşluk, işaret) harflerden önce gelir.
    return i < 0 ? c - 0x10000 : i;
  }

  final x = lowerText(lang, a).runes.toList();
  final y = lowerText(lang, b).runes.toList();
  for (var i = 0; i < x.length && i < y.length; i++) {
    final d = rank(x[i]) - rank(y[i]);
    if (d != 0) return d;
  }
  return x.length - y.length;
}

/// Dile göre küçük harf: Türkçede I → ı, İ → i.
String lowerText(String lang, String s) => lang == 'tr'
    ? s.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase()
    : s.toLowerCase();

String _fold(String s, Map<String, String> table) {
  final b = StringBuffer();
  for (final ch in s.split('')) {
    b.write(table[ch] ?? ch);
  }
  return b.toString();
}

/// Büyük Yunan harflerinden vurgu (tonos) kalkar.
const _greekTonos = {
  'Ά': 'Α', 'Έ': 'Ε', 'Ή': 'Η', 'Ί': 'Ι', 'Ό': 'Ο', 'Ύ': 'Υ', 'Ώ': 'Ω', //
  'ΐ': 'Ϊ', 'ΰ': 'Ϋ', // toUpperCase bu ikisini küçük bırakır
};

/// Aramada yok sayılan vurgular (küçük harf). Türkçe ve Almancada ayrı harf
/// olan ç, ş, ğ, ö, ü, ä, ß ve İspanyolcadaki ñ olduğu gibi kalır.
const _accents = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'å': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', //
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', //
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ý': 'y', 'ÿ': 'y', 'œ': 'oe', 'æ': 'ae',
  'ά': 'α', 'έ': 'ε', 'ή': 'η', 'ί': 'ι', 'ϊ': 'ι', 'ΐ': 'ι', //
  'ό': 'ο', 'ύ': 'υ', 'ϋ': 'υ', 'ΰ': 'υ', 'ώ': 'ω', 'ς': 'σ', //
  'ё': 'е',
};

/// Sıralamada harfin vurgusuz eşi; aramadakilere ek olarak ä, ö, ü, ñ, ç.
const _sortFold = {
  ..._accents,
  'ä': 'a', 'ö': 'o', 'ü': 'u', 'ß': 'ss', 'ñ': 'n', 'ç': 'c', //
};
