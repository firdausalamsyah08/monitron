import 'package:flutter/material.dart';
import '../core/constants/api_constants.dart';
import '../core/services/api_services.dart';
import '../models/kerusakan_model.dart';

class KerusakanProvider with ChangeNotifier {
  List<KerusakanModel> _daftarKerusakan = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<KerusakanModel> get daftarKerusakan => _daftarKerusakan;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<KerusakanModel> get kerusakanAktif =>
      _daftarKerusakan.where((k) => !k.sudahSelesai).toList();

  List<KerusakanModel> get kerusakanSelesai =>
      _daftarKerusakan.where((k) => k.sudahSelesai).toList();

  Future<void> fetchKerusakan() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await ApiService.get(ApiConstants.kerusakan);
      final list = response['data']['data'] as List<dynamic>;
      _daftarKerusakan = list.map((e) => KerusakanModel.fromJson(e)).toList();
    } catch (e) {
      _errorMessage = 'Gagal memuat data: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> tambahKerusakan({
    required int idAlat,
    required String namaPeralatan,
    required String kategoriKerusakan,
    required String bagianKerusakan,
    required String tindakan,
    required String tanggalKerusakan,
    required double jamTerputus,
    String? keterangan,
  }) async {
    try {
      final result = await ApiService.post(
        ApiConstants.kerusakan,
        {
          'id_alat': idAlat,
          'nama_peralatan': namaPeralatan,
          'kategori_kerusakan': kategoriKerusakan,
          'bagian_kerusakan': bagianKerusakan,
          'tindakan': tindakan,
          'tanggal_kerusakan': tanggalKerusakan,
          'jam_terputus': jamTerputus,
          'keterangan': keterangan ?? '',
        },
      );
      if (result['success'] == true) {
        await fetchKerusakan();
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Gagal tambah laporan: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> selesaikanKerusakan({
  required int idLaporan,
  required String tanggalSelesai,
  required String tindakan, // ✅ tambah ini
  required String keterangan,
}) async {
  try {
    final result = await ApiService.patch(
      ApiConstants.selesaikanKerusakan(idLaporan),
      {
        'tanggal_selesai': tanggalSelesai,
        'tindakan': tindakan, // ✅ tambah ini
        'keterangan': keterangan,
        'status': 'Selesai',
      },
    );

    debugPrint('Response selesaikan: $result');

    if (result['success'] == true) {
      await fetchKerusakan();
      return true;
    }
    return false;
  } catch (e) {
    _errorMessage = 'Gagal update: $e';
    notifyListeners();
    return false;
  }
}
}