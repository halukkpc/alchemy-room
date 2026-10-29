// site/ altındaki gizlilik politikası sayfası oyunun bütün dillerini kapsar;
// ayarlardaki bağlantı açılamazsa oyuncuya adres söylenir.
import 'dart:io';

import 'package:alchemy_room/screens/settings_screen.dart';
import 'package:alchemy_room/strings.dart';
import 'package:alchemy_room/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'helpers.dart';

/// Açılan adresleri tutan, istenirse açamayan ya da hata veren tarayıcı.
class FakeLauncher extends UrlLauncherPlatform {
  final opened = <String>[];

  /// false: açamadı; null: hata fırlatır.
  bool? opens = true;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add(url);
    return opens ?? (throw PlatformException(code: 'ACTIVITY_NOT_FOUND'));
  }
}

void main() {
  test('gizlilik politikasında her oyun dili için bir bölüm var', () {
    final html = File('site/alchemy-room/privacy/index.html')
        .readAsStringSync();
    for (final lang in languageNames.keys) {
      expect(html, contains('<article id="$lang"'), reason: lang);
      expect(html, contains('href="#$lang"'), reason: lang);
    }
  });

  testWidgets('gizlilik bağlantısı açılamazsa adres gösterilir', (
    tester,
  ) async {
    final launcher = FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    final game = await newGame();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: SettingsScreen(game: game),
      ),
    );
    final row = find.text(game.t('policy'));

    Future<void> open() async {
      await tester.scrollUntilVisible(
        row,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(row);
      await tester.pumpAndSettle();
    }

    await open();
    expect(launcher.opened.single, privacyPolicyUrl('tr').toString());
    expect(find.byType(AlertDialog), findsNothing);

    for (final opens in [false, null]) {
      launcher.opens = opens;
      await open();
      expect(
        find.textContaining('bobigames.net/alchemy-room/privacy/'),
        findsOneWidget,
        reason: '$opens',
      );
      await tester.tap(find.text(game.t('close')));
      await tester.pumpAndSettle();
    }
  });
}
