import 'package:flutter/material.dart';

import '../strings.dart';
import '../theme.dart';
import 'emoji_text.dart';

/// Öğe ikonu: koyu daire madalyon, ince altın halka, ortada emoji.
class Medallion extends StatelessWidget {
  const Medallion({
    super.key,
    required this.emoji,
    this.icon,
    required this.diameter,
    this.glow = false,
    this.removing = false,
    this.lifted = false,
  });

  /// Envanter ve ansiklopedi listelerindeki madalyon çapı.
  static const listDiameter = 54.0;

  /// [diameter] çaplı madalyonun içindeki ikonun boyu.
  static double glyphSize(double diameter) => diameter * .5;

  final String emoji;
  final String? icon;
  final double diameter;
  final bool glow, removing, lifted;

  @override
  Widget build(BuildContext context) {
    final ring = removing
        ? AppColors.danger
        : glow
        ? AppColors.gold
        : AppColors.gold.withValues(alpha: .4);
    return Container(
      width: diameter,
      height: diameter,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-.3, -.4),
          radius: 1,
          colors: [Color(0xFF3F2C80), AppColors.bg1],
        ),
        border: Border.all(color: ring, width: (glow || removing) ? 2.5 : 1.8),
        boxShadow: [
          if (removing)
            BoxShadow(
              color: AppColors.danger.withValues(alpha: .6),
              blurRadius: 24,
            )
          else if (glow)
            BoxShadow(
              color: AppColors.gold.withValues(alpha: .55),
              blurRadius: 24,
            )
          else
            BoxShadow(
              color: Colors.black.withValues(alpha: lifted ? .5 : .35),
              blurRadius: lifted ? 26 : 12,
              offset: const Offset(0, 5),
            ),
        ],
      ),
      child: ItemGlyph(
        emoji: emoji,
        icon: icon,
        size: glyphSize(diameter),
        maxWidth: diameter * .74,
      ),
    );
  }
}

/// Madalyonun altındaki büyük harfli etiket.
///
/// Uzun ad önce tek satırda biraz küçülür; yine sığmazsa ve [maxLines] 2 ise
/// sözcük bölünmeden iki satıra geçer. Hiçbiri olmazsa tek satırda daha da
/// küçülür; o da yetmezse en küçük boyda "…" ile kesilir.
class MedallionLabel extends StatelessWidget {
  const MedallionLabel(
    this.text, {
    super.key,
    required this.lang,
    required this.fontSize,
    this.color,
    this.maxLines = 1,
  });
  final String text;

  /// Büyük harfe çevirirken Türkçe i/ı kuralı için.
  final String lang;
  final double fontSize;
  final Color? color;

  /// 2 verilirse ad, yükseklik izin verdiğinde iki satıra kayar. Sabit
  /// boylu kutularda etiketi `Flexible` içine koyun ki kalan yükseklik
  /// bilinsin; büyük sistem yazısında iki satır sığmazsa tek satırda kalır.
  final int maxLines;

  /// Yazının küçülebileceği en alt oran.
  static const _minScale = .78;

  /// İki satırlı düzende inilecek en küçük boy.
  static const _lastScale = .66;

  /// Bölünemeyen tek uzun sözcük için son çare; altında "…" ile kesilir.
  /// Yalnızca başka türlü kesilecek adlar bu kadar küçülür (ör. büyük
  /// yazıda WISSENSCHAFTLER).
  static const _wordScale = .55;

  TextStyle _style(double size, {double? height}) => TextStyle(
    fontSize: size,
    height: height,
    fontWeight: FontWeight.w800,
    // Harf aralığı yazıyla birlikte küçülür; yoksa küçültülmüş ad
    // hesaplanandan geniş çıkar ve "…" ile kesilir.
    letterSpacing: .3 * size / fontSize,
    color: color ?? AppColors.ink,
  );

  @override
  Widget build(BuildContext context) {
    final s = upper(lang, text);
    final scaler = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);
    // Ölçüm, çizilecek metinle aynı yazı tipiyle yapılmalı (temadan gelir).
    final base = DefaultTextStyle.of(context).style;
    return LayoutBuilder(
      builder: (context, box) {
        final maxW = box.maxWidth;
        Widget one(double size) => Text(
          s,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: _style(size),
        );
        if (!maxW.isFinite) return one(fontSize);

        TextPainter paint(double size, int lines, {double? height}) =>
            TextPainter(
              text: TextSpan(
                text: s,
                style: base.merge(_style(size, height: height)),
              ),
              textDirection: dir,
              textScaler: scaler,
              maxLines: lines,
            )..layout(maxWidth: maxW);

        // Tek satırda sığan en büyük boy, [floor]'un altına inmeden. Oranla
        // tahmin edilir, ölçülerek doğrulanır (yuvarlama ve ince farklar).
        final w = paint(fontSize, 1).maxIntrinsicWidth;
        double? fitOne(double floor) {
          for (var size = fontSize * maxW / w; size >= floor; size *= .97) {
            if (paint(size, 1).maxIntrinsicWidth <= maxW) return size;
          }
          return null;
        }

        // Tek satır: tam boyda ya da en fazla _minScale'e kadar küçülerek.
        if (w <= maxW) return one(fontSize);
        final fit = fitOne(fontSize * _minScale);
        if (fit != null) return one(fit);

        // İki satır: hiçbir sözcük bölünmeden sığan en büyük boy. Tek uzun
        // sözcük (ör. PHILOSOPHER'S) için _lastScale'e kadar inilir; tek
        // satıra dönüp kesilmektense küçük ama tam okunur.
        if (maxLines >= 2) {
          for (var k = .92; k >= _lastScale - .001; k -= .04) {
            final p = paint(fontSize * k, 2, height: 1.05);
            if (!p.didExceedMaxLines &&
                p.minIntrinsicWidth <= maxW &&
                p.height <= box.maxHeight) {
              return Text(
                s,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: _style(fontSize * k, height: 1.05),
              );
            }
          }
        }
        // Bölünemeyen tek uzun sözcük: kesmektense biraz daha küçült.
        return one(fitOne(fontSize * _wordScale) ?? fontSize * _wordScale);
      },
    );
  }
}
