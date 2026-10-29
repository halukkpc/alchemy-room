import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game_state.dart';
import 'screens/start_screen.dart';
import 'strings.dart' show tr;
import 'theme.dart';
import 'widgets/emoji_text.dart' show prewarmEmojis;
import 'widgets/medallion.dart' show Medallion;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Yeni Android sürümleri uygulamayı kenardan kenara çizer ve gezinme
  // çubuğu rengini yok sayar; 3 tuşlu gezinmede üstüne gri bir kontrast
  // perdesi koyar. Çubuk saydam kalır, arkasında uygulamanın arka planı
  // görünür; ekranlar alttaki boşluğu MediaQuery/SafeArea ile bırakır.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  await boot();
}

/// Oyunu yükler ve açar. Yükleme hata verirse (ör. bozuk bir tarif kitabı)
/// açılış ekranında takılı kalmak yerine "yeniden dene" ekranı açılır.
Future<void> boot({
  Future<GameState> Function() load = GameState.create,
}) async {
  final GameState game;
  try {
    game = await load();
  } catch (e, s) {
    debugPrint('Oyun yüklenemedi: $e\n$s');
    runApp(BootFailure(onRetry: () => boot(load: load)));
    return;
  }
  runApp(AlchemyApp(game: game));
  WidgetsBinding.instance.addPostFrameCallback((_) {
    game.startServices();
    // Envanter ve ansiklopedide görünecek emojiler boşta hazırlansın.
    prewarmEmojis(
      [
        for (final id in game.found)
          if (game.book.items[id] case final it? when it.icon == null) it.emoji,
      ],
      Medallion.glyphSize(Medallion.listDiameter),
      PlatformDispatcher.instance.views.first.devicePixelRatio,
    );
  });
}

/// Oyun yüklenemedi: telefonun dilinde kısa bir açıklama ve yeniden deneme.
class BootFailure extends StatefulWidget {
  const BootFailure({super.key, required this.onRetry});
  final Future<void> Function() onRetry;

  @override
  State<BootFailure> createState() => _BootFailureState();
}

class _BootFailureState extends State<BootFailure> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final lang = GameState.startLanguage(
      PlatformDispatcher.instance.locale.languageCode,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: Scaffold(
        body: AppBackground(
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr(lang, 'bootFail'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.ink2,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              setState(() => _busy = true);
                              await widget.onRetry();
                              if (mounted) setState(() => _busy = false);
                            },
                      child: Text(tr(lang, 'retry')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Yakalanmamış bütün hatalar tek yerden günlüğe yazılır (yayın sürümünde
/// de logcat / Xcode konsolunda görünür). Bir hata raporlama servisi
/// eklenirse buradan beslenir.
void installErrorHandlers() {
  final present = FlutterError.onError;
  FlutterError.onError = (details) {
    present?.call(details);
    debugPrint('Yakalanmamış hata (çizim): ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Yakalanmamış hata: $error\n$stack');
    // İşlendi: uygulama sürer (Dart hataları zaten süreci öldürmez).
    return true;
  };
}

/// Oyunun izin verdiği en büyük yazı ölçeği (sistem ayarı daha büyük olsa da).
const maxTextScale = 1.3;

class AlchemyApp extends StatefulWidget {
  const AlchemyApp({super.key, required this.game});
  final GameState game;

  @override
  State<AlchemyApp> createState() => _AlchemyAppState();
}

class _AlchemyAppState extends State<AlchemyApp> {
  GameState get game => widget.game;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Arka plandan uzun süre sonra dönüş yeni bir oturumdur (reklam kuralları).
    _lifecycle = AppLifecycleListener(
      onPause: game.paused,
      onResume: game.resumed,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  // Oyun durumunu dinlemez: her ekran kendi ihtiyacını dinler. Burada
  // dinlemek her keşifte tüm uygulamayı ve temayı yeniden kurardı.
  Widget build(BuildContext context) => MaterialApp(
    title: 'Alchemy Room',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    // Tüm ekranlar arkasında aynı arka planı paylaşır; geniş ekranlarda telefon genişliğine sıkıştırılır.
    // Sistemin yazı boyutu en çok ×1.3'e kadar uygulanır: daha büyüğünde
    // telefon ekranına sığmayan pencereler düğmelerini kesiyordu.
    builder: (context, child) => MediaQuery.withClampedTextScaling(
      maxScaleFactor: maxTextScale,
      child: ColoredBox(
        color: const Color(0xFF05030D),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: AppBackground(child: child!),
          ),
        ),
      ),
    ),
    home: StartScreen(game: game),
  );
}

/// Keşif kutlamaları: alttaki ekranın üstünde saydam açılır.
Route<void> celebrationRoute(Widget page) => PageRouteBuilder<void>(
  opaque: false,
  pageBuilder: (_, _, _) => page,
  transitionDuration: const Duration(milliseconds: 350),
  reverseTransitionDuration: const Duration(milliseconds: 200),
  transitionsBuilder: (_, anim, _, child) =>
      FadeTransition(opacity: anim, child: child),
);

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
