import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class WaterReadings {
  final double temperature;
  final double ph;
  final DateTime? timestamp;

  WaterReadings({
    this.temperature = 0.0,
    this.ph = 0.0,
    this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'temperature': temperature,
    'ph': ph,
    'timestamp': timestamp?.toIso8601String(),
  };

  factory WaterReadings.fromJson(Map<String, dynamic> json) {
    return WaterReadings(
      temperature: json['temperature']?.toDouble() ?? 0.0,
      ph: json['ph']?.toDouble() ?? 0.0,
      timestamp: json['timestamp'] != null ? DateTime.parse(json['timestamp']) : null,
    );
  }
}

class WaterReadingsService {
  static const String _apiUrl = 'https://aquacultura-server.onrender.com/api/readings/latest';
  static WaterReadings? _memoryCache;
  static DateTime? _lastFetch;
  static int _retryCount = 0;
  static const int _maxRetries = 3;

  static Future<WaterReadings> getReadings({String? authToken}) async {
    try {
      if (_isMemoryCacheValid()) {
        return _memoryCache!;
      }

      if (authToken == null) {
        throw Exception('No authentication token provided');
      }

      final response = await http.get(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      ).timeout(const Duration(seconds: 10));

      debugPrint('Water readings response: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final readings = WaterReadings(
          temperature: (data['temperature'] ?? 0.0).toDouble(),
          ph: (data['ph'] ?? 0.0).toDouble(),
          timestamp: DateTime.now(),
        );
        
        _memoryCache = readings;
        _lastFetch = DateTime.now();
        return readings;
      } else {
        throw Exception('API error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error fetching water readings: $e');
      return _memoryCache ?? WaterReadings(timestamp: DateTime.now());
    } finally {
      _retryCount = 0;
    }
  }

  static bool _isMemoryCacheValid() {
    if (_memoryCache != null && _lastFetch != null) {
      final cacheAge = DateTime.now().difference(_lastFetch!);
      return cacheAge.inSeconds < 30; // Reduced cache time for testing
    }
    return false;
  }
}
