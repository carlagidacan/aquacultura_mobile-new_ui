import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:myapp/config/api_endpoints.dart';
import '../config/api_config.dart';
import 'auth_storage.dart';

/// Service class for handling transplant-related API operations
class TransplantService {
  /// Fetches all transplants from the server for the authenticated user
  static Future<dynamic> getAllTransplantsRaw() async {
    final token = AuthStorage.token;

    if (token == null) {
      throw Exception('Authentication token not found');
    }

    final response = await http.get(
      Uri.parse('${ApiEndpoints.transplants}'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load transplants: ${response.body}');
    }
  }

  /// Fetches a transplant by ID from the server
  static Future<dynamic> getTransplantByIdRaw(String id) async {
    final token = AuthStorage.token;

    if (token == null) {
      throw Exception('Authentication token not found');
    }

    final response = await http.get(
      Uri.parse('${ApiEndpoints.transplants}/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load transplant: ${response.body}');
    }
  }

  /// Creates a new transplant on the server
  static Future<dynamic> createTransplantRaw(
      Map<String, dynamic> transplantData) async {
    final token = AuthStorage.token;

    if (token == null) {
      throw Exception('Authentication token not found');
    }

    final response = await http.post(
      Uri.parse('${ApiEndpoints.transplants}'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode(transplantData),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to create transplant: ${response.body}');
    }
  }

  /// Updates an existing transplant on the server
  static Future<dynamic> updateTransplantRaw(
      String id, Map<String, dynamic> transplantData) async {
    final token = AuthStorage.token;

    if (token == null) {
      throw Exception('Authentication token not found');
    }

    final response = await http.put(
      Uri.parse('${ApiEndpoints.transplants}/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode(transplantData),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to update transplant: ${response.body}');
    }
  }

  /// Deletes a transplant from the server
  static Future<dynamic> deleteTransplant(String id) async {
    final token = AuthStorage.token;

    if (token == null) {
      throw Exception('Authentication token not found');
    }

    final response = await http.delete(
      Uri.parse('${ApiEndpoints.transplants}/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to delete transplant: ${response.body}');
    }
  }
}
