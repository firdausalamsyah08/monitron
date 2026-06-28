class ApiConstants {
  // Ganti dengan IP server saat testing di device fisik
  //static const String baseUrl ='http://172.20.10.3:8000/api
  //'http://10.0.2.2:8000/api'; emulator
  static const String baseUrl = 'http://172.20.10.3:8000/api'; // device fisik

  // Auth
  static const String login  = '$baseUrl/login';
  static const String logout = '$baseUrl/logout';
  static const String me     = '$baseUrl/me';

  // Teknisi
  static const String alat       = '$baseUrl/teknisi/alat';
  static const String inputLog   = '$baseUrl/teknisi/log';
  static const String notifikasi = '$baseUrl/teknisi/notifikasi';
  static const String kerusakan  = '$baseUrl/teknisi/laporan';

  static String history(int idAlat)       => '$baseUrl/teknisi/log/$idAlat/history';
  static String detailLog(int idLog)      => '$baseUrl/teknisi/log/detail/$idLog';
  static String bacaNotifikasi(int id)    => '$baseUrl/teknisi/notifikasi/$id/baca';

  
  static String selesaikanKerusakan(int idLaporan) => '$baseUrl/teknisi/laporan/$idLaporan/selesai';
}