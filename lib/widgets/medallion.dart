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
          colors: [Color(0xFF3F2C80), Color(0xFF1A1140)],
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
        size: diameter * .5,
        maxWidth: diameter * .74,
      ),
    );
  }
}

/// Madalyonun altındaki büyük harfli etiket.
class MedallionLabel extends StatelessWidget {
  const MedallionLabel(
    this.text, {
    super.key,
    required this.lang,
    required this.fontSize,
    this.color,
  });
  final String text;

  /// Büyük harfe çevirirken Türkçe i/ı kuralı için.
  final String lang;
  final double fontSize;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    upper(lang, text),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: .3,
      color: color ?? AppColors.ink,
    ),
  );
}
