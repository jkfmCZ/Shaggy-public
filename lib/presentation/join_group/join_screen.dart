import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:groupsync/core/api_config.dart';
import 'package:groupsync/core/auth_service.dart'; // 👈 Používáme centrální službu
import 'package:groupsync/core/app_export.dart';
import 'package:groupsync/presentation/login_screen/login_screen.dart';

class JoinScreen extends StatefulWidget {
  final String groupId;
  // Parametr initialToken už NENÍ POTŘEBA, protože to řešíme přes AuthService

  const JoinScreen({Key? key, required this.groupId}) : super(key: key);

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  bool _isLoading = true;
  String _message = "Ověřování...";
  bool _success = false;

  @override
  void initState() {
    super.initState();
    _processJoin();
  }

  Future<void> _processJoin() async {
    // 1. Je token v RAM? (Třeba jsme přišli z Loginu)
    if (!AuthService.instance.isLoggedIn) {
      print("🕵️ Join: Token v RAM není, zkouším obnovit přes službu...");
      // 2. Není? Zkusíme ho načíst (tiché přihlášení)
      await AuthService.instance.tryRestoreSession();
    }

    // 3. Stále nic? Tak musíme na Login.
    if (!AuthService.instance.isLoggedIn) {
      print("ℹ️ Join: Nepřihlášen -> Jdu na Login.");
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => LoginScreen(pendingGroupId: widget.groupId),
          ),
        );
      }
      return;
    }

    // 4. MÁME TOKEN! Jdeme volat API.
    final token = AuthService.instance.token!;
    _callJoinApi(token);
  }

  Future<void> _callJoinApi(String token) async {
    setState(() { _message = "Připojuji se ke skupině..."; });
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.apiUrl}/api/groups/${widget.groupId}/join'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      // ... (Zbytek zpracování odpovědi zůstává stejný: success/fail message) ...
      if (mounted) {
          setState(() {
              _isLoading = false;
              if (response.statusCode == 200) {
                  _success = true;
                  _message = "Vítej ve skupině!";
                  Future.delayed(Duration(seconds: 1), () => Navigator.pushReplacementNamed(context, AppRoutes.groupsList));
              } else {
                  _message = "Info: ${response.body}";
                  Future.delayed(Duration(seconds: 2), () => Navigator.pushReplacementNamed(context, AppRoutes.groupsList));
              }
          });
      }
    } catch (e) {
       // ... error handling ...
    }
  }

  @override
  Widget build(BuildContext context) {
    // ... (Design beze změny) ...
    return Scaffold(backgroundColor: Colors.black, body: Center(child: _isLoading ? CircularProgressIndicator() : Text(_message, style: TextStyle(color: Colors.white))));
  }
}