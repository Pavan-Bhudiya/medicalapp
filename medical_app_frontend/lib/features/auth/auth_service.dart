import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/services/api_service.dart';

class AuthService {
  static Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await ApiService.post('/auth/login', {'email': email, 'password': password});
    if (response['accessToken'] != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', response['accessToken']);
      await prefs.setString('refresh_token', response['refreshToken']);
    }
    return response;
  }

  static Future<Map<String, dynamic>> register(String name, String email, String password, String? diabetesType, String role) async {
    final response = await ApiService.post('/auth/register', {
      'name': name,
      'email': email,
      'password': password,
      'diabetesType': diabetesType ?? 'none', // Ensure backend gets a string
      'role': role,
    });
    if (response['accessToken'] != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', response['accessToken']);
      await prefs.setString('user_id', response['user']['id']);
      await prefs.setString('refresh_token', response['refreshToken']);
    }
    return response;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('refresh_token');
  }
  static Future<Map<String, dynamic>> verifyMfa(String tempToken, String code) async {
  final response = await ApiService.post('/auth/verify-mfa', {'tempToken': tempToken, 'code': code});
  return response as Map<String, dynamic>;
}
}
