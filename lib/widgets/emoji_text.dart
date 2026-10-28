import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Emojiyi bir kez sabit çözünürlükte görsele çevirip saklar.
///
/// Renkli emoji fontu bitmap'tir; metin olarak her farklı ölçekte (pop,
/// sürükleme, FittedBox) yeniden rasterlenip glif atlasına yazılır. Atlas
/// dolunca glifler boş çiziliyor, madalyonda yalnızca halka kalıyordu.
/// Görsel olarak çizilen emoji atlasa hiç dokunmaz.
///
/// İki çözünürlük var: madalyonlar gibi küçük görünenler için [_small],
/// keşif ekranı gibi büyükler için [_large]. Önbellek tüm öğelerin küçük
/// halini tutacak kadar büyük; ansiklopedide kaydırırken yeniden çizilmez.
class _EmojiRaster {
  _EmojiRaster(this.image, this.width, this.height, this.fontSize);
  final ui.Image image;

  /// [fontSize] boyutundaki piksel ölçüleri.
  final double width, height, fontSize;

  static const _small = 96.0, _large = 192.0;
  static const _maxEntries = 480;
  static final _cache = <String, _EmojiRaster>{}; // ekleme sırasını korur (LRU)

  /// Ekranda [pixels] fiziksel piksel boyunda çizilecek emoji.
  static _EmojiRaster of(String emoji, double pixels) {
    final fontSize = pixels <= _small ? _small : _large;
    final key = '${fontSize.toInt()}:$emoji';
    final hit = _cache.remove(key);
    if (hit != null) return _cache[key] = hit;

    final tp = TextPainter(
      text: TextSpan(
        text: emoji,
        style: TextStyle(
          fontFamily: emojiFont,
          fontSize: fontSize,
          height: 1.15,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = tp.width.ceil().clamp(1, 4096),
        h = tp.height.ceil().clamp(1, 4096);
    final rec = ui.PictureRecorder();
    tp.paint(Canvas(rec), Offset.zero);
    tp.dispose();
    final pic = rec.endRecording();
    final raster = _EmojiRaster(
      pic.toImageSync(w, h),
      w.toDouble(),
      h.toDouble(),
      fontSize,
    );
    pic.dispose();

    _cache[key] = raster;
    // Eskiyen görüntü hemen bırakılır: ekrandaki RawImage kendi kopyasını
    // (clone) tuttuğu için çizim etkilenmez.
    if (_cache.length > _maxEntries) {
      _cache.remove(_cache.keys.first)?.image.dispose();
    }
    return raster;
  }
}

/// Tek ya da birleşik (ör. "🍞🔥") emoji. Kutuya sığmazsa küçülür.
class EmojiText extends StatelessWidget {
  const EmojiText(this.emoji, {super.key, required this.size, this.maxWidth});
  final String emoji;
  final double size;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final parts = emoji.characters;
    if (parts.length == 2) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth ?? size * 1.4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: _BadgedEmoji(parts.first, parts.last, size: size),
        ),
      );
    }
    final r = _EmojiRaster.of(
      emoji,
      size * MediaQuery.devicePixelRatioOf(context),
    );
    final k = size / r.fontSize;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth ?? size * 1.4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: RawImage(
          image: r.image,
          width: r.width * k,
          height: r.height * k,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}

/// İki emojili öğe (ör. "🧱🌊"): ilki büyük, ikincisi sağ altta küçük bir
/// rozet. Yan yana dizilince ikisi de yarı boya küçülüp okunmuyordu.
class _BadgedEmoji extends StatelessWidget {
  const _BadgedEmoji(this.main, this.badge, {required this.size});
  final String main, badge;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size * 1.3,
    height: size * 1.3,
    child: Stack(
      children: [
        Align(
          alignment: const Alignment(-.4, -.5),
          child: EmojiText(main, size: size),
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: Container(
            padding: EdgeInsets.all(size * .05),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1A1140),
              border: Border.all(
                color: AppColors.gold.withValues(alpha: .5),
                width: 1,
              ),
            ),
            child: EmojiText(badge, size: size * .48),
          ),
        ),
      ],
    ),
  );
}

/// Öğenin ikonu: özel görsel varsa onu, yoksa emojisini gösterir.
class ItemGlyph extends StatelessWidget {
  const ItemGlyph({
    super.key,
    required this.emoji,
    this.icon,
    required this.size,
    this.maxWidth,
  });
  final String emoji;
  final String? icon;
  final double size;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final path = icon;
    if (path == null) return EmojiText(emoji, size: size, maxWidth: maxWidth);
    final d = size * 1.85;
    return Image.asset(
      path,
      width: d,
      height: d,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      // Görsel yüklenemezse boş halka yerine emojiye düş.
      errorBuilder: (_, _, _) =>
          EmojiText(emoji, size: size, maxWidth: maxWidth),
    );
  }
}
