// site/ altındaki gizlilik politikası sayfası oyunun bütün dillerini kapsar.
import 'dart:io';

import 'package:alchemy_room/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('gizlilik politikasında her oyun dili için bir bölüm var', () {
    final html = File('site/alchemy-room/privacy/index.html')
        .readAsStringSync();
    for (final lang in languageNames.keys) {
      expect(html, contains('<article id="$lang"'), reason: lang);
      expect(html, contains('href="#$lang"'), reason: lang);
    }
  });
}
