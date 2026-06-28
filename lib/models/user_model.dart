class UserModel {
  final int idPengguna;
  final String nama;
  final String username;
  final String role; // 'admin' atau 'teknisi'
  final int? idBandara;
  final String? namaBandara;
  final String? kodeBandara;

  UserModel({
    required this.idPengguna,
    required this.nama,
    required this.username,
    required this.role,
    this.idBandara,
    this.namaBandara,
    this.kodeBandara,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      idPengguna: json['id_pengguna'],
      nama: json['nama'],
      username: json['username'],
      role: json['role'],
      idBandara: json['id_bandara'],
      namaBandara: json['nama_bandara'],
      kodeBandara: json['kode_bandara'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_pengguna': idPengguna,
      'nama': nama,
      'username': username,
      'role': role,
      'id_bandara': idBandara,
      'nama_bandara': namaBandara,
      'kode_bandara': kodeBandara,
    };
  }
}