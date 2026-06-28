import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);
  @override
  String toString() =>
      message.isEmpty ? 'Request failed ($statusCode)' : message;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  String? _token;

  String get _base => AppConfig.apiBase;

  void setToken(String? token) => _token = token;
  String? get token => _token;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final base = _base;
    final url = '$base$path';
    if (query == null || query.isEmpty) return Uri.parse(url);
    final q = <String, String>{};
    query.forEach((k, v) {
      if (v != null) q[k] = v.toString();
    });
    return Uri.parse(url).replace(queryParameters: q);
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _request('GET', _uri(path, query), null);

  Future<List<int>> getRawBytes(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final res = await http.get(_uri(path, query), headers: _headers);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(res.statusCode, 'Download failed (${res.statusCode})');
    }
    return res.bodyBytes;
  }

  Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
  }) => _request(
    'POST',
    _uri(path, query),
    body != null ? jsonEncode(body) : null,
  );

  Future<dynamic> delete(String path, {Map<String, dynamic>? query}) =>
      _request('DELETE', _uri(path, query), null);

  Future<dynamic> _request(String method, Uri uri, String? body) async {
    http.Response res;
    switch (method) {
      case 'GET':
        res = await http.get(uri, headers: _headers);
        break;
      case 'POST':
        res = await http.post(uri, headers: _headers, body: body);
        break;
      case 'DELETE':
        res = await http.delete(uri, headers: _headers);
        break;
      default:
        throw ApiException(500, 'Unsupported method $method');
    }
    return _decode(res);
  }

  dynamic _decode(http.Response res) {
    dynamic raw;
    if (res.body.isNotEmpty) {
      try {
        raw = jsonDecode(res.body);
      } catch (_) {
        raw = null;
      }
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return raw;
    String message = 'Request failed (${res.statusCode})';
    if (raw is Map<String, dynamic>) {
      message = (raw['message'] as String?) ?? message;
    } else if (res.statusCode == 413) {
      message = 'Attachment upload is too large. Try a smaller file.';
    }
    throw ApiException(res.statusCode, message);
  }
}
