import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/main.dart';
import 'package:alchemy_room/models.dart';
import 'package:alchemy_room/widgets/piece_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Testlerin ortak tarif kitabı; değişmez, bir kez okunur.
final book = RecipeBook.fromJson(
  jsonDecode(File('recipes.json').readAsStringSync()) as Map<String, dynamic>,
);

/// Ansiklopedi metinleri; değişmez, bir kez okunur.
final lore = Lore.fromJson(
  jsonDecode(File('encyclopedia.json').readAsStringSync())
      as Map<String, dynamic>,
);

/// Yeni bir oyun. [saved] kayıt deposunun başlangıç içeriği; [found]
/// baştan keşfedilmiş sayılır. Animasyonlar varsayılan olarak kısık:
/// `pumpAndSettle` beklemesin.
Future<GameState> newGame({
  List<String> found = const [],
  Map<String, Object> saved = const {},
  bool reduceMotion = true,
  bool withLore = false,
}) async {
  SharedPreferences.setMockInitialValues(saved);
  final game = GameState(
    book,
    await SharedPreferences.getInstance(),
    lore: withLore ? lore : const Lore.empty(),
  );
  if (reduceMotion) game.update(reduceMotion: true);
  found.forEach(game.discover);
  return game;
}

/// Bu oyunun kaydından yeni bir oyun açar (kalıcılık testleri için).
Future<GameState> reload() async =>
    GameState(book, await SharedPreferences.getInstance());

/// Ekranı 375×812'lik bir telefona ayarlar; test bitince geri alınır.
void usePhoneView(WidgetTester tester) {
  tester.view.physicalSize = const Size(750, 1624);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// Uygulamayı telefon boyutunda açar; ana ekranda bırakır.
Future<void> openApp(WidgetTester tester, GameState game) async {
  usePhoneView(tester);
  await tester.pumpWidget(AlchemyApp(game: game));
  await tester.pump(const Duration(milliseconds: 300));
}

/// Uygulamayı açıp birleştirme ekranına geçer.
Future<void> openCraft(WidgetTester tester, GameState game) async {
  await openApp(tester, game);
  await tester.tap(find.textContaining(game.started ? 'DEVAM' : 'OYNA'));
  await tester.pumpAndSettle();
}

/// Envanterdeki öğeyi dikey sürükleyerek çalışma alanına koyar.
Future<void> dragOut(WidgetTester tester, String id, Offset by) async {
  await tester.drag(find.byKey(ValueKey('chip-$id')), by);
  await tester.pump(const Duration(milliseconds: 400));
}

/// Çalışma alanındaki parça. Sürüklenen parça en üste taşındığı için
/// sıraya değil kimliğe bakılır.
Finder piece(String id) =>
    find.byWidgetPredicate((w) => w is PieceView && w.data.id == id);

/// Sürekli dönen sahnede `pumpAndSettle` bitmez; kare kare ilerletir.
Future<void> play(WidgetTester tester, double seconds) async {
  for (var i = 0; i < seconds * 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// TrueType dosyasının cmap tablosundaki (biçim 12) karakter kodları.
Set<int> fontCodepoints(List<int> bytes) {
  final d = ByteData.sublistView(Uint8List.fromList(bytes));
  var cmap = -1;
  for (var i = 0; i < d.getUint16(4); i++) {
    final rec = 12 + i * 16;
    if (String.fromCharCodes(bytes.sublist(rec, rec + 4)) == 'cmap') {
      cmap = d.getUint32(rec + 8);
    }
  }
  final out = <int>{};
  for (var i = 0; i < d.getUint16(cmap + 2); i++) {
    final sub = cmap + d.getUint32(cmap + 4 + i * 8 + 4);
    if (d.getUint16(sub) != 12) continue;
    for (var g = 0; g < d.getUint32(sub + 12); g++) {
      final at = sub + 16 + g * 12;
      for (var c = d.getUint32(at); c <= d.getUint32(at + 4); c++) {
        out.add(c);
      }
    }
  }
  return out;
}
