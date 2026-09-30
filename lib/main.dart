import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game_state.dart';
import 'screens/start_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: AppColors.bg0,
    ),
  );
  runApp(AlchemyApp(game: await GameState.create()));
}

class AlchemyApp extends StatelessWidget {
  const AlchemyApp({super.key, required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: game,
    builder: (context, _) => MaterialApp(
      title: 'Alchemy Room',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Tüm ekranlar arkasında aynı arka planı paylaşır; geniş ekranlarda telefon genişliğine sıkıştırılır.
      builder: (context, child) => ColoredBox(
        color: const Color(0xFF05030D),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: AppBackground(child: child!),
          ),
        ),
      ),
      home: StartScreen(game: game),
    ),
  );
}

/// Ekranlar arası yumuşak geçiş.
Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
  pageBuilder: (_, _, _) => page,
  transitionDuration: const Duration(milliseconds: 260),
  reverseTransitionDuration: const Duration(milliseconds: 200),
  transitionsBuilder: (_, anim, _, child) => FadeTransition(
    opacity: anim,
    child: ScaleTransition(
      scale: Tween(begin: .98, end: 1.0).animate(anim),
      child: child,
    ),
  ),
);
