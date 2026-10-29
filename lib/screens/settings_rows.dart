part of 'settings_screen.dart';

// Ayarlar ekranının yapı taşları: grup kartı, satır başlığı ve anahtar,
// seçim, ızgara, istatistik ve bağlantı satırları.

class _Group extends StatelessWidget {
  const _Group({
    required this.lang,
    required this.title,
    required this.children,
  });
  final String lang, title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            upper(lang, title),
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ),
        GlassCard(
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) Divider(height: 1, color: AppColors.cardBorder),
                children[i],
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _RowHead extends StatelessWidget {
  const _RowHead({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
  });
  final String icon, title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _row(box.maxWidth));

  Widget _row(double width) => Row(
    children: [
      SizedBox(
        width: 28,
        child: Text(icon, textAlign: TextAlign.center, style: emojiStyle(22)),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (subtitle case final sub?)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  sub,
                  style: const TextStyle(color: AppColors.ink3, fontSize: 12.5),
                ),
              ),
          ],
        ),
      ),
      // Dar ekranda büyük yazıyla (fiyat düğmesi) başlığı itmesin: en çok
      // satırın yarısı, sığmazsa orantılı küçülür.
      if (trailing case final t?)
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width / 2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: t,
          ),
        ),
    ],
  );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final String icon, title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: _RowHead(
      icon: icon,
      title: title,
      subtitle: subtitle,
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: Colors.white,
        activeTrackColor: AppColors.gold,
        inactiveTrackColor: Colors.white.withValues(alpha: .14),
        inactiveThumbColor: Colors.white,
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
  );
}

/// Birkaç seçenekten birini seçtiren satır; [T] ayarın türü.
class _SegRow<T> extends StatelessWidget {
  const _SegRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final String icon, title;
  final T value;
  final String? subtitle;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        _RowHead(icon: icon, title: title, subtitle: subtitle),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: .28),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              for (final e in options.entries)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(e.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: e.key == value
                            ? AppColors.gold
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        e.value,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: e.key == value
                              ? AppColors.onGold
                              : AppColors.ink2,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Çok seçenekli satır: seçenekler üç sütunlu ızgarada (ör. diller).
class _GridRow<T> extends StatelessWidget {
  const _GridRow({
    required this.icon,
    required this.title,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final String icon, title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  static const _columns = 3, _gap = 6.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        _RowHead(icon: icon, title: title),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, box) {
            final w = (box.maxWidth - _gap * (_columns - 1)) / _columns;
            return Wrap(
              spacing: _gap,
              runSpacing: _gap,
              children: [
                for (final e in options.entries)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(e.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: w,
                      height: 38,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: e.key == value
                            ? AppColors.gold
                            : Colors.black.withValues(alpha: .28),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          e.value,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: e.key == value
                                ? AppColors.onGold
                                : AppColors.ink2,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          Text(
            value,
            style: serif.copyWith(fontSize: 22, color: AppColors.gold2),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.ink3),
          ),
        ],
      ),
    ),
  );
}

/// Dokununca bir işlem başlatan satır.
class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });
  final String icon, title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: _RowHead(
        icon: icon,
        title: title,
        subtitle: subtitle,
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.ink3,
        ),
      ),
    ),
  );
}
