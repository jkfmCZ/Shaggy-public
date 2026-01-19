import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:groupsync/core/api_config.dart';
import 'package:groupsync/core/auth_service.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';


import 'dart:convert';
import 'package:sizer/sizer.dart'; 
import 'package:groupsync/core/auth_service.dart';
import 'package:groupsync/core/app_export.dart';

// Tady musí být tvoje Client ID pro web
final String googleWebClientID = dotenv.env['googleWebClientID'] ?? '';
class LoginScreen extends StatefulWidget {
  final String? pendingGroupId;
  const LoginScreen({super.key, this.pendingGroupId});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isCheckingSilentLogin = true;
  bool _isLoading = false;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );
  @override
  void initState() {
    super.initState();
    // 🔽 DŮLEŽITÁ OPRAVA: Počkáme na vykreslení prvního snímku 🔽
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkSilentSignIn();
    });
  }

  // 🔽 NOVÁ FUNKCE (logika ze splash screenu) 🔽
  Future<void> _checkSilentSignIn() async {
    try {
      // Zkusíme se přihlásit na pozadí
      final GoogleSignInAccount? googleUser = await _googleSignIn.signInSilently();

      if (googleUser != null && mounted) {
        // Tichý login byl úspěšný!
        print("✅ Tichý login úspěšný: ${googleUser.email}");
        // Zpracujeme uživatele (stejná logika jako při ručním kliku)
        await _processGoogleUser(googleUser);
      } else {
        // Tichý login selhal (uživatel není přihlášen)
        print("ℹ️ Uživatel není přihlášen, zobrazuji tlačítko.");
  if (mounted) {
          setState(() {
            _isCheckingSilentLogin = false;
          });
        }
      }
    } catch (e) {
      print("❌ Chyba při tichém přihlášení: $e");
      
      // 🔽 PŘIDEJ TUTO KONTROLU 🔽
      if (mounted) {
        setState(() {
          _isCheckingSilentLogin = false; // Zobrazíme tlačítko i při chybě
        });
      }
    }
  }

  Future<void> _handleManualSignIn() async {
    setState(() => _isLoading = true);
    
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        setState(() => _isLoading = false);
        return;
      }
      
      // 2. Zavolej novou sdílenou funkci
      await _processGoogleUser(googleUser);

    } catch (e) {
      print("❌ Chyba při přihlašování: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Přihlášení selhalo: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // 🔽 3. NOVÁ SDÍLENÁ FUNKCE (obsahuje logiku z tvé staré _handleSignIn) 🔽
  Future<void> _processGoogleUser(GoogleSignInAccount googleUser) async {
    // 1. Kontrola, jestli uživatel neoděšel ze stránky, než jsme začali
    if (!mounted) return;

    try {
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final googleAccessToken = googleAuth.accessToken;

      if (googleAccessToken == null) {
        throw Exception('Nepodařilo se získat Google access token.');
      }

      print("🚀 Posílám Google token na backend pro výměnu za Session token...");

      final backendResponse = await _sendTokenToBackend(
        googleAccessToken,
        fullName: googleUser.displayName,
        email: googleUser.email,
        photoUrl: googleUser.photoUrl,
      );

      print("📦 Odpověď backendu: $backendResponse");

      if (backendResponse.containsKey('token') && backendResponse['token'] != null) {
        final String sessionToken = backendResponse['token'];
        
        // Uložíme token
        await AuthService.instance.saveSessionToken(sessionToken);
        print("✅ Session token úspěšně uložen.");

        // 2. BEZPEČNÁ NAVIGACE
        // Zkontrolujeme mounted ZNOVU těsně před UI akcí
        if (!mounted) return;

        // Použijeme SchedulerBinding, aby se navigace stala až po vykreslení snímku
        SchedulerBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
             Navigator.of(context).pushNamedAndRemoveUntil(
               widget.pendingGroupId != null 
                  ? '/invite/${widget.pendingGroupId}' 
                  : AppRoutes.groupsList, 
               (route) => false,
             );
          }
        });

      } else {
        throw Exception("Backend nevrátil 'token'.");
      }

    } catch (e) {
      print("❌ Chyba v _processGoogleUser: $e");
      
      // Bezpečné zobrazení chyby
      if (mounted) {
         setState(() => _isLoading = false);
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(
             content: Text('Chyba přihlášení: $e'),
             backgroundColor: Theme.of(context).colorScheme.error,
           ),
         );
      }
    }
  }

  Future<Map<String, dynamic>> _sendTokenToBackend(
    String token, {
    // 🔽 TÍMTO PŘIDÁME POJMENOVANÉ PARAMETRY 🔽
    required String? fullName,
    required String? email,
    required String? photoUrl,
  }) async {
    final String backendUrl = '${ApiConfig.apiUrl}/api/auth/google';

    final response = await http.post(
      Uri.parse(backendUrl),
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
      },
      // 🔽 TADY TEĎ POSÍLÁME VŠECHNA DATA 🔽
      body: jsonEncode({
        'token': token,
        'full_name': fullName,
        'email': email,
        'photo_url': photoUrl,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final errorBody = jsonDecode(response.body);
      throw Exception(errorBody['error'] ?? 'Neznámá chyba serveru');
    }
  }@override
  Widget build(BuildContext context) {
    // -----------------------------------------------------------------
    // ZDE ZAČÍNÁ NOVÝ KÓD PRO VZHLED (inspirováno splash_screen.dart)
    // -----------------------------------------------------------------
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.primary,
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.primary.withOpacity(0.8), // upraveno
                Theme.of(context).colorScheme.secondary.withOpacity(0.6), // upraveno
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // --- Logo sekce (zkopírováno ze splash_screen.dart) ---
              Expanded(
                flex: 3,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // App logo/icon
                      Container(
                        width: 25.w,
                        height: 25.w,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6.w),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2), // upraveno
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Center(
                          child: CustomIconWidget(
                            iconName: 'groups',
                            color: Theme.of(context).colorScheme.primary,
                            size: 12.w,
                          ),
                        ),
                      ),
                      SizedBox(height: 4.h),
                      // App name
                      Text(
                        'Shaggy',
                        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: 1.h),
                      // App tagline
                      Text(
                        'Organize • Connect • Engage',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.white.withOpacity(0.9), // upraveno
                          fontWeight: FontWeight.w400,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // --- Přihlašovací sekce (nahrazuje "Loading" ze splash) ---
              Expanded(
                flex: 1,
                child: Center(
                  child: _isLoading
                      // Zobrazí loading ve stylu splash screen
                      ? SizedBox(
                          width: 8.w,
                          height: 8.w,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white.withOpacity(0.9), // upraveno
                            ),
                          ),
                        )
                      // Zobrazí přihlašovací tlačítko
                      : ElevatedButton.icon(
                          onPressed: _handleManualSignIn,
                          icon: Image.network(
                            'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/2048px-Google_%22G%22_logo.svg.png',
                            height: 24,
                          ),
                          label: Text('Přihlásit se přes Google'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            padding: EdgeInsets.symmetric(
                                horizontal: 24, vertical: 16),
                            textStyle: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                        ),
                ),
              ),

              // --- Verze (zkopírováno ze splash_screen.dart) ---
              Padding(
                padding: EdgeInsets.only(bottom: 4.h),
                child: Text(
                  'Version 1.0.0',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.6), // upraveno
                    fontSize: 10.sp,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}