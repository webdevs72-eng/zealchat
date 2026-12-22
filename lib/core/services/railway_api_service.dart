import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../config/api_config.dart';

/// Railway Express API Service
/// 
/// Handles HTTP communication with the Railway-hosted Express backend.
/// Automatically adds Firebase Auth tokens to requests.
class RailwayApiService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Call a Railway Express API endpoint (replaces Firebase Cloud Functions)
  /// 
  /// [functionName] - The function name (e.g., 'zealpoints/getBalance')
  /// [data] - Request payload
  /// 
  /// Returns the response data as a Map
  /// Throws Exception on error
  Future<Map<String, dynamic>> call(
    String functionName, {
    Map<String, dynamic>? data,
  }) async {
    try {
      // Get current user's Firebase ID token
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final token = await user.getIdToken();
      if (token == null) {
        throw Exception('Failed to get authentication token');
      }

      // Build request URL
      final url = Uri.parse('${ApiConfig.apiBaseUrl}/$functionName');

      if (ApiConfig.debugMode) {
        // ignore: avoid_print
        print('🚀 [Railway API] Calling: $functionName');
        // ignore: avoid_print
        print('📤 [Railway API] Payload: $data');
      }

      // Generate idempotency key for transaction safety
      final idempotencyKey = '${user.uid}_${DateTime.now().millisecondsSinceEpoch}_${functionName.hashCode}';

      // Make POST request
      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
              'Idempotency-Key': idempotencyKey,
            },
            body: data != null ? jsonEncode(data) : null,
          )
          .timeout(ApiConfig.requestTimeout);

      if (ApiConfig.debugMode) {
        // ignore: avoid_print
        print('📥 [Railway API] Status: ${response.statusCode}');
        // ignore: avoid_print
        print('📥 [Railway API] Response: ${response.body}');
      }

      // Parse response
      final responseData = jsonDecode(response.body) as Map<String, dynamic>;

      // Handle errors
      if (response.statusCode != 200) {
        // Error can be a string or an object { code, message }
        String errorMessage;
        String errorCode;
        
        final error = responseData['error'];
        if (error is Map<String, dynamic>) {
          // Error is an object: { error: { code: "...", message: "..." } }
          errorMessage = error['message'] as String? ?? 'Unknown error';
          errorCode = error['code'] as String? ?? 'unknown';
        } else if (error is String) {
          // Error is a string: { error: "..." }
          errorMessage = error;
          errorCode = responseData['code'] as String? ?? 'unknown';
        } else {
          // Fallback
          errorMessage = responseData['message'] as String? ?? 'Unknown error';
          errorCode = responseData['code'] as String? ?? 'unknown';
        }
        
        throw RailwayApiException(
          message: errorMessage,
          code: errorCode,
          details: responseData['details'],
          statusCode: response.statusCode,
        );
      }

      return responseData;
    } catch (e) {
      if (e is RailwayApiException) {
        rethrow;
      }
      
      // ignore: avoid_print
      print('❌ [Railway API] Error calling $functionName: $e');
      throw Exception('API call failed: $e');
    }
  }

  /// Call a Railway Express API endpoint without authentication
  /// 
  /// Used for public endpoints like webhooks
  Future<Map<String, dynamic>> callUnauthenticated(
    String functionName, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final url = Uri.parse('${ApiConfig.apiBaseUrl}/$functionName');

      if (ApiConfig.debugMode) {
        // ignore: avoid_print
        print('🚀 [Railway API] Calling (unauth): $functionName');
        // ignore: avoid_print
        print('📤 [Railway API] Payload: $data');
      }

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
            },
            body: data != null ? jsonEncode(data) : null,
          )
          .timeout(ApiConfig.requestTimeout);

      if (ApiConfig.debugMode) {
        // ignore: avoid_print
        print('📥 [Railway API] Status: ${response.statusCode}');
        // ignore: avoid_print
        print('📥 [Railway API] Response: ${response.body}');
      }

      final responseData = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode != 200) {
        // Error can be a string or an object { code, message }
        String errorMessage;
        String errorCode;
        
        final error = responseData['error'];
        if (error is Map<String, dynamic>) {
          // Error is an object: { error: { code: "...", message: "..." } }
          errorMessage = error['message'] as String? ?? 'Unknown error';
          errorCode = error['code'] as String? ?? 'unknown';
        } else if (error is String) {
          // Error is a string: { error: "..." }
          errorMessage = error;
          errorCode = responseData['code'] as String? ?? 'unknown';
        } else {
          // Fallback
          errorMessage = responseData['message'] as String? ?? 'Unknown error';
          errorCode = responseData['code'] as String? ?? 'unknown';
        }
        
        throw RailwayApiException(
          message: errorMessage,
          code: errorCode,
          details: responseData['details'],
          statusCode: response.statusCode,
        );
      }

      return responseData;
    } catch (e) {
      if (e is RailwayApiException) {
        rethrow;
      }
      
      // ignore: avoid_print
      print('❌ [Railway API] Error calling $functionName: $e');
      throw Exception('API call failed: $e');
    }
  }
}

/// Custom exception for Railway API errors
class RailwayApiException implements Exception {
  final String message;
  final String code;
  final dynamic details;
  final int statusCode;

  RailwayApiException({
    required this.message,
    required this.code,
    this.details,
    required this.statusCode,
  });

  @override
  String toString() =>
      'RailwayApiException($code): $message (HTTP $statusCode)';
}
