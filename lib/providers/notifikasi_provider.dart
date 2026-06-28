import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/notifikasi_model.dart';
import '../core/services/api_services.dart';
import '../core/constants/api_constants.dart';

class NotifikasiProvider with ChangeNotifier {
  List<NotifikasiModel> _notifikasi = [];
  bool _isLoading = false;
  String? _errorMessage;
  Set<int> _readIds = {};

  List<NotifikasiModel> get notifikasi => _notifikasi;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get unreadCount =>
      _notifikasi.where((n) => !_readIds.contains(n.id)).length;

  Future<void> fetchNotifikasi() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _loadReadIds();

      final token = await ApiService.getToken();
      print('TOKEN: $token');
      print('URL: ${ApiConstants.notifikasi}');

      final response = await ApiService.get(ApiConstants.notifikasi);
      print('RESPONSE: $response');

      final List data = response['data']['data'] ?? [];
      _notifikasi = data.map((e) => NotifikasiModel.fromJson(e)).toList();
    } catch (e) {
      _errorMessage = 'Gagal memuat notifikasi';
      print('ERROR: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadReadIds() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList('read_notif_ids') ?? [];
    _readIds = ids.map((e) => int.parse(e)).toSet();
  }

  Future<void> markAllAsRead() async {
    final prefs = await SharedPreferences.getInstance();
    final allIds = _notifikasi.map((e) => e.id.toString()).toList();
    await prefs.setStringList('read_notif_ids', allIds);
    _readIds = _notifikasi.map((e) => e.id).toSet();
    notifyListeners();
  }
}