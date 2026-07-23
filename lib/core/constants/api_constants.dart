class ApiConstants {
  // Ganti dengan IP server saat testing di device fisik
  //static const String baseUrl ='http://172.20.10.3:8000/api'
  //'http://10.0.2.2:8000/api'; emulator
  static const String baseUrl = 'http://172.20.10.3:8000/api'; // device fisik

  // ==========================================
  // AUTH
  // ==========================================
  static const String login  = '$baseUrl/login';
  static const String logout = '$baseUrl/logout';
  static const String me     = '$baseUrl/me';

  // ==========================================
  // TEKNISI - ALAT
  // ==========================================
  static const String alat = '$baseUrl/teknisi/alat';
  static String scanBarcode(String kode) => '$baseUrl/teknisi/alat/scan/$kode';

  // ==========================================
  // TEKNISI - LOG HARIAN
  // ==========================================
  static const String inputLog = '$baseUrl/teknisi/log';
  static String updateLog(int idLog) => '$baseUrl/teknisi/log/$idLog';
  static String detailLog(int idLog) => '$baseUrl/teknisi/log/detail/$idLog';
  static String history(int idAlat) => '$baseUrl/teknisi/log/$idAlat/history';

  // ==========================================
  // TEKNISI - NOTIFIKASI
  // ==========================================
  static const String notifikasi = '$baseUrl/teknisi/notifikasi';
  static String bacaNotifikasi(int id) => '$baseUrl/teknisi/notifikasi/$id/baca';

  // ==========================================
  // TEKNISI - LAPORAN PERBAIKAN
  // ==========================================
  static const String kerusakan = '$baseUrl/teknisi/laporan';
  static String detailLaporan(int idLaporan) => '$baseUrl/teknisi/laporan/$idLaporan';
  static String selesaikanKerusakan(int idLaporan) =>
      '$baseUrl/teknisi/laporan/$idLaporan/selesai';
}