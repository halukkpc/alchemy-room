// Ansiklopedi: öğe listesi, öğe sayfası ve Simya sekmesi.
import 'package:alchemy_room/screens/encyclopedia_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('liste, gizli öğeler ve öğe sayfası', (tester) async {
    final game = await newGame(found: ['steam'], withLore: true);
    await openApp(tester, game);

    await tester.tap(find.text('Ansiklopedi'));
    await tester.pumpAndSettle();
    expect(find.byType(EncyclopediaScreen), findsOneWidget);
    expect(find.text('İlk Elementler'), findsOneWidget);
    expect(find.text('4 / 4'), findsOneWidget);
    // Keşfedilmemiş öğe adını ele vermez
    expect(find.text('???'), findsWidgets);
    expect(find.text('RÜZGÂR'), findsNothing);

    // Arama yalnızca keşfedilenlerde
    await tester.enterText(find.byType(TextField), 'rüzg');
    await tester.pumpAndSettle();
    expect(find.text('Sonuç yok'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'buh');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('enc-steam')), findsOneWidget);
    expect(find.byKey(const ValueKey('enc-water')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('enc-steam')));
    await tester.pumpAndSettle();
    expect(find.byType(EntryScreen), findsOneWidget);
    expect(find.textContaining('damıtmanın sırrını'), findsOneWidget);
    expect(find.text('Nasıl elde edilir'), findsOneWidget);
    expect(find.text('5. keşfin'), findsOneWidget);
    // Buharın bilinen bir sonucu yok: girdiği tarifler gizli sayılır
    await tester.scrollUntilVisible(
      find.textContaining('gizli tarif'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('gizli tarif'), findsOneWidget);

    // Tarifteki suya dokununca onun sayfası açılır
    await tester.tap(find.text('SU'));
    await tester.pumpAndSettle();
    expect(find.textContaining('İki hidrojen'), findsOneWidget);
    expect(find.text('Temel element'), findsOneWidget);
  });

  testWidgets('Simya sekmesi madde madde bilgi gösterir', (tester) async {
    final game = await newGame(withLore: true);
    await openApp(tester, game);
    await tester.tap(find.text('Ansiklopedi'));
    await tester.pumpAndSettle();

    expect(find.text('Öğeler'), findsOneWidget);
    expect(find.text('Simya nedir?'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('tab-guide')));
    await tester.pumpAndSettle();
    expect(find.text('Simya nedir?'), findsOneWidget);
    expect(find.textContaining('el-kîmyâ'), findsOneWidget);

    // Dil değişince rehber de değişir.
    game.update(lang: 'en');
    await tester.pumpAndSettle();
    expect(find.text('What is alchemy?'), findsOneWidget);
  });
}
