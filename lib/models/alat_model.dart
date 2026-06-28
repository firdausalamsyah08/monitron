import 'package:flutter/material.dart';

class AlatModel {
  final int idAlat;
  final String namaAlat;
  final String merek;
  final String status;       // "Aktif" / "Nonaktif" — dari tabel alat
  final String kondisiTerakhir; // "Normal" / "Gangguan" / "Rusak" — dari log terakhir
  final LokasiModel lokasi;
  final KategoriModel kategori;

  AlatModel({
    required this.idAlat,
    required this.namaAlat,
    required this.merek,
    required this.status,
    this.kondisiTerakhir = '', // kosong = belum ada log bulan ini
    required this.lokasi,
    required this.kategori,
  });

  factory AlatModel.fromJson(Map<String, dynamic> json) {
    return AlatModel(
      idAlat: json['id_alat'],
      namaAlat: json['nama_alat'] ?? '',
      merek: json['merek'] ?? '',
      status: json['status'] ?? 'Aktif',
      lokasi: LokasiModel.fromJson(json['lokasi']),
      kategori: KategoriModel.fromJson(json['kategori']),
    );
  }

  /// Buat salinan dengan kondisiTerakhir yang diperbarui
  AlatModel copyWith({String? kondisiTerakhir}) {
    return AlatModel(
      idAlat: idAlat,
      namaAlat: namaAlat,
      merek: merek,
      status: status,
      kondisiTerakhir: kondisiTerakhir ?? this.kondisiTerakhir,
      lokasi: lokasi,
      kategori: kategori,
    );
  }

  String get namaLengkap => '$namaAlat - ${lokasi.namaLokasi}';

  /// Label status yang ditampilkan di UI
  String get statusLabel {
    if (kondisiTerakhir.isNotEmpty) return kondisiTerakhir;
    return 'Belum Ada Log';
  }

  /// Warna berdasarkan kondisi log terakhir
  Color get statusColor {
    switch (kondisiTerakhir.toLowerCase()) {
      case 'gangguan':
        return const Color(0xFFF59E0B);
      case 'rusak':
        return const Color(0xFFEF4444);
      case 'normal':
        return const Color(0xFF22C55E);
      default:
        return Colors.grey; // belum ada log
    }
  }

  IconData get icon {
    final n = namaAlat.toLowerCase();
    if (n.contains('cctv')) return Icons.videocam_rounded;
    if (n.contains('x-ray') || n.contains('xray')) return Icons.document_scanner_rounded;
    if (n.contains('hvac')) return Icons.air_rounded;
    if (n.contains('metal') || n.contains('walk')) return Icons.sensors_rounded;
    return Icons.devices_rounded;
  }
}

// ─── LOKASI ───────────────────────────────────────────────────────────────────

class LokasiModel {
  final int idLokasi;
  final String namaLokasi;
  final BandaraModel bandara;

  LokasiModel({
    required this.idLokasi,
    required this.namaLokasi,
    required this.bandara,
  });

  factory LokasiModel.fromJson(Map<String, dynamic> json) {
    return LokasiModel(
      idLokasi: json['id_lokasi'],
      namaLokasi: json['nama_lokasi'] ?? '',
      bandara: BandaraModel.fromJson(json['bandara']),
    );
  }
}

// ─── BANDARA ──────────────────────────────────────────────────────────────────

class BandaraModel {
  final int idBandara;
  final String namaBandara;
  final String kodeBandara;

  BandaraModel({
    required this.idBandara,
    required this.namaBandara,
    required this.kodeBandara,
  });

  factory BandaraModel.fromJson(Map<String, dynamic> json) {
    return BandaraModel(
      idBandara: json['id_bandara'],
      namaBandara: json['nama_bandara'] ?? '',
      kodeBandara: json['kode_bandara'] ?? '',
    );
  }
}

// ─── KATEGORI ─────────────────────────────────────────────────────────────────

class KategoriModel {
  final int idKategori;
  final String namaKategori;
  final String deskripsi;

  KategoriModel({
    required this.idKategori,
    required this.namaKategori,
    required this.deskripsi,
  });

  factory KategoriModel.fromJson(Map<String, dynamic> json) {
    return KategoriModel(
      idKategori: json['id_kategori'],
      namaKategori: json['nama_kategori'] ?? '',
      deskripsi: json['deskripsi'] ?? '',
    );
  }
}