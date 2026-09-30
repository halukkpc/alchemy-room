import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game_state.dart';
import '../main.dart' show fadeRoute;
import '../models.dart';
import '../theme.dart';
import '../widgets/emoji_text.dart';
import 'craft_screen.dart';
import 'settings_screen.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key, required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: game,
        builder: (context, _) {
          final n = game.found.length, total = game.book.total;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Orbit(
                        items: [
                          for (final id in const [
                            'fire',
                            'water',
                            'earth',
                            'air',
                          ])
                            game.book.items[id]!,
                        ],
                      ),
                      const SizedBox(height: 22),
                      Text(
                        game.t('title'),
                        textAlign: TextAlign.center,
                        style: serif.copyWith(
                          fontSize: 38,
                          height: 1.1,
                          letterSpacing: 5,
                          color: AppColors.gold,
                          shadows: [
                            Shadow(
                              color: AppColors.gold.withValues(alpha: .3),
                              blurRadius: 24,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        game.t('tag'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.ink2,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 22),
                      GlassCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  game.t('disc'),
                                  style: const TextStyle(
                                    color: AppColors.ink2,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  '$n / $total',
                                  style: const TextStyle(
                                    color: AppColors.gold2,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            GoldBar(value: n / total),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                _PrimaryButton(
                  icon: Icons.play_arrow_rounded,
                  label: game.t(game.started ? 'cont' : 'play'),
                  onTap: () {
                    game.tap();
                    Navigator.push(context, fadeRoute(CraftScreen(game: game)));
                  },
                ),
                const SizedBox(height: 12),
                _GhostButton(
                  icon: Icons.settings_rounded,
                  label: game.t('settings'),
                  onTap: () {
                    game.tap();
                    Navigator.push(
                      context,
                      fadeRoute(SettingsScreen(game: game)),
                    );
                  },
                ),
                const SizedBox(height: 10),
                Text(
                  'v${game.book.version}',
                  style: const TextStyle(color: AppColors.ink3, fontSize: 12),
                ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.gold2, AppColors.gold],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: .28),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 26, color: const Color(0xFF2B1A00)),
          const SizedBox(width: 8),
          Text(
            label,
            style: serif.copyWith(
              color: const Color(0xFF2B1A00),
              fontSize: 19,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    ),
  );
}

class _GhostButton extends StatelessWidget {
  const _GhostButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 22, color: AppColors.ink),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}

/// Dönen dört element + nabız gibi atan altın kazan.
class _Orbit extends StatefulWidget {
  const _Orbit({required this.items});

  /// Dört element; recipes.json'daki ikonlardan gelir.
  final List<Item> items;

  @override
  State<_Orbit> createState() => _OrbitState();
}

class _OrbitState extends State<_Orbit> with TickerProviderStateMixin {
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  )..repeat();
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _spin.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const size = 220.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          RotationTransition(turns: _spin, child: _ring(size, dashed: true)),
          RotationTransition(
            turns: ReverseAnimation(_spin),
            child: _ring(size - 68, dashed: false),
          ),
          ScaleTransition(
            scale: Tween(
              begin: 1.0,
              end: 1.06,
            ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
            child: Container(
              width: 92,
              height: 92,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  center: Alignment(-.3, -.4),
                  colors: [
                    Color(0xFFFFE9A8),
                    AppColors.gold,
                    AppColors.goldDark,
                  ],
                  stops: [0, .45, 1],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: .55),
                    blurRadius: 50,
                  ),
                ],
              ),
              child: const Text('⚗️', style: TextStyle(fontSize: 44)),
            ),
          ),
          AnimatedBuilder(
            animation: _spin,
            builder: (_, _) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  for (var i = 0; i < 4; i++)
                    Transform.translate(
                      offset: Offset.fromDirection(
                        _spin.value * 2 * math.pi + i * math.pi / 2,
                        size / 2 - 23,
                      ),
                      child: Container(
                        width: 46,
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.card,
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: ItemGlyph(
                          emoji: widget.items[i].emoji,
                          icon: widget.items[i].icon,
                          size: 22,
                          maxWidth: 34,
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

  Widget _ring(double d, {required bool dashed}) => Container(
    width: d,
    height: d,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: AppColors.gold.withValues(alpha: dashed ? .3 : .16),
      ),
    ),
  );
}
