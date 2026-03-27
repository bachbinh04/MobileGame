// ApiClient.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../Config/config_url.dart';

class ApiClient {
  final String baseUrl;
  final Duration timeoutDuration = const Duration(seconds: 30);

  ApiClient({String? baseUrl})
      : baseUrl = baseUrl ?? Config_URL.baseUrl;

  // Hàm xử lý URL an toàn (tránh lỗi thừa/thiếu dấu /)
  Uri _buildUri(String endpoint) {
    String url = baseUrl;

    if (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }

    if (!endpoint.startsWith('/')) {
      endpoint = '/$endpoint';
    }

    return Uri.parse('$url$endpoint');
  }

  // --- GET ---
  Future<http.Response> get(
      String endpoint, {
        Map<String, String>? headers,
      }) async {
    try {
      return await http
          .get(
        _buildUri(endpoint),
        headers: _buildHeaders(headers),
      )
          .timeout(timeoutDuration);
    } catch (e) {
      throw Exception('Lỗi kết nối GET: $e');
    }
  }

  // --- POST ---
  Future<http.Response> post(
      String endpoint, {
        Map<String, String>? headers,
        dynamic body,
      }) async {
    try {
      return await http
          .post(
        _buildUri(endpoint),
        headers: _buildHeaders(headers),
        body: body != null ? jsonEncode(body) : null,
      )
          .timeout(timeoutDuration);
    } catch (e) {
      throw Exception('Lỗi kết nối POST: $e');
    }
  }

  // --- PUT ---
  Future<http.Response> put(
      String endpoint, {
        Map<String, String>? headers,
        dynamic body,
      }) async {
    try {
      return await http
          .put(
        _buildUri(endpoint),
        headers: _buildHeaders(headers),
        body: body != null ? jsonEncode(body) : null,
      )
          .timeout(timeoutDuration);
    } catch (e) {
      throw Exception('Lỗi kết nối PUT: $e');
    }
  }

  // --- DELETE ---
  Future<http.Response> delete(
      String endpoint, {
        Map<String, String>? headers,
      }) async {
    try {
      return await http
          .delete(
        _buildUri(endpoint),
        headers: _buildHeaders(headers),
      )
          .timeout(timeoutDuration);
    } catch (e) {
      throw Exception('Lỗi kết nối DELETE: $e');
    }
  }

  // Hàm tạo Header mặc định
  Map<String, String> _buildHeaders(Map<String, String>? headers) {
    final Map<String, String> defaultHeaders = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (headers != null) {
      defaultHeaders.addAll(headers);
    }

    return defaultHeaders;
  }
}
