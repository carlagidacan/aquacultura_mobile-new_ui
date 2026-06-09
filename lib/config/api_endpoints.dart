class ApiEndpoints {
  // Base URL for all API endpoints
  // Use the same URL as the web version (with www.)
  static const String baseUrl = 'https://aquacultura-server-u00v.onrender.com/api';
  
  // Alternative Heroku URLs to try if the above doesn't work:
  // static const String baseUrl = 'https://aquacultura-backend.herokuapp.com/api';
  // static const String baseUrl = 'https://aquacultura-server.herokuapp.com/api';
  // static const String baseUrl = 'https://your-heroku-app-name.herokuapp.com/api';
  
  // Auth endpoints
  static const String login = '$baseUrl/auth/login';
  static const String register = '$baseUrl/auth/register';
  static const String logout = '$baseUrl/auth/logout';
  
  // Resource endpoints
  static const String tasks = '$baseUrl/tasks';
  static const String batches = '$baseUrl/batches';
  static const String cropBatches = '$baseUrl/cropbatches';
  static const String seedlings = '$baseUrl/seedlings';
  static const String transplants = '$baseUrl/transplants';
  static const String attendance = '$baseUrl/attendance';
  static const String waterTemperature = '$baseUrl/water-temperature';
  
  // Default request configuration
  static const Map<String, String> defaultHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };
  
  // Timeout settings
  static const Duration connectionTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);
}
