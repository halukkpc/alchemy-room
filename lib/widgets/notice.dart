import 'package:flutter/material.dart';

import '../game_state.dart';
import '../theme.dart';

/// Tek düğmeli kısa bilgi penceresi (kayıt notları, mağaza sonuçları).
Future<void> showNotice(BuildContext context, GameState game, String text) =>
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.ink2),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(game.t('close')),
          ),
        ],
      ),
    );
