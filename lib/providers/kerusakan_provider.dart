import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/api_constants.dart';
import '../core/services/api_services.dart';
import '../models/kerusakan_model.dart';

class KerusakanProvider with ChangeNotifier {
  static const _kSeenSelesaiIdsKey = 'seen_selesai_kerusakan_ids';

  List<KerusakanModel> _daftarKerusakan = [];
  bool _isLoading = false;
  String? _errorMessage;

  /// ID laporan kerusakan "selesai" yang sudah pernah dilihat user
  /// (dipakai untuk menyembunyikan badge hijau di tab Selesai).
  Set<int> _seenSelesaiIds = {};

  List<KerusakanModel> get daftarKerusakan => _daftarKerusakan;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<KerusakanModel> get kerusakanAktif =>
      _daftarKerusakan.where((k) => !k.sudahSelesai).toList();

  List<KerusakanModel> get kerusakanSelesai =>
      _daftarKerusakan.where((k) => k.sudahSelesai).toList();

  /// Jumlah item "Selesai" yang BELUM pernah dilihat user.
  /// Inilah angka yang dipakai untuk badge hijau di tab Selesai.
  int get selesaiBaruCount => kerusakanSelesai
      .where((k) => !_seenSelesaiIds.contains(k.idLaporan))
      .length;

  Future<void> fetchKerusakan() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _loadSeenSelesaiIds();
      final response = await ApiService.get(ApiConstants.kerusakan);
      final list = response['data']['data'] as List<dynamic>;
      _daftarKerusakan = list.map((e) => KerusakanModel.fromJson(e)).toList();
    } catch (e) {
      _errorMessage = 'Gagal memuat data: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  // ─── SEEN STATE (badge hijau tab Selesai) ──────────────────────────────────

  Future<void> _loadSeenSelesaiIds() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_kSeenSelesaiIdsKey) ?? [];
    _seenSelesaiIds = ids.map((e) => int.parse(e)).toSet();
  }

  /// Tandai semua item "Selesai" yang sedang tampil sebagai sudah dilihat.
  /// Panggil ini ketika user membuka/menekan tab "Selesai".
  Future<void> markSelesaiAsSeen() async {
    if (selesaiBaruCount == 0) return; // tidak ada yang baru, tidak perlu apa2

    final prefs = await SharedPreferences.getInstance();
    _seenSelesaiIds = kerusakanSelesai.map((k) => k.idLaporan).toSet();
    await prefs.setStringList(
      _kSeenSelesaiIdsKey,
      _seenSelesaiIds.map((e) => e.toString()).toList(),
    );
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