import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:groupsync/core/api_config.dart'; // Ujisti se, že máš správně import

class AuthService {
  AuthService._privateConstructor();
  static final AuthService instance = AuthService._privateConstructor();

  static const String _kSessionTokenKey = 'session_token';
  String? _sessionToken;

  String? get token => _sessionToken;
  bool get isLoggedIn => _sessionToken != null;

  // 1. Zkusí načíst token z disku a OVĚŘIT HO NA BACKENDU
  Future<bool> tryRestoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString(_kSessionTokenKey);

    if (savedToken == null) {
      return false; // Žádný token nemáme, jdeme na login
    }

    try {
      print("🔄 Ověřuji token vůči backendu...");
      
      // 🔽 TOTO JE TEN NOVÝ ENDPOINT, KTERÝ MUSÍŠ UDĚLAT NA BACKENDU 🔽
      // Pokud ho ještě nemáš, pro testování to bude házet chybu 404
      final response = await http.get(
        Uri.parse('${ApiConfig.apiUrl}/api/auth/session'), 
        headers: {
          'Authorization': 'Bearer $savedToken', // Posíláme token
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        print("✅ Token je platný! Backend potvrdil.");
        _sessionToken = savedToken; // Uložíme do RAM
        return true;
      } else {
        print("⚠️ Token je neplatný nebo expiroval (Status: ${response.statusCode}).");
        await logout(); // Smažeme ho, aby se to příště nezkoušelo
        return false;
      }
    } catch (e) {
      print("❌ Chyba při ověřování tokenu (asi nejde net): $e");
      // Tady je otázka: Chceš ho pustit do appky v offline režimu? 
      // Pro teď řekněme, že ne:
      return false; 
    }
  }

  // 2. Uloží token po úspěšném loginu
  Future<void> saveSessionToken(String token) async {
    _sessionToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSessionTokenKey, token);
    print("🔑 Session Token uložen na disk.");
  }

  // 3. Logout
  Future<void> logout() async {
    _sessionToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSessionTokenKey);
    print("🚪 Odhlášeno, token smazán.");
  }
}