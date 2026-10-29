import 'package:flutter/material.dart';

class AppColors {
  static const bg0 = Color(0xFF0D0820);
  static const bg1 = Color(0xFF1A1140);
  static const bg2 = Color(0xFF2A1A5E);
  static const ink = Color(0xFFF4ECFF);
  static const ink2 = Color(0xFFB9ABD9);
  static const ink3 = Color(0xFF7D6FA6);
  static const gold = Color(0xFFF2C14E);
  static const gold2 = Color(0xFFFFDF8A);
  static const goldDark = Color(0xFFA8791C);

  /// Altın zemin üstündeki koyu yazı ve ikon rengi.
  static const onGold = Color(0xFF2B1A00);
  static const danger = Color(0xFFFF6B81);
  static final card = Colors.white.withValues(alpha: .06);
  static final cardBorder = Colors.white.withValues(alpha: .12);
}

/// Tüm platformlarda aynı görünmesi için gömülü Noto Color Emoji.
///
/// Temaya yedek font olarak verilmez: ana font adı olmayan metinde yedek
/// öne geçer ve boşluk, rakam gibi emoji fontunda da bulunan karakterler
/// ondan çizilir (Android'de kelime araları çok açılıyordu). Emojiler bu
/// fontu [emojiStyle] ya da [emojiSpan] ile tek tek alır.
const emojiFont = 'NotoColorEmoji';

/// Yalnızca emojiden oluşan bir metin için stil.
TextStyle emojiStyle(double size) =>
    TextStyle(fontFamily: emojiFont, fontSize: size);

/// Yazının içindeki emoji: yalnızca bu parça emoji fontuyla çizilir.
TextSpan emojiSpan(String emoji) => TextSpan(
  text: emoji,
  style: const TextStyle(fontFamily: emojiFont),
);

/// Başlık ve sayılar için serif. Emoji fontu yedekte olmasın: serif yüklü
/// olmayan yerde (ör. web) rakamlar ve boşluk ona düşüp gri ve geniş çıkıyor.
const serif = TextStyle(
  fontFamily: 'Georgia',
  fontFamilyFallback: ['Cambria', 'Times New Roman', 'serif'],
  fontWeight: FontWeight.w700,
);

ThemeData buildTheme() => ThemeData(
  brightness: Brightness.dark,
  useMaterial3: true,
  scaffoldBackgroundColor: Colors.transparent,
  colorScheme: const ColorScheme.dark(
    primary: AppColors.gold,
    surface: AppColors.bg1,
  ),
  textTheme: ThemeData.dark().textTheme.apply(
    bodyColor: AppColors.ink,
    displayColor: AppColors.ink,
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: AppColors.bg2,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
  ),
);

/// Tüm ekranların paylaştığı mor gradyan + yıldızlı arka plan.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(
        center: Alignment(0, -1),
        radius: 1.3,
        colors: [AppColors.bg2, AppColors.bg1, AppColors.bg0],
        stops: [0, .45, 1],
      ),
    ),
    child: CustomPaint(painter: _StarPainter(), child: child),
  );
}

class _StarPainter extends CustomPainter {
  static const _stars = [
    (.12, .18, 1.5),
    (.78, .12, 1.0),
    (.33, .62, 1.5),
    (.88, .47, 1.0),
    (.55, .85, 1.5),
    (.08, .90, 1.0),
    (.66, .30, 1.0),
    (.92, .74, 1.5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withValues(alpha: .4);
    for (final (x, y, r) in _stars) {
      canvas.drawCircle(Offset(size.width * x, size.height * y), r, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Kart görünümlü kutu.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = 18,
  });
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.cardBorder),
    ),
    child: child,
  );
}

class GoldBar extends StatelessWidget {
  const GoldBar({super.key, required this.value});
  final double value;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(99),
    child: Container(
      height: 8,
      color: Colors.white.withValues(alpha: .1),
      alignment: Alignment.centerLeft,
      child: AnimatedFractionallySizedBox(
        duration: const Duration(milliseconds: 500),
        widthFactor: value.clamp(0.0, 1.0),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.goldDark, AppColors.gold, AppColors.gold2],
            ),
          ),
        ),
      ),
    ),
  );
}

class SquareButton extends StatelessWidget {
  const SquareButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.label,
  });
  final Widget child;
  final VoidCallback onTap;

  /// Ekran okuyucunun söyleyeceği ad; ikon ya da emoji okunmaz.
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: child,
      ),
    ),
  );
}
