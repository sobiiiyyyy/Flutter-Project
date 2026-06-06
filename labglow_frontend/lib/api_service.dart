import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  final String baseUrl = "http://10.0.2.2:5000/api";
  final _storage = const FlutterSecureStorage();

  // Authentication
  Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      final res = await http.post(Uri.parse('$baseUrl/auth/login'),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({"email": email, "password": password}));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        await _storage.write(key: "jwt_token", value: data["token"]);
        return data;
      }
      return null;
    } catch (e) { return null; }
  }

  Future<bool> register(String name, String email, String password, String role) async {
    try {
      final res = await http.post(Uri.parse('$baseUrl/auth/register'),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({"name": name, "email": email, "password": password, "role": role}));
      return res.statusCode == 201;
    } catch (e) { return false; }
  }

  Future<void> logout() async => await _storage.delete(key: "jwt_token");

  // Admin & Data Fetching
  Future<List<dynamic>?> getAdminBookings() async => _getSecureList('$baseUrl/reservations/admin');
  Future<List<dynamic>?> getUserBookings() async => _getSecureList('$baseUrl/reservations/user');
  Future<List<dynamic>?> getLabs() async => _getSecureList('$baseUrl/labs');
  Future<List<dynamic>?> getAssets(int labId) async => _getSecureList('$baseUrl/labs/$labId/assets');

  // CRUD Actions
  Future<bool> addLab(String name, String loc) async => _postSecure('$baseUrl/labs', {"lab_name": name, "location": loc});
  Future<bool> updateLab(int id, String name, String loc) async {
    final token = await _storage.read(key: "jwt_token");
    final res = await http.put(Uri.parse('$baseUrl/labs'),
      headers: {"Content-Type": "application/json", "Authorization": "Bearer $token"},
      body: jsonEncode({"id": id, "lab_name": name, "location": loc}),
    );
    return res.statusCode == 200;
  }

  Future<bool> deleteLab(int id) async {
    final token = await _storage.read(key: "jwt_token");
    final res = await http.delete(Uri.parse('$baseUrl/labs/$id'), headers: {"Authorization": "Bearer $token"});
    return res.statusCode == 200;
  }

  Future<bool> addAsset(int labId, String tag, String name, String type, int clear) async =>
      _postSecure('$baseUrl/assets', {"lab_id": labId, "asset_tag": tag, "name": name, "item_type": type, "required_clearance": clear});

  Future<bool> updateAsset(int id, String name, String type, int clear, String status) async {
    final token = await _storage.read(key: "jwt_token");
    final res = await http.put(Uri.parse('$baseUrl/assets'),
      headers: {"Content-Type": "application/json", "Authorization": "Bearer $token"},
      body: jsonEncode({"id": id, "name": name, "item_type": type, "required_clearance": clear, "status": status}),
    );
    return res.statusCode == 200;
  }

  Future<bool> deleteAsset(int id) async {
    final token = await _storage.read(key: "jwt_token");
    final res = await http.delete(Uri.parse('$baseUrl/assets/$id'), headers: {"Authorization": "Bearer $token"});
    return res.statusCode == 200;
  }

  Future<bool> updateStatus(int resId, String action, String notes) async =>
      _postSecure('$baseUrl/reservations/approve', {"reservationId": resId, "action": action, "notes": notes});

  // Internal Helpers
  Future<List<dynamic>?> _getSecureList(String url) async {
    final token = await _storage.read(key: "jwt_token");
    final res = await http.get(Uri.parse(url), headers: {"Authorization": "Bearer $token"});
    return res.statusCode == 200 ? jsonDecode(res.body) : null;
  }

  Future<bool> _postSecure(String url, Map<String, dynamic> body) async {
    final token = await _storage.read(key: "jwt_token");
    final res = await http.post(Uri.parse(url), headers: {"Content-Type": "application/json", "Authorization": "Bearer $token"}, body: jsonEncode(body));
    return res.statusCode == 200 || res.statusCode == 201;
  }
}