class NotifikasiModel {
  final int id;
  final String pesan;
  final String waktu;
  final String status;

  /// Opsional — dikirim backend jika notifikasi terkait penambahan alat baru
  final String? tipe;
  final String? namaAlat;
  final String? kodeAlat;

  NotifikasiModel({
    required this.id,
    required this.pesan,
    required this.waktu,
    required this.status,
    this.tipe,
    this.namaAlat,
    this.kodeAlat,
  });

  factory NotifikasiModel.fromJson(Map<String, dynamic> json) {
    return NotifikasiModel(
      id: json['id_notifikasi'] ?? 0,
      pesan: json['pesan'] ?? '',
      waktu: json['tanggal'] ?? '',
      status: json['status'] ?? '',
      // Field opsional dari backend (tersedia jika admin tambah alat baru)
      tipe: json['tipe'],
      namaAlat: json['nama_alat'],
      kodeAlat: json['kode_alat'],
    );
  }

  bool get sudahDibaca => status == 'Sudah Dibaca';

  /// True jika notifikasi ini adalah penambahan alat baru oleh admin
  bool get isAlatBaru =>
      tipe == 'alat_baru' ||
      pesan.toLowerCase().contains('alat baru') ||
      pesan.toLowerCase().contains('ditambahkan') ||
      pesan.toLowerCase().contains('alat ditambah');
}