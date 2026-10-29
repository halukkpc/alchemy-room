// Envanter çekmecesi: süzülen liste önbellekte tutulur ama arama, katman,
// sıra, dil ya da yeni keşif değişince hemen güncellenir.
import 'package:alchemy_room/game_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  Finder chip(String id) => find.byKey(ValueKey('chip-$id'));

  testWidgets('arama, yeni keşif, sıra ve dil listeyi günceller', (
    tester,
  ) async {
    final game = await newGame(found: ['steam']);
    await openCraft(tester, game);
    expect(chip('steam'), findsOneWidget);
    expect(chip('water'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'buhar');
    await tester.pump();
    expect(chip('steam'), findsOneWidget);
    expect(chip('water'), findsNothing);

    // Arama açıkken keşfedilen eşleşen öğe de görünmeli.
    expect(game.discover('cloud'), isTrue);
    await tester.enterText(find.byType(TextField), 'bulut');
    await tester.pump();
    expect(chip('cloud'), findsOneWidget);
    expect(chip('steam'), findsNothing);

    // Dil değişince arama yeni dildeki adı da bulur.
    game.update(lang: 'en');
    await tester.enterText(find.byType(TextField), 'cloud');
    await tester.pump();
    expect(chip('cloud'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    double x(String id) => tester.getTopLeft(chip(id)).dx;
    expect(x('cloud'), greaterThan(x('air')), reason: 'keşif sırası');
    game.update(sort: SortOrder.az);
    await tester.pump();
    expect(x('air'), lessThan(x('water')));
    expect(x('cloud'), lessThan(x('earth')), reason: 'A–Z: Cloud < Earth');
  });
}
