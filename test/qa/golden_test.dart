// QA Aşama 4: kritik ekranların golden görüntüleri. Görsel bir bozulma
// (yerleşim, renk, yazı) bu karşılaştırmayı düşürür.
//
// Görüntüler gerçek fontlarla, Windows'ta üretildi; başka işletim sisteminde
// yazı çizimi piksel düzeyinde farklıdır. Renkli emoji (bitmap font) test
// motorunda çizilmez; emojili madalyonlar boş görünür. Bilerek değişen
// ekranlarda:
//   flutter test test/qa/golden_test.dart --update-goldens
import 'dart:io';

import 'package:alchemy_room/main.dart';
import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/widgets/workbench.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import '../layout_test.dart' show loadRealFonts, richGame;

/// İkonlar ve renkli emoji: test ortamı bunları kendiliğinden yüklemez,
/// yoksa her ikon ve emoji boş kare çizilir.
Future<void> loadIconFonts() async {
  Future<void> load(String family, String path) async {
    final f = File(path);
    if (!f.existsSync()) return;
    await (FontLoader(
      family,
    )..addFont(f.readAsBytes().then(ByteData.sublistView))).load();
  }

  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent;
  await load(
    'MaterialIcons',
    '${artifacts.path}/material_fonts/materialicons-regular.otf',
  );
  await load('NotoColorEmoji', 'assets/fonts/NotoColorEmoji-Regular.ttf');
}

void main() {
  setUpAll(() async {
    await loadRealFonts();
    await loadIconFonts();
  });

  for (final (lang, size) in [
    ('tr', const Size(375, 812)),
    ('de', const Size(320, 568)),
  ]) {
    final tag = '${lang}_${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('golden $tag', (tester) async {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final game = await richGame(lang, animate: false);
      await tester.pumpWidget(AlchemyApp(game: game));
      // Öğe görselleri (evreler, Taş) gerçek zamanda çözülür; önceden yükle.
      final ctx = tester.element(find.byType(Scaffold).first);
      await tester.runAsync(() async {
        for (final i in book.itemList) {
          if (i.icon != null) await precacheImage(AssetImage(i.icon!), ctx);
        }
      });
      await tester.pumpAndSettle();
      final app = find.byType(AlchemyApp);
      NavigatorState nav() => tester.state(find.byType(Navigator).first);
      Future<void> shot(String name) async {
        await tester.pumpAndSettle();
        await expectLater(app, matchesGoldenFile('goldens/${tag}_$name.png'));
      }

      await shot('1_ana_ekran');

      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();
      // İpucunun koyduğu gibi: yerleri rastgele değil.
      tester
          .state<WorkbenchState>(find.byType(Workbench))
          .placePair('fire', 'water');
      await shot('2_tezgah');

      await tester.tap(find.byKey(const ValueKey('drawer-handle')));
      await shot('3_cekmece_acik');
      await tester.tap(find.byKey(const ValueKey('drawer-handle')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('hint-button')));
      await shot('4_ipucu');
      nav().pop();
      await tester.pumpAndSettle();

      for (final (id, from) in [
        ('steam', (book.items['fire']!, book.items['water']!)),
        ('philosopher_stone', null),
      ]) {
        nav().push(
          celebrationRoute(
            DiscoveryScreen(game: game, item: book.items[id]!, from: from),
          ),
        );
        await shot('5_kutlama_$id');
        nav().pop();
        await tester.pumpAndSettle();
      }

      nav().pop(); // ana ekrana
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.settings_rounded));
      await shot('6_ayarlar');
      nav().pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.menu_book_rounded));
      await shot('7_ansiklopedi');
      await tester.tap(find.byKey(const ValueKey('enc-steam')));
      await shot('8_madde');
    });
  }
}
