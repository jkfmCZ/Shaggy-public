import 'package:groupsync/core/api_config.dart';
import 'package:share_plus/share_plus.dart';

class InviteHelper {
  // Statická metoda = můžeš ji zavolat odkudkoliv bez vytváření instance
  static void inviteToGroup(int groupId) {
    // Tvoje doména
    final String domain = ApiConfig.apiUrl; 

    // Sestavení odkazu
    final String link = '$domain/join/$groupId';

    // Spuštění sdílení
    Share.share(
      'Ahoj! Přidej se k nám do skupiny v aplikaci Shaggy! Klikni sem: $link',
      subject: 'Pozvánka do skupiny',
    );
  }
}