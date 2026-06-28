import 'package:flutter/material.dart';
import '../core/services/api_services.dart';
import '../core/constants/api_constants.dart';

class HistoryItem {
  final String id;
  final String namaAlat;
  final String lokasi;
  final DateTime tanggal;
  final int durasiJam;
  final int gangguanJam;
  final String status;
  final IconData icon;

  HistoryItem({
    required this.id,
    required this.namaAlat,
    required this.lokasi,
    required this.tanggal,
    required this.durasiJam,
    required this.gangguanJam,
    required this.status,
    required this.icon,
  });

  String get namaLengkap => '$namaAlat - $lokasi';

  int get persentaseNormal {
    if (durasiJam == 0) return 100;
    return (((durasiJam - gangguanJam) / durasiJam) * 100).round();
  }

  String get statusLabel => status;

  Color get statusColor {
    switch (status.toLowerCase()) {
      case 'normal':
        return const Color(0xFF22C55E);
      case 'gangguan':
        return const Color(0xFFF59E0B);
      case 'rusak':
        return const Color(0xFFEF4444);
      default:
        return Colors.grey;
    }
  }
}

class HistoryProvider extends ChangeNotifier {
  bool _isLoading = false;
  String? _error;
  List<Map<String, dynamic>> _historyList = [];
  List<HistoryItem> _riwayatTerbaru = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Map<String, dynamic>> get historyList => _historyList;
  List<HistoryItem> get riwayatTerbaru => _riwayatTerbaru;

  /// Fetch riwayat terbaru dari semua alat milik teknisi ini.
  /// Karena tidak ada endpoint /log/terbaru, kita:
  ///   1. Fetch daftar alat
  ///   2. Fetch log bulan ini per alat (paralel)
  ///   3. Gabung semua log, sort by tanggal terbaru, ambil 3 teratas
  Future<void> fetchRiwayatTerbaru() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // 1. Ambil daftar alat
      final alatData = await ApiService.get(ApiConstants.alat);
      if (alatData['success'] != true) {
        _isLoading = false;
        notifyListeners();
        return;
      }

      final List<dynamic> alatList = alatData['data'] ?? [];
      final now = DateTime.now();

      // 2. Fetch log bulan ini untuk semua alat secara paralel
      final futures = alatList.map((alat) async {
        final idAlat = alat['id_alat'] as int;
        final namaAlat = alat['nama_alat']?.toString() ?? '';
        final namaLokasi = alat['lokasi']?['nama_lokasi']?.toString() ?? '';

        try {
          final logData = await ApiService.get(
            '${ApiConstants.history(idAlat)}?bulan=${now.month}&tahun=${now.year}',
          );
          if (logData['success'] == true) {
            // Response: { "data": { "data": [...] } }  ← pagination wrapper
            final logs = logData['data']?['data'] as List? ?? [];
            return logs.map((log) => {
              ...Map<String, dynamic>.from(log),
              '_nama_alat': namaAlat,
              '_lokasi': namaLokasi,
            }).toList();
          }
        } catch (_) {}
        return <Map<String, dynamic>>[];
      });

      final results = await Future.wait(futures);

      // 3. Gabung semua log dari semua alat
      final allLogs = results.expand((list) => list).toList();

      // 4. Sort by tanggal terbaru
      allLogs.sort((a, b) {
        final tA = DateTime.tryParse(a['tanggal'] ?? '') ?? DateTime(2000);
        final tB = DateTime.tryParse(b['tanggal'] ?? '') ?? DateTime(2000);
        return tB.compareTo(tA); // descending
      });

      // 5. Ambil 3 teratas dan konversi ke HistoryItem
      _riwayatTerbaru = allLogs.take(3).map((item) {
        final jamOp = double.tryParse(item['jam_operasional']?.toString() ?? '0') ?? 0;
        final jamTerputus = double.tryParse(item['jam_terputus']?.toString() ?? '0') ?? 0;
        final kondisi = item['kondisi']?.toString() ?? 'Normal';
        final namaAlat = item['_nama_alat']?.toString() ?? '';
        final lokasi = item['_lokasi']?.toString() ?? '';

        return HistoryItem(
          id: item['id_log']?.toString() ?? '',
          namaAlat: namaAlat,
          lokasi: lokasi,
          tanggal: DateTime.tryParse(item['tanggal']?.toString() ?? '') ?? DateTime.now(),
          durasiJam: jamOp.round(),
          gangguanJam: jamTerputus.round(),
          status: kondisi,
          icon: _iconFromNama(namaAlat),
        );
      }).toList();

    } catch (e) {
      // Home screen cukup tampil list kosong jika gagal
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Fetch history lengkap untuk satu alat (dipakai di history screen)
  Future<void> fetchHistory({
    required int idAlat,
    required int bulan,
    required int tahun,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await ApiService.get(
        '${ApiConstants.history(idAlat)}?bulan=$bulan&tahun=$tahun',
      );

      if (data['success'] == true) {
        // Response: { "data": { "data": [...] } }
        _historyList = List<Map<String, dynamic>>.from(
          data['data']?['data'] ?? [],
        );
      } else {
        _error = data['message'] ?? 'Gagal memuat data';
      }
    } catch (e) {
      _error = 'Terjadi kesalahan koneksi';
    }

    _isLoading = false;
    notifyListeners();
  }

  IconData _iconFromNama(String nama) {
    final n = nama.toLowerCase();
    if (n.contains('cctv')) return Icons.videocam_rounded;
    if (n.contains('x-ray') || n.contains('xray')) return Icons.document_scanner_rounded;
    if (n.contains('hvac')) return Icons.air_rounded;
    if (n.contains('metal') || n.contains('walk')) return Icons.sensors_rounded;
    return Icons.devices_rounded;
  }
}