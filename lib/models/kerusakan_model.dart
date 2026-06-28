class KerusakanModel {
  final int idLaporan;
  final int idAlat;
  final int idPengguna;
  final String namaPeralatan;
  final String kategoriKerusakan;
  final String bagianKerusakan;
  final String tindakan;
  final String tanggalKerusakan;
  final String? tanggalSelesai;
  final double jamTerputus;
  final String? keterangan;
  final String status;

  KerusakanModel({
    required this.idLaporan,
    required this.idAlat,
    required this.idPengguna,
    required this.namaPeralatan,
    required this.kategoriKerusakan,
    required this.bagianKerusakan,
    required this.tindakan,
    required this.tanggalKerusakan,
    this.tanggalSelesai,
    required this.jamTerputus,
    this.keterangan,
    required this.status,
  });

  factory KerusakanModel.fromJson(Map<String, dynamic> json) {
    return KerusakanModel(
      idLaporan: json['id_laporan'],
      idAlat: json['id_alat'],
      idPengguna: json['id_pengguna'],
      namaPeralatan: json['nama_peralatan'],
      kategoriKerusakan: json['kategori_kerusakan'],
      bagianKerusakan: json['bagian_kerusakan'],
      tindakan: json['tindakan'],
      tanggalKerusakan: json['tanggal_kerusakan'],
      tanggalSelesai: json['tanggal_selesai'],
      jamTerputus: double.parse(json['jam_terputus'].toString()),
      keterangan: json['keterangan'],
      status: json['status'] ?? 'Proses',
    );
  }

  bool get sudahSelesai => status == 'Selesai';
}