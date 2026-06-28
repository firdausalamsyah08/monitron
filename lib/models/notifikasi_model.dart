class NotifikasiModel {
  final int id;
  final String pesan;
  final String waktu;
  final String status;

  NotifikasiModel({
    required this.id,
    required this.pesan,
    required this.waktu,
    required this.status,
  });

  factory NotifikasiModel.fromJson(Map<String, dynamic> json) {
    return NotifikasiModel(
      id: json['id_notifikasi'],
      pesan: json['pesan'] ?? '',
      waktu: json['tanggal'] ?? '',
      status: json['status'] ?? '',
    );
  }

  bool get sudahDibaca => status == 'Sudah Dibaca';
}