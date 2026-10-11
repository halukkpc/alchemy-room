// Ayarlar ekranındaki gizlilik politikası bağlantısı.
import 'package:alchemy_room/screens/settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'gizlilik politikası oyunun dilinde, tanınmayan dilde İngilizce açılır',
    () {
      const page = 'https://bobigames.net/alchemy-room/privacy/';
      expect(privacyPolicyUrl('tr').toString(), '$page#tr');
      expect(privacyPolicyUrl('ja').toString(), '$page#ja');
      expect(privacyPolicyUrl('pt').toString(), '$page#pt');
      expect(privacyPolicyUrl('xx').toString(), '$page#en');
    },
  );
}
