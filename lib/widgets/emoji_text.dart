import 'package:flutter/material.dart';

import '../theme.dart';

/// Tek ya da birleşik (ör. "🍞🔥") emoji. Kutuya sığmazsa küçülür.
class EmojiText extends StatelessWidget {
  const EmojiText(this.emoji, {super.key, required this.size, this.maxWidth});
  final String emoji;
  final double size;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth ?? size * 1.4),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        emoji,
        style: TextStyle(fontFamily: emojiFont, fontSize: size, height: 1.15),
      ),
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
    );
  }
}
