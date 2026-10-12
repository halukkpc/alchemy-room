// Büyük Eser: evre kutlamaları ve ana ekrandaki küre.
import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/widgets/opus.dart';
import 'package:alchemy_room/widgets/orrery.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  int orreryLevel(WidgetTester tester) =>
      tester.widget<Orrery>(find.byType(Orrery)).level;

  testWidgets('ana ekranda evre yuvaları yok', (tester) async {
    final game = await newGame(found: ['steam', 'nigredo', 'albedo']);
    await openApp(tester, game);
    expect(find.byType(OpusTrack), findsNothing);
  });

  testWidgets('evreye ve Taş\'a özel kutlama', (tester) async {
    final game = await newGame(found: ['nigredo', 'albedo']);
    usePhoneView(tester);
    Future<void> show(String id) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DiscoveryScreen(game: game, item: book.items[id]!),
        ),
      );
      await tester.pump(const Duration(seconds: 3));
    }

    await show('albedo');
    expect(find.text('BÜYÜK ESER · 2. EVRE'), findsOneWidget);
    expect(find.text('YENİ ÖĞE KEŞFEDİLDİ'), findsNothing);
    expect(find.byType(OpusTrack), findsOneWidget);

    game.discover('philosopher_stone');
    await show('philosopher_stone');
    expect(find.text('BÜYÜK ESER TAMAMLANDI'), findsOneWidget);
    expect(find.textContaining('efendisi sensin'), findsOneWidget);
  });

  testWidgets('halka, ana ekran göründüğünde açılır', (tester) async {
    final game = await newGame(found: ['steam'], reduceMotion: false);
    await openApp(tester, game);
    expect(orreryLevel(tester), 0);

    // Craft ekranındayken ilk evre bulunur
    await tester.tap(find.textContaining('DEVAM'));
    await play(tester, 1);
    game.discover('nigredo');
    await play(tester, 1);

    // Ana ekran altta beklerken açılış oynamaz
    await play(tester, 4);
    expect(game.opusShown, 0);

    // Geri dönünce halka açılır ve görülmüş sayılır
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await play(tester, .5);
    expect(game.opusShown, 0);
    await play(tester, 3);
    expect(game.opusShown, 1);
    expect(orreryLevel(tester), 1);
  });

  testWidgets('açılış sürerken sıfırlanırsa görülmüş sayılmaz', (tester) async {
    final game = await newGame(found: ['steam'], reduceMotion: false);
    await openApp(tester, game);
    game.discover('nigredo');
    await play(tester, 1);
    expect(game.opusShown, 0); // açılış sürüyor
    game.reset();
    await play(tester, 4);
    expect(game.opusShown, 0);
    expect(orreryLevel(tester), 0);
  });

  testWidgets('Taş bulununca kürenin yerini alır', (tester) async {
    final game =
        await newGame(
            found: ['nigredo', 'albedo', 'citrinitas', 'rubedo'],
            reduceMotion: false,
          )
          ..markOpusShown(4);
    await openApp(tester, game);
    final stone = find.descendant(
      of: find.byType(Orrery),
      matching: find.byType(Image),
    );
    expect(stone, findsNothing);

    game.discover('philosopher_stone');
    await tester.pump();
    expect(stone, findsOneWidget); // animasyonsuz, hemen
    await tester.pump(const Duration(seconds: 3));
    expect(game.opusShown, 5);
  });
}
