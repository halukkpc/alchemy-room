/// Simyacının rütbesi. Rütbeler sırayla alınır, atlanmaz: Felsefe Taşı
/// bulunmadan Adept olunmaz, Adept olmadan da sonrakilere geçilmez.
///
/// Eşikler Büyük Eser kutlamalarının (75, 150, 190, 225 ve Taş) arasındaki
/// boşlukları doldurur; Taş'tan sonra kutlama kalmadığı için son üç rütbe
/// oradadır.
class Rank {
  const Rank(this.id, this.emoji, {this.at = 0, this.stone = false});

  /// Çeviri anahtarları: `rank.<id>` adı, `rankDesc.<id>` açıklaması.
  final String id;
  final String emoji;

  /// Gereken keşif sayısı (temel öğeler dahil). 0'dan küçükse: hepsi.
  final int at;

  /// Sayıyla değil, Felsefe Taşı'yla alınır.
  final bool stone;
}

const ranks = [
  Rank('apprentice', '🧪'),
  Rank('bellows', '🔥', at: 15),
  Rank('journeyman', '⚗️', at: 40),
  Rank('artisan', '📜', at: 110),
  Rank('adept', '💎', stone: true),
  Rank('philosopher', '🦉', at: 270),
  Rank('master', '🧙', at: 330),
  Rank('heir', '🌟', at: -1),
];
