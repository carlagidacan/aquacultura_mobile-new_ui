import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A centralized storage class for all app data
class AuthStorage {
  static String? _token;
  static String? _userId;
  static SharedPreferences? _prefs;
  static Map<String, dynamic>? _userData;
  static Map<String, dynamic> _cache = {};

  /// Initialize storage and load all values
  static Future<void> init() async {
    try {
      // Ensure we have a valid SharedPreferences instance
      _prefs = await SharedPreferences.getInstance();
      if (_prefs == null) {
        debugPrint('Failed to initialize SharedPreferences');
        return;
      }

      // Load token and user ID
      _token = _prefs!.getString('token');
      _userId = _prefs!.getString('userId');
      
      // Load user data
      final userDataStr = _prefs!.getString('userData');
      if (userDataStr != null) {
        try {
          _userData = json.decode(userDataStr);
        } catch (e) {
          debugPrint('Failed to parse user data: $e');
          _userData = null;
        }
      }

      // Load notification states from preferences into cache
      final keys = _prefs!.getKeys();
      _cache.clear(); // Clear existing cache
      for (final key in keys) {
        _cache[key] = _prefs!.get(key);
      }
    } catch (e) {
      debugPrint('Error initializing AuthStorage: $e');
      // Reset all values to ensure consistent state
      _prefs = null;
      _token = null;
      _userId = null;
      _userData = null;
      _cache.clear();
    }
  }

  /// Get the authentication token
  static String? get token => _token;
  
  /// Get the user ID
  static String? get userId => _userId;
  
  /// Get the user data
  static Map<String, dynamic>? get userData => _userData;
  
  /// Get the current user's member ID (email or ID)
  static String? get currentUserMemberId {
    if (_userData != null) {
      // Try to get email first, then ID, then name as fallback
      return _userData!['email'] ?? _userData!['id'] ?? _userData!['_id'] ?? _userData!['name'];
    }
    return null;
  }
  
  /// Get the current user's email
  static String? get currentUserEmail {
    return _userData?['email'];
  }
  
  /// Get the current user's name
  static String? get currentUserName {
    return _userData?['name'];
  }
  
  /// Get the current user's role
  static String? get currentUserRole {
    return _userData?['role'];
  }

  /// Set the authentication token
  static Future<void> setToken(String? token) async {
    _token = token;
    if (token != null) {
      await _prefs?.setString('token', token);
    } else {
      await _prefs?.remove('token');
    }
  }

  /// Set the user ID
  static Future<void> setUserId(String? userId) async {
    _userId = userId;
    if (userId != null) {
      await _prefs?.setString('userId', userId);
    } else {
      await _prefs?.remove('userId');
    }
  }

  /// Set user data
  static Future<void> setUserData(Map<String, dynamic>? data) async {
    _userData = data;
    if (data != null) {
      await _prefs?.setString('userData', json.encode(data));
    } else {
      await _prefs?.remove('userData');
    }
  }

  /// Get a stored value
  static T? getValue<T>(String key) {
    return _cache[key] as T?;
  }

  /// Set a value in storage
  static Future<void> setValue<T>(String key, T value) async {
    _cache[key] = value;
    if (value == null) {
      await _prefs?.remove(key);
    } else if (value is String) {
      await _prefs?.setString(key, value);
    } else if (value is int) {
      await _prefs?.setInt(key, value);
    } else if (value is double) {
      await _prefs?.setDouble(key, value);
    } else if (value is bool) {
      await _prefs?.setBool(key, value);
    } else if (value is List<String>) {
      await _prefs?.setStringList(key, value);
    } else if (value is Map || value is List) {
      await _prefs?.setString(key, json.encode(value));
    } else {
      throw Exception('Unsupported type for storage: ${value.runtimeType}');
    }
  }

  /// Get a timestamp value
  static DateTime? getTimestamp(String key) {
    final value = _prefs?.getString(key);
    return value != null ? DateTime.parse(value) : null;
  }

  /// Set a timestamp value
  static Future<void> setTimestamp(String key, DateTime value) async {
    await setValue(key, value.toIso8601String());
  }

  /// Remove a value from storage
  static Future<void> remove(String key) async {
    _cache.remove(key);
    await _prefs?.remove(key);
  }

  /// Clear all stored data
  static Future<void> clearAll() async {
    _token = null;
    _userId = null;
    _userData = null;
    _cache.clear();
    await _prefs?.clear();
  }
}
