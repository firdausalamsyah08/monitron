import 'dart:async';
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

  /// Timer untuk polling otomatis setiap 60 detik
  Timer? _pollingTimer;

  /// ID notifikasi alat baru yang sudah pernah muncul (agar tidak double-notif)
  Set<int> _seenAlatBaruIds = {};

  /// Callback yang dipanggil ketika ada alat baru ditambahkan admin
  /// — pasang dari HomeScreen/Shell agar bisa tampilkan SnackBar / badge
  Function(NotifikasiModel)? onAlatBaru;

  List<NotifikasiModel> get notifikasi => _notifikasi;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Jumlah notif belum dibaca (badge merah di navbar)
  int get unreadCount =>
      _notifikasi.where((n) => !_readIds.contains(n.id)).length;

  // ─── FETCH ──────────────────────────────────────────────────────────────────

  Future<void> fetchNotifikasi() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _loadReadIds();
      await _loadSeenAlatBaruIds();

      final response = await ApiService.get(ApiConstants.notifikasi);
      final List data = response['data']['data'] ?? [];

      final fresh = data.map((e) => NotifikasiModel.fromJson(e)).toList();

      // Deteksi apakah ada alat baru yang belum pernah kita lihat
      for (final notif in fresh) {
        if (notif.isAlatBaru && !_seenAlatBaruIds.contains(notif.id)) {
          _seenAlatBaruIds.add(notif.id);
          onAlatBaru?.call(notif); // trigger callback (SnackBar / in-app banner)
        }
      }

      await _saveSeenAlatBaruIds();
      _notifikasi = fresh;
    } catch (e) {
      _errorMessage = 'Gagal memuat notifikasi';
      debugPrint('NotifikasiProvider ERROR: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  // ─── POLLING ────────────────────────────────────────────────────────────────

  /// Mulai polling otomatis setiap [intervalSeconds] detik (default 60).
  /// Panggil dari HomeScreen.initState setelah login berhasil.
  void startPolling({int intervalSeconds = 60}) {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(
      Duration(seconds: intervalSeconds),
      (_) => fetchNotifikasi(),
    );
  }

  /// Hentikan polling (panggil saat logout atau dispose).
  void stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }

  // ─── READ STATE ─────────────────────────────────────────────────────────────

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

  // ─── SEEN ALAT BARU ─────────────────────────────────────────────────────────

  Future<void> _loadSeenAlatBaruIds() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList('seen_alat_baru_ids') ?? [];
    _seenAlatBaruIds = ids.map((e) => int.parse(e)).toSet();
  }

  Future<void> _saveSeenAlatBaruIds() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'seen_alat_baru_ids',
      _seenAlatBaruIds.map((e) => e.toString()).toList(),
    );
  }
}