import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiService {
  static String get baseUrl => '${dotenv.env['URL']}/api';

  static Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<dynamic> get(String endpoint) async {
    return _request('GET', endpoint);
  }

  static Future<dynamic> post(String endpoint, dynamic data) async {
    return _request('POST', endpoint, data);
  }

  static Future<dynamic> put(String endpoint, dynamic data) async {
    return _request('PUT', endpoint, data);
  }

  static Future<dynamic> delete(String endpoint) async {
    return _request('DELETE', endpoint);
  }

  /// Downloads raw bytes — used for PDF reports.
  static Future<List<int>> getBytes(String endpoint) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await _getHeaders();
    final response = await http.get(url, headers: headers);
    if (response.statusCode == 401) {
      final refreshed = await _refreshToken();
      if (refreshed) {
        final retried = await http.get(url, headers: await _getHeaders());
        if (retried.statusCode >= 200 && retried.statusCode < 300) {
          return retried.bodyBytes;
        }
        throw Exception('Session expired. Please login again.');
      }
      throw Exception('Session expired. Please login again.');
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.bodyBytes;
    }
    throw Exception('Server error: ${response.statusCode}');
  }

  static Future<dynamic> _request(String method, String endpoint, [dynamic data]) async {
    http.Response response;
    try {
      response = await _sendRequest(method, endpoint, data);
    } catch (e) {
      throw Exception('Network error: $e');
    }

    if (response.statusCode == 401) {
      final refreshed = await _refreshToken();
      if (refreshed) {
        // Retry the request once
        response = await _sendRequest(method, endpoint, data);
        if (response.statusCode == 401) {
          throw Exception('Session expired. Please login again.');
        }
      } else {
        throw Exception('Session expired. Please login again.');
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    }
    throw Exception('Server error: ${response.statusCode} - ${response.body}');
  }

  static Future<http.Response> _sendRequest(String method, String endpoint, [dynamic data]) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await _getHeaders();
    if (method == 'GET') {
      return await http.get(url, headers: headers);
    } else if (method == 'POST') {
      return await http.post(url, headers: headers, body: jsonEncode(data));
    } else if (method == 'PUT') {
      return await http.put(url, headers: headers, body: jsonEncode(data));
    } else if (method == 'DELETE') {
      return await http.delete(url, headers: headers);
    } else {
      throw Exception('Unsupported method');
    }
  }

  static Future<bool> _refreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    final refreshToken = prefs.getString('refresh_token');
    if (refreshToken == null) return false;
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/auth/refresh'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        await prefs.setString('auth_token', data['accessToken']);
        await prefs.setString('refresh_token', data['refreshToken']);
        return true;
      }
    } catch (e) {}
    return false;
  }
}