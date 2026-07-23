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
  List<HistoryItem> _semuaRiwayat = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Map<String, dynamic>> get historyList => _historyList;
  List<HistoryItem> get riwayatTerbaru => _riwayatTerbaru;
  List<HistoryItem> get semuaRiwayat => _semuaRiwayat;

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

      // 5. Ambil 3 teratas untuk home screen preview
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

      // 6. Simpan semua riwayat (tanpa limit) untuk halaman history
      _semuaRiwayat = allLogs.map((item) {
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

  /// Fetch semua riwayat dari semua alat untuk bulan & tahun tertentu.
  /// Dipakai di halaman history (mode Semua Alat) agar filter bulan/tahun berfungsi.
  Future<void> fetchSemuaRiwayat({required int bulan, required int tahun}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final alatData = await ApiService.get(ApiConstants.alat);
      if (alatData['success'] != true) {
        _isLoading = false;
        notifyListeners();
        return;
      }

      final List<dynamic> alatList = alatData['data'] ?? [];

      final futures = alatList.map((alat) async {
        final idAlat = alat['id_alat'] as int;
        final namaAlat = alat['nama_alat']?.toString() ?? '';
        final namaLokasi = alat['lokasi']?['nama_lokasi']?.toString() ?? '';

        try {
          final logData = await ApiService.get(
            '${ApiConstants.history(idAlat)}?bulan=$bulan&tahun=$tahun',
          );
          if (logData['success'] == true) {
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
      final allLogs = results.expand((list) => list).toList();

      allLogs.sort((a, b) {
        final tA = DateTime.tryParse(a['tanggal'] ?? '') ?? DateTime(2000);
        final tB = DateTime.tryParse(b['tanggal'] ?? '') ?? DateTime(2000);
        return tB.compareTo(tA);
      });

      _semuaRiwayat = allLogs.map((item) {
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
      _error = 'Terjadi kesalahan koneksi';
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

  /// Rata-rata persentase performa harian untuk 7 hari terakhir
  /// (diambil dari log bulan berjalan di [_semuaRiwayat]).
  /// Urutan list: hari paling lama → hari ini.
  /// Hari tanpa log dianggap 100% (tidak ada gangguan tercatat).
  List<double> get trenPerforma7Hari {
    final today = DateTime.now();
    final days = List.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day)
          .subtract(Duration(days: 6 - i)),
    );

    return days.map((day) {
      final logsHariIni = _semuaRiwayat.where((item) =>
          item.tanggal.year == day.year &&
          item.tanggal.month == day.month &&
          item.tanggal.day == day.day);

      if (logsHariIni.isEmpty) return 100.0;

      final avg = logsHariIni
              .map((e) => e.persentaseNormal)
              .reduce((a, b) => a + b) /
          logsHariIni.length;
      return avg.toDouble();
    }).toList();
  }
}