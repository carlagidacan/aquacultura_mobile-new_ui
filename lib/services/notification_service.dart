import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:myapp/config/api_endpoints.dart';
import 'auth_storage.dart';

class NotificationService {

  /// Send a deletion request notification to admins
  static Future<dynamic> sendDeletionRequest({
    required String batchId,
    required String batchName,
    required String plantType,
    required String reason,
  }) async {
    try {
      final token = AuthStorage.token;
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      final url = '${ApiEndpoints.baseUrl}/notifications';
      print('Sending deletion request for batch: $batchName');

      final requestData = {
        'type': 'deletion_request',
        'title': 'Deletion Request for $batchName',
        'message': 'Batch: $batchName (ID: $batchId)\nPlant Type: $plantType\nReason: $reason\nRequested by: ${await AuthStorage.currentUserEmail ?? 'Unknown'}',
        'actionUrl': '/notifications', // Link to notifications page
      };

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(requestData),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('Deletion request sent successfully');
        return json.decode(response.body);
      } else {
        throw Exception('Failed to send deletion request: ${response.body}');
      }
    } catch (e) {
      print('Error in sendDeletionRequest: $e');
      rethrow;
    }
  }

  /// Get all notifications for the current user
  static Future<List<dynamic>> getNotifications() async {
    try {
      final token = AuthStorage.token;
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      final url = '${ApiEndpoints.baseUrl}/notifications';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        // Handle the nested response structure
        if (data is Map<String, dynamic> && data.containsKey('data') && data['data'] is Map) {
          final dataMap = data['data'] as Map<String, dynamic>;
          if (dataMap.containsKey('notifications') && dataMap['notifications'] is List) {
            final notifications = dataMap['notifications'] as List;
            return notifications;
          }
        }
        
        // Fallback to direct array if structure is different
        return data is List ? data : [];
      } else {
        throw Exception('Failed to fetch notifications: ${response.body}');
      }
    } catch (e) {
      print('[NotificationService] Error in getNotifications: $e');
      rethrow;
    }
  }

  /// Mark a notification as read
  static Future<dynamic> markNotificationAsRead(String notificationId) async {
    try {
      final token = AuthStorage.token;
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      final url = '${ApiEndpoints.baseUrl}/notifications/$notificationId/read';
      print('Marking notification as read: $notificationId');

      final response = await http.patch(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to mark notification as read: ${response.body}');
      }
    } catch (e) {
      print('Error in markNotificationAsRead: $e');
      rethrow;
    }
  }

  /// Fetch due crop notifications
  static Future<List<dynamic>> fetchDueCropNotifications() async {
    try {
      final token = AuthStorage.token;
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      final url = '${ApiEndpoints.baseUrl}/notifications/due-crops';
      print('Fetching due crop notifications from: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data is List ? data : [];
      } else {
        throw Exception('Failed to fetch due crop notifications: ${response.body}');
      }
    } catch (e) {
      print('Error in fetchDueCropNotifications: $e');
      rethrow;
    }
  }

  /// Fetch due task notifications
  static Future<List<dynamic>> fetchDueTaskNotifications() async {
    try {
      final token = AuthStorage.token;
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      final url = '${ApiEndpoints.baseUrl}/notifications/due-tasks';
      print('Fetching due task notifications from: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data is List ? data : [];
      } else {
        throw Exception('Failed to fetch due task notifications: ${response.body}');
      }
    } catch (e) {
      print('Error in fetchDueTaskNotifications: $e');
      rethrow;
    }
  }
}