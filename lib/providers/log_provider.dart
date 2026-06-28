import 'package:flutter/material.dart';
import '../core/services/api_services.dart';
import '../core/constants/api_constants.dart';
import 'history_provider.dart';
import 'alat_provider.dart';

class LogProvider extends ChangeNotifier {
  bool _isLoading = false;
  String? _error;
  String? _lastPerforma;
  String? _lastAlatName;

  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get lastPerforma => _lastPerforma;
  String? get lastAlatName => _lastAlatName;

  Future<bool> simpanLog({
    required int idAlat,
    required DateTime tanggal,
    required double jamOperasional,
    required String kondisi,
    String? catatan,
    String? detailLokasi,
    // ✅ FIX: tambah parameter untuk trigger refresh home screen
    HistoryProvider? historyProvider,
    AlatProvider? alatProvider,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final payload = {
      'id_alat': idAlat,
      'tanggal':
          '${tanggal.year}-${tanggal.month.toString().padLeft(2, '0')}-${tanggal.day.toString().padLeft(2, '0')}',
      'jam_operasional': jamOperasional,
      'kondisi': kondisi,
      if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
      if (detailLokasi != null && detailLokasi.isNotEmpty)
        'detail_lokasi': detailLokasi,
    };
    debugPrint('=== SIMPAN LOG ===');
    debugPrint('URL: ${ApiConstants.inputLog}');
    debugPrint('Payload: $payload');

    try {
      final data = await ApiService.post(ApiConstants.inputLog, payload);
      debugPrint('Response: $data');

      if (data['success'] == true) {
        _lastPerforma = data['data']['performa']?.toString();
        _lastAlatName = data['data']['nama_alat']?.toString();
        _isLoading = false;
        notifyListeners();

        // ✅ FIX: refresh home screen setelah log berhasil disimpan
        historyProvider?.fetchRiwayatTerbaru();
        alatProvider?.fetchAlat();

        return true;
      } else {
        _error = data['message'] ?? 'Gagal menyimpan data';
        debugPrint('Error dari backend: $_error');
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Terjadi kesalahan koneksi';
      debugPrint('Exception: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}