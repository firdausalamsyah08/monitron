import 'package:flutter/material.dart';
import '../models/alat_model.dart';
import '../core/services/api_services.dart';
import '../core/constants/api_constants.dart';

class AlatProvider extends ChangeNotifier {
  bool _isLoading = false;
  String? _error;
  List<AlatModel> _semuaAlat = [];
  DateTime? _lastUpdated;

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<AlatModel> get semuaAlat => _semuaAlat;
  DateTime? get lastUpdated => _lastUpdated;

  int get totalAlat => _semuaAlat.length;

  // Status kondisi diambil dari field kondisiTerakhir (hasil log terakhir)
  int get totalNormal =>
      _semuaAlat.where((a) => a.kondisiTerakhir.toLowerCase() == 'normal').length;

  int get totalGangguan =>
      _semuaAlat.where((a) => a.kondisiTerakhir.toLowerCase() == 'gangguan').length;

  int get totalRusak =>
      _semuaAlat.where((a) => a.kondisiTerakhir.toLowerCase() == 'rusak').length;

  List<AlatModel> get alatBermasalah => _semuaAlat
      .where((a) =>
          a.kondisiTerakhir.toLowerCase() == 'gangguan' ||
          a.kondisiTerakhir.toLowerCase() == 'rusak')
      .toList();

  Future<void> fetchAlat() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // 1. Fetch daftar semua alat
      final data = await ApiService.get(ApiConstants.alat);
      if (data['success'] == true) {
        final List<AlatModel> alatList = (data['data'] as List)
            .map((item) => AlatModel.fromJson(item))
            .toList();

        // 2. Fetch log terakhir untuk setiap alat (bulan & tahun sekarang)
        final now = DateTime.now();
        final futures = alatList.map((alat) async {
          try {
            final logData = await ApiService.get(
              '${ApiConstants.history(alat.idAlat)}?bulan=${now.month}&tahun=${now.year}',
            );
            if (logData['success'] == true) {
              // data log diurutkan terbaru dulu dari server
              final logs = logData['data']?['data'] as List?;
              if (logs != null && logs.isNotEmpty) {
                final lastLog = logs.first;
                final kondisi = lastLog['kondisi']?.toString() ?? 'Normal';
                return alat.copyWith(kondisiTerakhir: kondisi);
              }
            }
          } catch (_) {}
          // Kalau tidak ada log → anggap belum ada data (tidak masuk hitungan kondisi)
          return alat; // kondisiTerakhir tetap '' (tidak terhitung)
        });

        _semuaAlat = await Future.wait(futures);
      } else {
        _error = data['message'] ?? 'Gagal memuat data';
      }
    } catch (e) {
      _error = 'Terjadi kesalahan koneksi';
    }

    _isLoading = false;
    _lastUpdated = DateTime.now();
    notifyListeners();
  }
}