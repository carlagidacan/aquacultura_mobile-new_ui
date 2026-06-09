import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:myapp/config/api_endpoints.dart';
import '../config/api_config.dart';
import '../models/api_response.dart';

class WaterTemperatureService {
  static Future<Map<String, dynamic>> getLatestReading() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiEndpoints.waterTemperature}/latest'),
        headers: {'Content-Type': 'application/json'},
      );

      final apiResponse = ApiResponse.fromJson(jsonDecode(response.body));
      
      if (response.statusCode == 200) {
        return apiResponse.data;
      } else {
        throw Exception(apiResponse.message ?? 'Failed to fetch latest reading');
      }
    } catch (e) {
      throw Exception('Failed to connect to the server: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> getReadings({
    String? startDate,
    String? endDate,
    String? status,
  }) async {
    try {
      final queryParameters = <String, String>{};
      if (startDate != null) queryParameters['startDate'] = startDate;
      if (endDate != null) queryParameters['endDate'] = endDate;
      if (status != null) queryParameters['status'] = status;

      final uri = Uri.parse(ApiEndpoints.waterTemperature).replace(
        queryParameters: queryParameters,
      );

      final response = await http.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      final apiResponse = ApiResponse.fromJson(jsonDecode(response.body));

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(apiResponse.data);
      } else {
        throw Exception(apiResponse.message ?? 'Failed to fetch readings');
      }
    } catch (e) {
      throw Exception('Failed to connect to the server: $e');
    }
  }
}
