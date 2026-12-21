/// Railway Express API Configuration
/// 
/// This file contains the base URL for the Railway-hosted Express backend
/// that replaced Firebase Cloud Functions.
class ApiConfig {
  /// Base URL for Railway Express API
  /// 
  /// NOTE: This is a placeholder. Get your actual public Railway URL from:
  /// Railway Dashboard → Your Service → Settings → Public URL
  /// It should look like: https://zealchat-production.up.railway.app
  static const String baseUrl = 'https://zealchat-production.up.railway.app';
  
  /// API version prefix
  static const String apiPrefix = '/api/v1';
  
  /// Full API base URL
  static String get apiBaseUrl => '$baseUrl$apiPrefix';
  
  /// Request timeout duration
  static const Duration requestTimeout = Duration(seconds: 30);
  
  /// Enable debug logging for API calls
  static const bool debugMode = true;
}
