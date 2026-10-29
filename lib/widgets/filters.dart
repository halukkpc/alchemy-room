import 'package:flutter/material.dart';

import '../game_state.dart';
import '../theme.dart';

/// Envanter ve ansiklopedideki arama kutusu.
class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    onChanged: (v) => onChanged(v.trim()),
    textInputAction: TextInputAction.search,
    style: const TextStyle(fontSize: 16),
    decoration: InputDecoration(
      isDense: true,
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.ink3),
      filled: true,
      fillColor: AppColors.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.gold),
      ),
    ),
  );
}

/// Katman süzgeci: 0 = Tümü (seçim yok); katmanlar birden fazla seçilebilir.
class LayerChips extends StatelessWidget {
  const LayerChips({
    super.key,
    required this.game,
    required this.selected,
    required this.onChanged,
  });
  final GameState game;
  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 30,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      // 0 = Tümü, ardından tarif kitabındaki katmanlar.
      itemCount: game.book.layerCount + 1,
      separatorBuilder: (_, _) => const SizedBox(width: 6),
      itemBuilder: (_, i) {
        final on = i == 0 ? selected.isEmpty : selected.contains(i);
        return GestureDetector(
          onTap: () {
            game.tap();
            final next = {...selected};
            if (i == 0) {
              next.clear();
            } else if (!next.remove(i)) {
              next.add(i);
            }
            onChanged(next);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? AppColors.gold : AppColors.card,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: on ? AppColors.gold : AppColors.cardBorder,
              ),
            ),
            child: Text(
              game.t('layer.$i'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: on ? AppColors.onGold : AppColors.ink2,
              ),
            ),
          ),
        );
      },
    ),
  );
}
