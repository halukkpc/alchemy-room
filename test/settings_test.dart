// Ayarlar ekranındaki gizlilik politikası bağlantısı.
import 'package:alchemy_room/screens/settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'gizlilik politikası Türkçede Türkçe, diğer dillerde İngilizce açılır',
    () {
      const page = 'https://bobigames.net/alchemy-room/privacy/';
      expect(privacyPolicyUrl('tr').toString(), '$page#tr');
      expect(privacyPolicyUrl('en').toString(), '$page#en');
      expect(privacyPolicyUrl('ja').toString(), '$page#en');
    },
  );
}
