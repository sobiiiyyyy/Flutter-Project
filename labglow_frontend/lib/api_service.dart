import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  static const String _baseUrl = 'http://10.0.2.2:5000/api';
  final _storage = const FlutterSecureStorage();

  // ───────────────────────── AUTH ─────────────────────────

  Future<String?> getToken() async {
    return _storage.read(key: 'jwt_token');
  }

  Future<Map<String, String>> _headers() async {
    final token = await getToken();

    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ───────────────────────── CORE RESPONSE HANDLER ─────────────────────────

  dynamic _decodeResponse(http.Response res) {
    if (res.body.isEmpty) return null;
    return jsonDecode(res.body);
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;

    if (data is Map && data['data'] is List) {
      return data['data'];
    }

    return [];
  }

  // ───────────────────────── AUTH ─────────────────────────

  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email.trim(), 'password': password}),
    );

    final data = _decodeResponse(res);

    if (res.statusCode != 200) {
      throw Exception(data?['message'] ?? 'Login failed');
    }

    await _storage.write(key: 'jwt_token', value: data['token']);
    await _storage.write(key: 'user_data', value: jsonEncode(data['user']));

    return data;
  }

  Future<bool> register(
      String name,
      String email,
      String password,
      String role,
      ) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email.trim(),
        'password': password,
        'role': role,
      }),
    );

    if (res.statusCode != 201 && res.statusCode != 200) {
      final data = _decodeResponse(res);
      throw Exception(data?['message'] ?? 'Registration failed');
    }

    return true;
  }

  Future<void> logout() async {
    await _storage.deleteAll();
  }

  Future<Map<String, dynamic>?> getCachedUser() async {
    final raw = await _storage.read(key: 'user_data');
    if (raw == null) return null;
    return jsonDecode(raw);
  }

  // ───────────────────────── LABS ─────────────────────────

  Future<List<dynamic>> getLabs() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/labs'),
      headers: await _headers(),
    );

    final data = _decodeResponse(res);

    if (res.statusCode != 200) return [];

    return _extractList(data);
  }

  Future<void> addLab(String name, String location) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/labs'),
      headers: await _headers(),
      body: jsonEncode({
        'lab_name': name,
        'location': location,
      }),
    );

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Failed to add lab');
    }
  }

  Future<void> updateLab(int id, String name, String location) async {
    final res = await http.put(
      Uri.parse('$_baseUrl/labs'),
      headers: await _headers(),
      body: jsonEncode({
        'id': id,
        'lab_name': name,
        'location': location,
      }),
    );

    if (res.statusCode != 200) {
      throw Exception('Failed to update lab');
    }
  }

  Future<void> deleteLab(int id) async {
    final res = await http.delete(
      Uri.parse('$_baseUrl/labs/$id'),
      headers: await _headers(),
    );

    if (res.statusCode != 200) {
      throw Exception('Failed to delete lab');
    }
  }

  // ───────────────────────── ASSETS (FIXED) ─────────────────────────

  Future<List<dynamic>> getAssets(int labId) async {
    final res = await http.get(
      Uri.parse('$_baseUrl/labs/$labId/assets'),
      headers: await _headers(),
    );

    final data = _decodeResponse(res);

    if (res.statusCode != 200) return [];

    return _extractList(data);
  }

  Future<void> addAsset(
      int labId,
      String tag,
      String name,
      String type,
      int clearance,
      ) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/assets'),
      headers: await _headers(),
      body: jsonEncode({
        'lab_id': labId,
        'asset_tag': tag,
        'name': name,
        'item_type': type,
        'required_clearance': clearance,
      }),
    );

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Failed to add asset');
    }
  }

  Future<void> updateAsset(
      int id,
      String name,
      String type,
      int clearance,
      String status,
      ) async {
    final res = await http.put(
      Uri.parse('$_baseUrl/assets'),
      headers: await _headers(),
      body: jsonEncode({
        'id': id,
        'name': name,
        'item_type': type,
        'required_clearance': clearance,
        'status': status,
      }),
    );

    if (res.statusCode != 200) {
      throw Exception('Failed to update asset');
    }
  }

  Future<void> deleteAsset(int id) async {
    final res = await http.delete(
      Uri.parse('$_baseUrl/assets/$id'),
      headers: await _headers(),
    );

    if (res.statusCode != 200) {
      throw Exception('Failed to delete asset');
    }
  }

  // ───────────────────────── BOOKINGS ─────────────────────────

  Future<List<dynamic>> getUserBookings() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/reservations/user'),
      headers: await _headers(),
    );

    if (res.statusCode != 200) return [];

    return _extractList(_decodeResponse(res));
  }

  Future<List<dynamic>> getAdminBookings() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/reservations/admin'),
      headers: await _headers(),
    );

    if (res.statusCode != 200) return [];

    return _extractList(_decodeResponse(res));
  }

  Future<void> requestBooking(
      int assetId,
      String date,
      String startTime,
      String endTime,
      ) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/reservations'),
      headers: await _headers(),
      body: jsonEncode({
        'assetId': assetId,
        'date': date,
        'startTime': startTime,
        'endTime': endTime,
      }),
    );

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Booking failed');
    }
  }

  Future<void> processApproval(
      int reservationId,
      String action,
      String notes,
      ) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/reservations/approve'),
      headers: await _headers(),
      body: jsonEncode({
        'reservationId': reservationId,
        'action': action,
        'notes': notes,
      }),
    );

    if (res.statusCode != 200) {
      throw Exception('Approval failed');
    }
  }
}