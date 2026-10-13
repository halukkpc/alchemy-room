"""Google Play ve App Store mağaza metinlerini 10 dilde üretir.

python tool/store_listing.py <klasör>

Metinler bu dosyada (T); karakter sınırları (LIMITS) aşılırsa hiçbir şey
yazılmaz. <klasör>'e iki dosya yazılır: Play'in uygulama adı, kısa ve tam
açıklaması; App Store'un adı, alt başlığı, tanıtım metni, anahtar kelimeleri
ve açıklaması. Sayılar (382 öğe, 26 kategori, 1.700+ tarif) oyun içeriği
değişirse elle güncellenmeli.
"""
import os, sys

PRIVACY = 'https://bobigames.net/alchemy-room/privacy/'

# dil: (adı, Play yerel ayarı, App Store yerel ayarı)
LOCALES = {
    'en': ('English', 'en-US (ayrıca en-GB)', 'English (U.K.) — ana dil; aynı metin English (U.S.) için de'),
    'tr': ('Türkçe', 'tr-TR', 'Turkish'),
    'de': ('Deutsch', 'de-DE', 'German'),
    'el': ('Ελληνικά', 'el-GR', 'Greek'),
    'es': ('Español', 'es-ES (aynı metin es-419 için de)', 'Spanish (Spain) — aynı metin Spanish (Mexico) için de'),
    'fr': ('Français', 'fr-FR', 'French'),
    'it': ('Italiano', 'it-IT', 'Italian'),
    'ja': ('日本語', 'ja-JP', 'Japanese'),
    'pt': ('Português', 'pt-BR', 'Portuguese (Brazil)'),
    'ru': ('Русский', 'ru-RU', 'Russian'),
}

T = {}

T['en'] = dict(
    short="Combine the four elements, discover 382 items, find the Philosopher's Stone.",
    subtitle="Find the Philosopher's Stone",
    promo="Combine Air, Fire, Water and Earth, discover 382 items, read their stories in the encyclopedia and complete the Great Work to create the Philosopher's Stone.",
    keywords="elements,combine,craft,puzzle,philosopher stone,merge,discover,encyclopedia,potion,magic,science",
    full="""Alchemy Room is a calm crafting puzzle about discovery. Start with the four classical elements – Air, Fire, Water and Earth – and combine them to create everything else: from mist and lava to dragons, cities and electricity. Your final goal is the alchemists' oldest dream: the Philosopher's Stone.

HOW TO PLAY
• Tap an item or drag it onto the workbench.
• Drop one item onto another to combine them.
• Long-press any item to read about it in the encyclopedia.
• Stuck? A hint shows you two items worth combining.

WHAT'S INSIDE
• 382 items to discover across 26 categories, from weather and animals to science, society and magic
• Over 1,700 recipes – many items can be made in more than one way
• The Great Work: follow the four stages of alchemy – Nigredo, Albedo, Citrinitas and Rubedo – to the Philosopher's Stone
• An encyclopedia with a short note on every item you discover, plus a guide to the history and key ideas of alchemy
• Search and category filters to find any item quickly
• 10 languages: English, Turkish, German, Greek, Spanish, French, Italian, Japanese, Portuguese and Russian
• Adjustable piece size, sound, vibration and reduced motion

PLAY AT YOUR OWN PACE
No timers, no lives and no account needed. Your progress is saved on your device.

ADS
Alchemy Room shows occasional ads. A one-time in-app purchase removes interstitial ads. You can also watch an optional rewarded ad for an extra hint.""")

T['tr'] = dict(
    short="Dört elementi birleştir, 382 öğe keşfet ve Felsefe Taşı'nı bul.",
    subtitle="Felsefe Taşı'nı keşfet",
    promo="Hava, Ateş, Su ve Toprak'ı birleştir, 382 öğe keşfet, hikâyelerini ansiklopedide oku ve Büyük Eser'i tamamlayıp Felsefe Taşı'nı yarat.",
    keywords="simya,element,birleştir,bulmaca,felsefe taşı,keşif,ansiklopedi,iksir,büyü,zeka,yaratma",
    full="""Alchemy Room, keşfetmeye dayalı sakin bir birleştirme bulmacası. Dört klasik elementle – Hava, Ateş, Su ve Toprak – başla ve onları birleştirerek her şeyi yarat: sisten ve lavdan ejderhalara, şehirlere ve elektriğe kadar. Nihai hedefin, simyacıların en eski hayali: Felsefe Taşı.

NASIL OYNANIR
• Bir öğeye dokun ya da onu çalışma alanına sürükle.
• Bir öğeyi diğerinin üstüne bırakarak birleştir.
• Ansiklopedide okumak için herhangi bir öğeye uzun bas.
• Takıldın mı? İpucu, birleştirmeye değer iki öğeyi gösterir.

İÇİNDE NELER VAR
• Hava olaylarından hayvanlara, bilimden topluma ve büyüye 26 kategoride keşfedilecek 382 öğe
• 1.700'den fazla tarif; birçok öğe birden fazla yolla elde edilebilir
• Büyük Eser: simyanın dört evresini – Nigredo, Albedo, Citrinitas ve Rubedo – izleyerek Felsefe Taşı'na ulaş
• Keşfettiğin her öğe için kısa bir not içeren ansiklopedi ve simyanın tarihini ve temel kavramlarını anlatan bir rehber
• Aradığın öğeyi hızla bulmak için arama ve kategori filtreleri
• 10 dil: Türkçe, İngilizce, Almanca, Yunanca, İspanyolca, Fransızca, İtalyanca, Japonca, Portekizce ve Rusça
• Ayarlanabilir parça boyutu, ses, titreşim ve azaltılmış hareket

KENDİ HIZINDA OYNA
Süre sınırı, can sistemi ya da hesap yok. İlerlemen cihazında kaydedilir.

REKLAMLAR
Alchemy Room'da zaman zaman reklam gösterilir. Tek seferlik bir uygulama içi satın alma, geçiş reklamlarını kaldırır. Ekstra ipucu için isteğe bağlı ödüllü reklam da izleyebilirsin.""")

T['de'] = dict(
    short="Kombiniere vier Elemente zu 382 Entdeckungen und finde den Stein der Weisen.",
    subtitle="Finde den Stein der Weisen",
    promo="Kombiniere Luft, Feuer, Wasser und Erde, entdecke 382 Elemente, lies ihre Geschichten in der Enzyklopädie und vollende das Große Werk: den Stein der Weisen.",
    keywords="Alchemie,Elemente,kombinieren,Rätsel,Stein der Weisen,entdecken,Enzyklopädie,Trank,Magie,Puzzle",
    full="""Alchemy Room ist ein ruhiges Kombinationsrätsel rund ums Entdecken. Beginne mit den vier klassischen Elementen – Luft, Feuer, Wasser und Erde – und kombiniere sie zu allem Weiteren: von Nebel und Lava bis zu Drachen, Städten und Elektrizität. Dein Ziel ist der älteste Traum der Alchemisten: der Stein der Weisen.

SO WIRD GESPIELT
• Tippe auf ein Element oder ziehe es auf die Werkbank.
• Lass ein Element auf ein anderes fallen, um sie zu kombinieren.
• Halte ein Element gedrückt, um in der Enzyklopädie darüber zu lesen.
• Du kommst nicht weiter? Ein Tipp zeigt dir zwei Elemente, die sich zu kombinieren lohnen.

DAS ERWARTET DICH
• 382 Elemente in 26 Kategorien – von Wetter und Tieren bis zu Wissenschaft, Gesellschaft und Magie
• Über 1.700 Rezepte – viele Elemente lassen sich auf mehreren Wegen herstellen
• Das Große Werk: Folge den vier Stufen der Alchemie – Nigredo, Albedo, Citrinitas und Rubedo – bis zum Stein der Weisen
• Eine Enzyklopädie mit einem kurzen Text zu jedem entdeckten Element und ein Leitfaden zu Geschichte und Grundideen der Alchemie
• Suche und Kategoriefilter, um jedes Element schnell zu finden
• 10 Sprachen: Deutsch, Englisch, Türkisch, Griechisch, Spanisch, Französisch, Italienisch, Japanisch, Portugiesisch und Russisch
• Einstellbare Größe der Elemente, Ton, Vibration und reduzierte Bewegung

SPIELE IN DEINEM TEMPO
Keine Zeitlimits, keine Leben, kein Konto nötig. Dein Fortschritt wird auf deinem Gerät gespeichert.

WERBUNG
Alchemy Room zeigt gelegentlich Werbung. Ein einmaliger In-App-Kauf entfernt die Zwischenwerbung. Für einen zusätzlichen Tipp kannst du freiwillig ein Werbevideo mit Belohnung ansehen.""")

T['el'] = dict(
    short="Συνδύασε τα τέσσερα στοιχεία, κάνε 382 ανακαλύψεις, βρες τη Φιλοσοφική λίθο.",
    subtitle="Βρες τη Φιλοσοφική λίθο",
    promo="Συνδύασε Αέρα, Φωτιά, Νερό και Γη, ανακάλυψε 382 στοιχεία, διάβασε τις ιστορίες τους στην εγκυκλοπαίδεια και ολοκλήρωσε το Μέγα Έργο: τη Φιλοσοφική λίθο.",
    keywords="αλχημεία,στοιχεία,συνδυασμός,γρίφος,φιλοσοφική λίθος,ανακάλυψη,εγκυκλοπαίδεια,μαγεία,παζλ",
    full="""Το Alchemy Room είναι ένα χαλαρό παιχνίδι συνδυασμών που βασίζεται στην ανακάλυψη. Ξεκίνα με τα τέσσερα κλασικά στοιχεία – Αέρα, Φωτιά, Νερό και Γη – και συνδύασέ τα για να δημιουργήσεις όλα τα υπόλοιπα: από την ομίχλη και τη λάβα μέχρι δράκους, πόλεις και ηλεκτρισμό. Ο τελικός σου στόχος είναι το αρχαιότερο όνειρο των αλχημιστών: η Φιλοσοφική λίθος.

ΠΩΣ ΠΑΙΖΕΤΑΙ
• Πάτησε ένα στοιχείο ή σύρ' το στον πάγκο.
• Άφησε ένα στοιχείο πάνω σε άλλο για να τα συνδυάσεις.
• Πάτησε παρατεταμένα ένα στοιχείο για να διαβάσεις γι' αυτό στην εγκυκλοπαίδεια.
• Κόλλησες; Η βοήθεια σού δείχνει δύο στοιχεία που αξίζει να συνδυάσεις.

ΤΙ ΠΕΡΙΕΧΕΙ
• 382 στοιχεία για να ανακαλύψεις σε 26 κατηγορίες, από τον καιρό και τα ζώα μέχρι την επιστήμη, την κοινωνία και τη μαγεία
• Πάνω από 1.700 συνταγές – πολλά στοιχεία φτιάχνονται με περισσότερους από έναν τρόπους
• Το Μέγα Έργο: ακολούθησε τα τέσσερα στάδια της αλχημείας – Nigredo, Albedo, Citrinitas και Rubedo – ως τη Φιλοσοφική λίθο
• Μια εγκυκλοπαίδεια με ένα σύντομο κείμενο για κάθε στοιχείο που ανακαλύπτεις και έναν οδηγό για την ιστορία και τις βασικές ιδέες της αλχημείας
• Αναζήτηση και φίλτρα κατηγοριών για να βρίσκεις γρήγορα κάθε στοιχείο
• 10 γλώσσες: Ελληνικά, Αγγλικά, Τουρκικά, Γερμανικά, Ισπανικά, Γαλλικά, Ιταλικά, Ιαπωνικά, Πορτογαλικά και Ρωσικά
• Ρυθμίσεις για μέγεθος στοιχείων, ήχο, δόνηση και μειωμένη κίνηση

ΠΑΙΞΕ ΜΕ ΤΟΝ ΔΙΚΟ ΣΟΥ ΡΥΘΜΟ
Χωρίς χρονόμετρα, χωρίς ζωές, χωρίς λογαριασμό. Η πρόοδός σου αποθηκεύεται στη συσκευή σου.

ΔΙΑΦΗΜΙΣΕΙΣ
Το Alchemy Room εμφανίζει περιστασιακά διαφημίσεις. Μια εφάπαξ αγορά μέσα στην εφαρμογή καταργεί τις διαφημίσεις πλήρους οθόνης. Μπορείς επίσης να δεις προαιρετικά μια διαφήμιση με ανταμοιβή για επιπλέον βοήθεια.""")

T['es'] = dict(
    short="Combina los cuatro elementos, haz 382 hallazgos y encuentra la Piedra filosofal.",
    subtitle="Encuentra la Piedra filosofal",
    promo="Combina Aire, Fuego, Agua y Tierra, descubre 382 elementos, lee sus historias en la enciclopedia y completa la Gran Obra para crear la Piedra filosofal.",
    keywords="alquimia,elementos,combinar,puzle,piedra filosofal,descubrir,enciclopedia,poción,magia,crear",
    full="""Alchemy Room es un tranquilo puzle de combinaciones centrado en el descubrimiento. Empieza con los cuatro elementos clásicos – Aire, Fuego, Agua y Tierra – y combínalos para crear todo lo demás: de la niebla y la lava a dragones, ciudades y electricidad. Tu objetivo final es el sueño más antiguo de los alquimistas: la Piedra filosofal.

CÓMO SE JUEGA
• Toca un elemento o arrástralo a la mesa.
• Suelta un elemento sobre otro para combinarlos.
• Mantén pulsado cualquier elemento para leer sobre él en la enciclopedia.
• ¿Te atascaste? Una pista te muestra dos elementos que vale la pena combinar.

QUÉ INCLUYE
• 382 elementos por descubrir en 26 categorías, del clima y los animales a la ciencia, la sociedad y la magia
• Más de 1.700 recetas: muchos elementos se pueden crear de más de una forma
• La Gran Obra: sigue las cuatro etapas de la alquimia – Nigredo, Albedo, Citrinitas y Rubedo – hasta la Piedra filosofal
• Una enciclopedia con una breve nota sobre cada elemento que descubras y una guía sobre la historia y las ideas clave de la alquimia
• Búsqueda y filtros por categoría para encontrar cualquier elemento rápidamente
• 10 idiomas: español, inglés, turco, alemán, griego, francés, italiano, japonés, portugués y ruso
• Tamaño de las piezas, sonido, vibración y movimiento reducido ajustables

JUEGA A TU RITMO
Sin cronómetros, sin vidas y sin necesidad de cuenta. Tu progreso se guarda en tu dispositivo.

ANUNCIOS
Alchemy Room muestra anuncios ocasionalmente. Una compra única dentro de la aplicación elimina los anuncios intersticiales. También puedes ver un anuncio con recompensa opcional para obtener una pista extra.""")

T['fr'] = dict(
    short="Combine les 4 éléments, fais 382 découvertes et trouve la Pierre philosophale.",
    subtitle="Trouve la Pierre philosophale",
    promo="Combine l'Air, le Feu, l'Eau et la Terre, découvre 382 éléments, lis leur histoire dans l'encyclopédie et accomplis le Grand Œuvre : la Pierre philosophale.",
    keywords="alchimie,éléments,combiner,puzzle,pierre philosophale,découvrir,encyclopédie,potion,magie,créer",
    full="""Alchemy Room est un puzzle de combinaison paisible, tout entier tourné vers la découverte. Commence avec les quatre éléments classiques – l'Air, le Feu, l'Eau et la Terre – et combine-les pour créer tout le reste : de la brume et de la lave jusqu'aux dragons, aux villes et à l'électricité. Ton but ultime est le plus vieux rêve des alchimistes : la Pierre philosophale.

COMMENT JOUER
• Touche un élément ou fais-le glisser sur l'établi.
• Dépose un élément sur un autre pour les combiner.
• Appuie longuement sur un élément pour lire sa fiche dans l'encyclopédie.
• Bloqué ? Un indice te montre deux éléments qu'il vaut la peine de combiner.

AU PROGRAMME
• 382 éléments à découvrir dans 26 catégories, de la météo et des animaux à la science, la société et la magie
• Plus de 1 700 recettes : de nombreux éléments peuvent être obtenus de plusieurs façons
• Le Grand Œuvre : suis les quatre étapes de l'alchimie – Nigredo, Albedo, Citrinitas et Rubedo – jusqu'à la Pierre philosophale
• Une encyclopédie avec une courte note sur chaque élément découvert et un guide sur l'histoire et les grandes idées de l'alchimie
• Recherche et filtres par catégorie pour trouver rapidement n'importe quel élément
• 10 langues : français, anglais, turc, allemand, grec, espagnol, italien, japonais, portugais et russe
• Taille des pièces, son, vibrations et réduction des animations réglables

JOUE À TON RYTHME
Pas de chronomètre, pas de vies, pas de compte à créer. Ta progression est enregistrée sur ton appareil.

PUBLICITÉS
Alchemy Room affiche des publicités de temps en temps. Un achat intégré unique supprime les publicités interstitielles. Tu peux aussi regarder une publicité avec récompense facultative pour obtenir un indice supplémentaire.""")

T['it'] = dict(
    short="Combina i quattro elementi, fai 382 scoperte e trova la Pietra filosofale.",
    subtitle="Trova la Pietra filosofale",
    promo="Combina Aria, Fuoco, Acqua e Terra, scopri 382 elementi, leggi le loro storie nell'enciclopedia e compi la Grande Opera per creare la Pietra filosofale.",
    keywords="alchimia,elementi,combinare,puzzle,pietra filosofale,scoprire,enciclopedia,pozione,magia,creare",
    full="""Alchemy Room è un rilassante puzzle di combinazioni dedicato alla scoperta. Inizia con i quattro elementi classici – Aria, Fuoco, Acqua e Terra – e combinali per creare tutto il resto: dalla nebbia e dalla lava fino a draghi, città ed elettricità. Il tuo obiettivo finale è il sogno più antico degli alchimisti: la Pietra filosofale.

COME SI GIOCA
• Tocca un elemento o trascinalo sul banco.
• Lascia un elemento sopra un altro per combinarli.
• Tieni premuto un elemento per leggerne la voce nell'enciclopedia.
• Bloccato? Un suggerimento ti mostra due elementi che vale la pena combinare.

COSA TROVERAI
• 382 elementi da scoprire in 26 categorie, dal meteo e dagli animali alla scienza, alla società e alla magia
• Oltre 1.700 ricette: molti elementi si possono ottenere in più modi
• La Grande Opera: segui le quattro fasi dell'alchimia – Nigredo, Albedo, Citrinitas e Rubedo – fino alla Pietra filosofale
• Un'enciclopedia con una breve nota su ogni elemento scoperto e una guida alla storia e alle idee chiave dell'alchimia
• Ricerca e filtri per categoria per trovare subito qualsiasi elemento
• 10 lingue: italiano, inglese, turco, tedesco, greco, spagnolo, francese, giapponese, portoghese e russo
• Dimensione dei pezzi, suono, vibrazione e riduzione del movimento regolabili

GIOCA AL TUO RITMO
Niente timer, niente vite, nessun account richiesto. I tuoi progressi vengono salvati sul dispositivo.

PUBBLICITÀ
Alchemy Room mostra occasionalmente annunci pubblicitari. Un acquisto in-app una tantum rimuove gli annunci interstitial. Puoi anche guardare un annuncio con premio facoltativo per ottenere un suggerimento extra.""")

T['ja'] = dict(
    short="四元素を組み合わせて382のアイテムを発見し、賢者の石を見つけよう。",
    subtitle="賢者の石を見つけよう",
    promo="空気・火・水・土を組み合わせて382のアイテムを発見。百科事典で物語を読み、大いなる業を完成させて賢者の石を生み出そう。",
    keywords="錬金術,元素,組み合わせ,パズル,賢者の石,発見,百科事典,魔法,クラフト,ポーション,謎解き",
    full="""Alchemy Roomは、発見を楽しむ穏やかな組み合わせパズルです。空気・火・水・土の四元素から始めて、それらを組み合わせ、あらゆるものを生み出しましょう。霧や溶岩から、ドラゴン、都市、電気まで。最終目標は、錬金術師たちの最も古い夢「賢者の石」です。

遊び方
• アイテムをタップするか、作業台へドラッグします。
• アイテムを別のアイテムの上に重ねると組み合わせられます。
• アイテムを長押しすると、百科事典で解説を読めます。
• 行き詰まったら、ヒントが組み合わせるべき2つのアイテムを教えてくれます。

主な特徴
• 天気や動物から科学、社会、魔法まで、26のカテゴリに382のアイテム
• 1,700以上のレシピ。多くのアイテムは複数の方法で作れます
• 大いなる業：ニグレド、アルベド、キトリニタス、ルベドの四段階をたどり、賢者の石へ
• 発見したすべてのアイテムの短い解説と、錬金術の歴史や基本的な考え方を紹介するガイドを収録した百科事典
• 検索とカテゴリ絞り込みで、どのアイテムもすぐに見つかります
• 10言語対応：日本語、英語、トルコ語、ドイツ語、ギリシャ語、スペイン語、フランス語、イタリア語、ポルトガル語、ロシア語
• ピースの大きさ、サウンド、振動、モーションの軽減を調整可能

自分のペースで
制限時間もライフもなく、アカウントも不要です。進行状況は端末に保存されます。

広告について
Alchemy Roomでは時々広告が表示されます。1回限りのアプリ内課金で、インタースティシャル広告を非表示にできます。また、任意でリワード広告を視聴して、ヒントを1つ追加で獲得することもできます。""")

T['pt'] = dict(
    short="Combine os quatro elementos, faça 382 descobertas e encontre a Pedra filosofal.",
    subtitle="Encontre a Pedra filosofal",
    promo="Combine Ar, Fogo, Água e Terra, descubra 382 itens, leia suas histórias na enciclopédia e conclua a Grande Obra para criar a Pedra filosofal.",
    keywords="alquimia,elementos,combinar,quebra-cabeça,pedra filosofal,descobrir,enciclopédia,poção,magia",
    full="""Alchemy Room é um quebra-cabeça de combinações tranquilo, feito para quem gosta de descobrir. Comece com os quatro elementos clássicos – Ar, Fogo, Água e Terra – e combine-os para criar todo o resto: da névoa e da lava a dragões, cidades e eletricidade. Seu objetivo final é o sonho mais antigo dos alquimistas: a Pedra filosofal.

COMO JOGAR
• Toque em um item ou arraste-o para a bancada.
• Solte um item sobre outro para combiná-los.
• Mantenha um item pressionado para ler sobre ele na enciclopédia.
• Travou? Uma dica mostra dois itens que vale a pena combinar.

O QUE VOCÊ VAI ENCONTRAR
• 382 itens para descobrir em 26 categorias, do clima e dos animais à ciência, à sociedade e à magia
• Mais de 1.700 receitas: muitos itens podem ser criados de mais de uma maneira
• A Grande Obra: siga as quatro etapas da alquimia – Nigredo, Albedo, Citrinitas e Rubedo – até a Pedra filosofal
• Uma enciclopédia com uma nota curta sobre cada item descoberto e um guia sobre a história e as ideias centrais da alquimia
• Busca e filtros por categoria para encontrar qualquer item rapidamente
• 10 idiomas: português, inglês, turco, alemão, grego, espanhol, francês, italiano, japonês e russo
• Tamanho das peças, som, vibração e redução de movimento ajustáveis

JOGUE NO SEU RITMO
Sem cronômetro, sem vidas e sem precisar de conta. Seu progresso fica salvo no seu dispositivo.

ANÚNCIOS
Alchemy Room exibe anúncios ocasionalmente. Uma compra única no app remove os anúncios intersticiais. Você também pode assistir a um anúncio premiado opcional para ganhar uma dica extra.""")

T['ru'] = dict(
    short="Соединяй четыре стихии, сделай 382 открытия и найди философский камень.",
    subtitle="Найди философский камень",
    promo="Соединяй Воздух, Огонь, Воду и Землю, открой 382 предмета, читай их истории в энциклопедии и заверши Великое делание — создай философский камень.",
    keywords="алхимия,стихии,элементы,соединить,головоломка,философский камень,открытия,энциклопедия,магия",
    full="""Alchemy Room — спокойная головоломка, в которой главное — открытия. Начни с четырёх классических стихий — Воздуха, Огня, Воды и Земли — и соединяй их, чтобы создать всё остальное: от тумана и лавы до драконов, городов и электричества. Твоя главная цель — древнейшая мечта алхимиков: философский камень.

КАК ИГРАТЬ
• Коснись предмета или перетащи его на верстак.
• Положи один предмет на другой, чтобы соединить их.
• Удерживай предмет, чтобы прочитать о нём в энциклопедии.
• Застрял? Подсказка покажет два предмета, которые стоит соединить.

ЧТО ВНУТРИ
• 382 предмета в 26 категориях — от погоды и животных до науки, общества и магии
• Более 1700 рецептов: многие предметы можно получить несколькими способами
• Великое делание: пройди четыре стадии алхимии — нигредо, альбедо, цитринитас и рубедо — до философского камня
• Энциклопедия с короткой заметкой о каждом открытом предмете и путеводитель по истории и главным идеям алхимии
• Поиск и фильтры по категориям, чтобы быстро найти любой предмет
• 10 языков: русский, английский, турецкий, немецкий, греческий, испанский, французский, итальянский, японский и португальский
• Настройка размера фишек, звука, вибрации и уменьшения анимации

ИГРАЙ В СВОЁМ ТЕМПЕ
Никаких таймеров, жизней и учётных записей. Прогресс сохраняется на устройстве.

РЕКЛАМА
В Alchemy Room время от времени показывается реклама. Разовая покупка в приложении отключает полноэкранную рекламу. Также можно по желанию посмотреть рекламу с вознаграждением, чтобы получить дополнительную подсказку.""")

LIMITS = {'short': 80, 'subtitle': 30, 'promo': 170, 'keywords': 100, 'full': 4000}
ORDER = ['en', 'tr', 'de', 'el', 'es', 'fr', 'it', 'ja', 'pt', 'ru']


def check():
    bad = []
    for l in ORDER:
        for k, n in LIMITS.items():
            v = T[l][k]
            if len(v) > n:
                bad.append((l, k, len(v), n))
        if ', ' in T[l]['keywords'] or len(set(T[l]['keywords'].split(','))) != len(T[l]['keywords'].split(',')):
            bad.append((l, 'keywords format'))
    return bad


SEP = '=' * 72


def field(name, value, limit=None):
    head = f'--- {name}' + (f' ({len(value)}/{limit} karakter)' if limit else '') + ' ---'
    return f'{head}\n{value}\n'


def play():
    out = [SEP, 'ALCHEMY ROOM — GOOGLE PLAY MAĞAZA GİRİŞİ (10 dil)', SEP, '',
           'Play Console > Mağaza varlığı > Ana mağaza girişi.',
           'Varsayılan dil, uygulama oluşturulurken seçilen dildir; diğer diller "Çevirileri yönet" ile eklenir.',
           'Her dilde: Uygulama adı (30), Kısa açıklama (80), Tam açıklama (4000).',
           'Görseller: screenshots/play/<dil>/ (8 telefon ekran görüntüsü + feature_graphic.png).',
           f'Gizlilik politikası: {PRIVACY}',
           'Not: "ücretsiz", "en iyi", "#1" gibi ifadeler ve sıralama iddiaları kullanılmadı (Play meta veri politikası).', '']
    for l in ORDER:
        t = T[l]
        out += [SEP, f'{LOCALES[l][0]} — Play yerel ayarı: {LOCALES[l][1]}', SEP, '',
                field('Uygulama adı', 'Alchemy Room', 30),
                field('Kısa açıklama', t['short'], 80),
                field('Tam açıklama', t['full'], 4000), '']
    return '\n'.join(out)


def appstore():
    out = [SEP, 'ALCHEMY ROOM — APP STORE CONNECT METİNLERİ (10 dil)', SEP, '',
           'App Information (uygulama düzeyi, dile göre): Name (30), Subtitle (30), Privacy Policy URL.',
           'Sürüm sayfası (1.0, dile göre): Promotional Text (170), Description (4000), Keywords (100), Support URL, Marketing URL (isteğe bağlı).',
           '"What\'s New" ilk sürümde gösterilmez; boş kalabilir.',
           'Keywords: virgülle ayrılır, virgülden sonra boşluk yok; uygulama adındaki kelimeler (alchemy, room) zaten aranır.',
           'Görseller: screenshots/appstore/<dil>/ (iPhone 6.9", 1290×2796, 8 adet).',
           '',
           f'Privacy Policy URL (bütün diller): {PRIVACY}',
           'Support URL (bütün diller, öneri): https://bobigames.net/  — sayfada bir iletişim yolu (e-posta) bulunmalı.',
           'Marketing URL: boş bırakılabilir.',
           'Copyright (sürüm sayfası, tek alan): "2026 <yasal ad>" — yasal ad/şirket adını sen gir.',
           '']
    for l in ORDER:
        t = T[l]
        out += [SEP, f'{LOCALES[l][0]} — App Store dili: {LOCALES[l][2]}', SEP, '',
                field('Name', 'Alchemy Room', 30),
                field('Subtitle', t['subtitle'], 30),
                field('Promotional Text', t['promo'], 170),
                field('Keywords', t['keywords'], 100),
                field('Description', t['full'], 4000), '']
    return '\n'.join(out)


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    bad = check()
    if bad:
        sys.exit(f'Sınır aşıldı: {bad}')
    desk = sys.argv[1]
    for name, text in (('Alchemy Room - Google Play metinleri.txt', play()),
                       ('Alchemy Room - App Store metinleri.txt', appstore())):
        p = os.path.join(desk, name)
        with open(p, 'w', encoding='utf-8-sig', newline='\r\n') as f:
            f.write(text)
        print(p)
    for l in ORDER:
        print(l, {k: len(T[l][k]) for k in LIMITS})
