// Açılış: yükleme hata verirse uygulama takılmaz, yeniden denenebilir.
import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/main.dart';
import 'package:alchemy_room/screens/start_screen.dart';
import 'package:alchemy_room/widgets/emoji_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('yükleme hatasında yeniden dene ekranı açılır ve oyun gelir', (
    tester,
  ) async {
    usePhoneView(tester);
    var calls = 0;
    Future<GameState> load() async {
      if (++calls == 1) throw const FormatException('bozuk recipes.json');
      return newGame();
    }

    await tester.runAsync(() => boot(load: load));
    await tester.pump();
    expect(find.byType(BootFailure), findsOneWidget);
    expect(find.byType(StartScreen), findsNothing);

    await tester.tap(find.byType(FilledButton));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 300));
    expect(calls, 2);
    expect(find.byType(StartScreen), findsOneWidget);
    // Açılıştan sonra boşta hazırlanan emojiler bitsin.
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('emojiler boşta önceden görsele çevrilir', (tester) async {
    final before = emojiRasterCount;
    prewarmEmojis(['🦄', '🧱🌊'], 27, 3);
    expect(emojiRasterCount, before, reason: 'hemen değil, boşta');
    await tester.pump(const Duration(milliseconds: 50));
    expect(emojiRasterCount, before + 3);
  });
}
