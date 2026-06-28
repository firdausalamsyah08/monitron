import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/services/api_services.dart';
import '../core/constants/api_constants.dart';

class AuthProvider extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, dynamic>? _user;

  bool get isLoading => _isLoading;
  String? get error => _errorMessage;
  String? get namaUser => _user?['nama'] ?? _user?['username'];
  Map<String, dynamic>? get user => _user;
  bool get isLoggedIn => _user != null;

  // Cek token di SharedPreferences saat splash screenF
  Future<bool> checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return false;

    // Verifikasi token ke server
    try {
      final data = await ApiService.get(ApiConstants.me);
      if (data['success'] == true) {
        _user = data['data'];
        notifyListeners();
        return true;
      }
    } catch (_) {}

    // Token tidak valid, hapus
    await prefs.remove('token');
    return false;
  }

  Future<bool> login(String username, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await ApiService.post(ApiConstants.login, {
        'username': username,
        'password': password,
      });

      if (data['success'] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', data['data']['token']);

        _user = data['data']['pengguna'];
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = data['message'];
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan koneksi';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await ApiService.post(ApiConstants.logout, {});
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    _user = null;
    notifyListeners();
  }
}