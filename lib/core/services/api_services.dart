import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';

class ApiService {
  // Ambil token dari storage
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // Header dengan token
  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // Helper: parse response dengan aman + tangkap error dari server (401/422/500 dll)
  static Map<String, dynamic> _handleResponse(http.Response response) {
    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      body = decoded is Map<String, dynamic> ? decoded : {'data': decoded};
    } catch (e) {
      return {
        'success': false,
        'statusCode': response.statusCode,
        'message': 'Gagal membaca respons server (status ${response.statusCode})',
      };
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    // Status error tetap dikembalikan (biasanya server sudah kirim 'message')
    body['success'] = body['success'] ?? false;
    body['statusCode'] = response.statusCode;
    return body;
  }

  // GET request
  static Future<Map<String, dynamic>> get(String url) async {
    try {
      final response = await http.get(Uri.parse(url), headers: await _headers());
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Tidak dapat terhubung ke server: $e'};
    }
  }

  // POST request
  static Future<Map<String, dynamic>> post(
    String url,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: await _headers(),
        body: jsonEncode(body),
      );
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Tidak dapat terhubung ke server: $e'};
    }
  }

  // PUT request (dipakai untuk update log, sesuai route Route::put di Laravel)
  static Future<Map<String, dynamic>> put(
    String url,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await http.put(
        Uri.parse(url),
        headers: await _headers(),
        body: jsonEncode(body),
      );
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Tidak dapat terhubung ke server: $e'};
    }
  }

  // PATCH request
  static Future<Map<String, dynamic>> patch(
    String url,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await http.patch(
        Uri.parse(url),
        headers: await _headers(),
        body: jsonEncode(body),
      );
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Tidak dapat terhubung ke server: $e'};
    }
  }

  // Scan barcode alat
  static Future<Map<String, dynamic>?> getAlatByBarcode(String kode) async {
    final url = Uri.parse(ApiConstants.scanBarcode(kode));
    try {
      final response = await http.get(url, headers: await _headers());
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['success'] == true) {
          return body['data'];
        }
      }
    } catch (e) {
      // gagal koneksi/parsing -> return null di bawah
    }
    return null;
  }
}