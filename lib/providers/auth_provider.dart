import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/auth_storage.dart';
import '../config/api_endpoints.dart';

class Task {
  final String title;
  final String description;
  final DateTime startDate;
  final DateTime dueDate;
  final bool status;

  Task({
    required this.title,
    this.description = "",
    required this.startDate,
    required this.dueDate,
    this.status = false,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      title: json['title'] ?? "Untitled Task",
      description: json['description'] ?? "",
      startDate: json['startDate'] != null
          ? DateTime.parse(json['startDate'])
          : DateTime.now(),
      dueDate: json['dueDate'] != null
          ? DateTime.parse(json['dueDate'])
          : DateTime.now().add(const Duration(days: 1)),
      status: json['status'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'startDate': startDate.toIso8601String(),
      'dueDate': dueDate.toIso8601String(),
      'status': status,
    };
  }
}

class User {
  final String id;
  final String name;
  final String email;
  final String role;
  final String schedule;
  final List<Task> tasks;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.schedule = "8:00 AM - 4:00 PM",
    this.tasks = const [],
  });

  factory User.fromJson(Map<String, dynamic> json) {
    List<Task> parsedTasks = [];
    if (json['tasks'] != null) {
      try {
        parsedTasks = (json['tasks'] as List)
            .map((taskJson) => Task.fromJson(taskJson))
            .toList();
      } catch (e) {
        print("Error parsing tasks: $e");
      }
    }

    return User(
      id: json['id'] ?? "",
      name: json['name'] ?? "User",
      email: json['email'] ?? "",
      role: json['role'] ?? "user",
      schedule: json['schedule'] ?? "8:00 AM - 4:00 PM",
      tasks: parsedTasks,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'schedule': schedule,
      'tasks': tasks.map((task) => task.toJson()).toList(),
    };
  }
}

class AuthProvider with ChangeNotifier {
  bool _isLoading = false;
  bool _isInitializing = true; // Add initialization state
  String? _token;
  User? _user;
  String? _errorMessage;

  AuthProvider() {
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      // Check if there's a stored token
      final token = AuthStorage.token;
      if (token != null) {
        _token = token;
        final userData = AuthStorage.userData;
        if (userData != null) {
          _user = User.fromJson(userData);
        }
      }
    } catch (e) {
      print('AuthProvider initialization error: $e');
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  bool get isLoading => _isLoading;
  bool get isInitializing => _isInitializing;
  bool get isAuth => _token != null;
  String? get token => _token;
  User? get user => _user;
  String? get errorMessage => _errorMessage;

  void _setError(String message) {
    _errorMessage = message;
    _isLoading = false;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> _saveAuthData(String token, User user) async {
    await AuthStorage.setToken(token);
    await AuthStorage.setUserId(user.id);
    await AuthStorage.setUserData(user.toJson());
  }

  // -------------------------
  // Login method (members only)
  // -------------------------
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      print('Mobile: Attempting login with email: ${email.trim()}');
      print('Mobile: API endpoint: ${ApiEndpoints.login}');
      print('Mobile: Headers: ${ApiEndpoints.defaultHeaders}');
      
      final response = await http.post(
        Uri.parse(ApiEndpoints.login),
        headers: ApiEndpoints.defaultHeaders,
        body: json.encode({
          'email': email.trim(),
          'password': password,
        }),
      ).timeout(
        ApiEndpoints.connectionTimeout,
        onTimeout: () {
          _setError('Connection timed out. Please try again.');
          throw TimeoutException('Request timed out');
        },
      );

      print('Mobile: Login response status: ${response.statusCode}');
      print('Mobile: Login response body: ${response.body}');

      Map<String, dynamic> responseData = {};
      try {
        responseData = json.decode(response.body);
      } catch (e) {
        print('Mobile: Error parsing response: $e');
        _setError("Server returned invalid data. Please try again.");
        return false;
      }

      if (response.statusCode == 200 && responseData['token'] != null) {
        _token = responseData['token'];
        _user = User.fromJson(responseData['user']);

        // ✅ Only allow "user" role (members)
        if (_user!.role != 'user') {
          _token = null;
          _user = null;
          _setError('Only members are allowed to log in.');
          return false;
        }

        await _saveAuthData(_token!, _user!);
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _setError(responseData['message'] ?? 'Login failed');
        return false;
      }
    } catch (e) {
      print('Mobile: Login error details: $e');
      print('Mobile: Error type: ${e.runtimeType}');
      if (e is TimeoutException) {
        _setError('Connection timed out. Please check your internet connection.');
      } else if (e is SocketException) {
        _setError('Network error: ${e.message}');
      } else {
        _setError('Connection error: ${e.toString()}');
      }
      return false;
    }
  }

  // -------------------------
  // Logout
  // -------------------------
  Future<void> logout() async {
    _token = null;
    _user = null;
    await AuthStorage.clearAll();
    notifyListeners();
  }

  // -------------------------
  // Auto login
  // -------------------------
  Future<bool> tryAutoLogin() async {
    try {
      print('Mobile: Attempting auto-login...');
      final token = AuthStorage.token;
      if (token == null) {
        print('Mobile: No stored token found');
        _isInitializing = false;
        notifyListeners();
        return false;
      }

      print('Mobile: Found stored token, checking user data...');
      _token = token;
      final userData = AuthStorage.userData;
      if (userData != null) {
        _user = User.fromJson(userData);
        print('Mobile: Auto-login successful for user: ${_user?.email}');
        _isInitializing = false;
        notifyListeners();
        return true;
      } else {
        print('Mobile: No user data found, clearing token');
        await AuthStorage.clearAll();
        _token = null;
        _user = null;
        _isInitializing = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      print('Mobile: Auto-login error: $e');
      await AuthStorage.clearAll();
      _token = null;
      _user = null;
      _isInitializing = false;
      notifyListeners();
      return false;
    }
  }
}
