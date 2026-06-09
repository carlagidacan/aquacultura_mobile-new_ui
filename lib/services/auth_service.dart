import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:myapp/config/api_endpoints.dart';
import '../config/api_config.dart';
import '../models/user.dart';

class AuthService {
  /// Login only allows members (role = 'user') to access mobile
  static Future<User> login(String email, String password) async {
    try {
      final response = await http
          .post(
            Uri.parse(ApiEndpoints.login),
            headers: ApiConfig.defaultHeaders(),
            body: jsonEncode({
              'email': email.trim(),
              'password': password.trim(),
            }),
          )
          .timeout(ApiConfig.connectionTimeout);

      print('Status code: ${response.statusCode}');
      print('Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final user = User.fromJson(data);

        // Enforce members-only login
        if (user.role != 'user') {
          throw Exception('Only garden members can log in on mobile.');
        }

        return user;
      } else {
        final errorData = jsonDecode(response.body);
        final message = errorData['message'] ?? 'Failed to login';
        throw Exception(message);
      }
    } catch (e) {
      throw Exception('Login error: ${e.toString()}');
    }
  }

  /// Logout with token
  static Future<void> logout(String token) async {
    try {
      final response = await http.post(
        Uri.parse(ApiEndpoints.logout),
        headers: ApiConfig.defaultHeaders(token: token),
      );

      if (response.statusCode != 200) {
        final errorData = jsonDecode(response.body);
        final message = errorData['message'] ?? 'Failed to logout';
        throw Exception(message);
      }
    } catch (e) {
      throw Exception('Logout error: ${e.toString()}');
    }
  }
}
