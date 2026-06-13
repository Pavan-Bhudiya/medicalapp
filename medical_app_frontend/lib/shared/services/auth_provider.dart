import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends ChangeNotifier {
  bool _isLoggedIn = false;
  String _role = 'patient';
  String _userId = '';
  String _userName = '';

  bool get isLoggedIn => _isLoggedIn;
  String get role => _role;
  String get userId => _userId;
  String get userName => _userName;

  AuthProvider() {
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    _isLoggedIn = token != null && token.isNotEmpty;
    _role = prefs.getString('role') ?? 'patient';
    _userId = prefs.getString('user_id') ?? '';
    _userName = prefs.getString('user_name') ?? '';
    notifyListeners();
  }

  Future<void> login(
    String token,
    String refreshToken,
    String role,
    String userId, {
    String userName = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('refresh_token', refreshToken);
    await prefs.setString('role', role);
    await prefs.setString('user_id', userId);
    await prefs.setString('user_name', userName);
    _isLoggedIn = true;
    _role = role;
    _userId = userId;
    _userName = userName;
    notifyListeners();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _isLoggedIn = false;
    _role = 'patient';
    _userId = '';
    _userName = '';
    notifyListeners();
  }
}