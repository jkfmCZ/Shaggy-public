
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  // Jednoduše vezmeme adresu ze souboru .env
  // Pokud tam není, jako záchranu použijeme localhost (pro web)
  static String get baseUrl {
    return dotenv.env['API_URL'] ?? 'http://localhost:8080';
  }
  
  static String get apiUrl => baseUrl;
}