import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import 'api_client.dart';

class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  AppUser? _user;
  AppUser? get user => _user;
  bool get isAuthenticated => _user != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token != null) {
      ApiClient.instance.setToken(token);
      final cachedUser = prefs.getString('user');
      if (cachedUser != null) {
        try {
          _user = AppUser.fromJson(
            jsonDecode(cachedUser) as Map<String, dynamic>,
          );
        } catch (_) {
          _user = null;
        }
      }
      try {
        final me = await ApiClient.instance.get('/auth/me');
        _user = AppUser.fromJson(me as Map<String, dynamic>);
        await prefs.setString('user', jsonEncode(me));
      } catch (_) {
        if (_user == null) await _clear();
      }
    }
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final res =
        await ApiClient.instance.post(
              '/auth/login',
              body: {'email': email, 'password': password},
            )
            as Map<String, dynamic>;
    await _persist(res);
  }

  Future<void> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final res =
        await ApiClient.instance.post(
              '/auth/register',
              body: {
                'email': email,
                'password': password,
                if (displayName != null) 'displayName': displayName,
              },
            )
            as Map<String, dynamic>;
    await _persist(res);
  }

  Future<void> logout() async {
    try {
      await ApiClient.instance.post('/auth/logout');
    } catch (_) {}
    await _clear();
  }

  Future<void> _persist(Map<String, dynamic> res) async {
    final token = res['token'] as String;
    ApiClient.instance.setToken(token);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('user', jsonEncode(res['user']));
    _user = AppUser.fromJson(res['user'] as Map<String, dynamic>);
    notifyListeners();
  }

  Future<void> _clear() async {
    ApiClient.instance.setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
    _user = null;
    notifyListeners();
  }
}
