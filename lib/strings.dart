import 'package:flutter/foundation.dart' show visibleForTesting;

const _tr = <String, String>{
  'title': 'ALCHEMY\nROOM',
  'tag': "FELSEFE TAŞI'NI KEŞFET",
  'disc': 'Keşfedilen',
  'play': 'OYNA',
  'cont': 'DEVAM ET',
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
  'hintClose': 'Kapat',
  'hintNone': 'Şu an önerebileceğim bir birleştirme yok. Yeni öğeler keşfedince tekrar dene.',
  'hintUnlimited': 'Sınırsız ipucu',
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
  'about': 'Alchemy Room · tarif kitabı v{v}',
  'enc': 'Ansiklopedi',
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
  'disc': 'Discovered',
  'play': 'PLAY',
  'cont': 'CONTINUE',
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
  'hintClose': 'Close',
  'hintNone':
      "I have no suggestion right now. Discover more items and try again.",
  'hintUnlimited': 'Unlimited hints',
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
  'about': 'Alchemy Room · recipe book v{v}',
  'enc': 'Encyclopedia',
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

/// Desteklenen diller ve ayarlarda görünen adları.
const languageNames = {'tr': 'Türkçe', 'en': 'English'};

String tr(String lang, String key) => translations(lang)[key] ?? key;

/// Bir dilin tüm metinleri; testler iki dilin aynı anahtarlara sahip
/// olduğunu denetler (eksik anahtar ekranda adıyla görünürdü).
@visibleForTesting
Map<String, String> translations(String lang) => lang == 'tr' ? _tr : _en;

/// Dile göre büyük harf. `toUpperCase` Türkçeyi bilmez ('his' → 'HIS');
/// Türkçede i → İ, ı → I olur.
String upper(String lang, String s) => lang == 'tr'
    ? s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase()
    : s.toUpperCase();

/// Arama için küçük harf. `toLowerCase` Türkçeyi bilmez ('Işık' → 'işık'),
/// bu yüzden I/ı/İ/i aynı harf sayılır: "ışık", "ISIK" ve "Işık" eşleşir;
/// İngilizce isimler ("Iron") de bozulmaz.
String searchKey(String s) =>
    s.replaceAll('İ', 'i').toLowerCase().replaceAll('ı', 'i');

/// Türk alfabesinin sırası; İngilizce isimlerde fazladan q, w, x de var.
const _trAlphabet = 'abcçdefgğhıijklmnoöpqrsştuüvwxyz';

/// Alfabetik sıralama. `compareTo` karakter koduna bakar ve Ç, Ğ, İ, Ö, Ş, Ü
/// ile başlayanları Z'nin arkasına atar; burada her harf kendi yerinde durur.
/// İngilizce isimler için de doğru sonuç verir.
int compareText(String lang, String a, String b) {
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
