import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_endpoints.dart';

class NetworkService {
  static http.Client? _client;

  static http.Client get client {
    _client ??= http.Client();
    return _client!;
  }

  // For testing purposes
  static set client(http.Client mockClient) {
    _client = mockClient;
  }

  static Future<(bool, String?)> isServerReachable(String url) async {
    try {
      final uri = Uri.parse(url);
      final response = await client.get(uri).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Connection timed out after 10 seconds');
        },
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return (true, null);
      } else if (response.statusCode == 404) {
        return (false, 'Server endpoint not found (404)');
      } else if (response.statusCode >= 500) {
        return (false, 'Server error (${response.statusCode})');
      } else {
        return (true, 'Server responded with status: ${response.statusCode}');
      }
    } on TimeoutException catch (_) {
      return (false, 'Connection timed out. Server might be starting up or temporarily unavailable.');
    } on SocketException catch (e) {
      return (false, 'Network error: ${e.message}');
    } catch (e) {
      return (false, 'Connection error: ${e.toString()}');
    }
  }

  static Future<http.Response> post(String url, Map<String, dynamic> body, {Map<String, String>? headers}) async {
    final uri = Uri.parse(url);
    final requestHeaders = {
      ...ApiEndpoints.defaultHeaders,
      if (headers != null) ...headers,
    };

    try {
      final response = await http.post(
        uri,
        headers: requestHeaders,
        body: json.encode(body),
      ).timeout(ApiEndpoints.connectionTimeout);

      return response;
    } catch (e) {
      rethrow;
    }
  }
}
