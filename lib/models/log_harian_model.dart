import 'alat_model.dart';

class LogHarianModel {
  final int idLog;
  final AlatModel alat;
  final DateTime tanggal;
  final double jamOperasional;
  final double jamTerputus;
  final String kondisi;
  final String? catatan;
  final String? performa;
  final DateTime? createdAt;

  LogHarianModel({
    required this.idLog,
    required this.alat,
    required this.tanggal,
    required this.jamOperasional,
    required this.jamTerputus,
    required this.kondisi,
    this.catatan,
    this.performa,
    this.createdAt,
  });

  factory LogHarianModel.fromJson(Map<String, dynamic> json) {
    return LogHarianModel(
      idLog: json['id_log'],
      alat: AlatModel.fromJson(json['alat']),
      tanggal: DateTime.parse(json['tanggal']),
      jamOperasional:
          double.tryParse(json['jam_operasional'].toString()) ?? 0,
      jamTerputus:
          double.tryParse(json['jam_terputus'].toString()) ?? 0,
      kondisi: json['kondisi'] ?? '',
      catatan: json['catatan'],
      performa: json['performa'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_alat': alat.idAlat,
      'tanggal':
          '${tanggal.year}-${tanggal.month.toString().padLeft(2, '0')}-${tanggal.day.toString().padLeft(2, '0')}',
      'jam_operasional': jamOperasional,
      'jam_terputus': jamTerputus,
      'kondisi': kondisi,
      if (catatan != null && catatan!.isNotEmpty) 'catatan': catatan,
    };
  }

  // Helper getters
  String get namaAlat => alat.namaAlat;
  String get namaLokasi => alat.lokasi.namaLokasi;
  String get namaBandara => alat.lokasi.bandara.namaBandara;
  String get kodeBandara => alat.lokasi.bandara.kodeBandara;
  String get bandaraLengkap =>
      '${alat.lokasi.bandara.namaBandara} (${alat.lokasi.bandara.kodeBandara})';

  String get performaDisplay => performa ?? '-';

  String get tanggalFormatted {
    const bulan = [
      '',
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    return '${tanggal.day.toString().padLeft(2, '0')} '
        '${bulan[tanggal.month]} '
        '${tanggal.year}';
  }
}