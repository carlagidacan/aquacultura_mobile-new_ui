import 'package:http/http.dart' as http;

class ApiConfig {
  // Default request headers
  static Map<String, String> defaultHeaders({String? token}) {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // Timeout settings
  static const Duration connectionTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);

  // Optional: generic HTTP helpers
  static Future<http.Response> get(Uri url, {String? token}) {
    return http
        .get(url, headers: defaultHeaders(token: token))
        .timeout(connectionTimeout);
  }

  static Future<http.Response> post(Uri url, Object body, {String? token}) {
    return http
        .post(url, headers: defaultHeaders(token: token), body: body)
        .timeout(connectionTimeout);
  }
}