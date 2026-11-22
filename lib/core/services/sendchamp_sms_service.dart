import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/logger.dart';

/// SendChamp Service
/// 
/// Provides SMS and WhatsApp OTP capabilities using SendChamp API.
/// WhatsApp is preferred (faster, free), with SMS fallback.
/// 
/// API Documentation: 
/// - SMS: https://docs.sendchamp.com/docs/sms-api
/// - WhatsApp: https://sendchamp.readme.io/reference/whatsapp-number-validation
/// - OTP: https://sendchamp.readme.io/reference/send-otp-api
class SendChampSmsService {
  static const String _baseUrl = 'https://api.sendchamp.com/api/v1';
  static const String _smsEndpoint = '/sms/send';
  static const String _whatsappValidationEndpoint = '/whatsapp/validate/phone_number';
  static const String _otpSendEndpoint = '/verification/create';
  static const String _otpVerifyEndpoint = '/verification/confirm';

  /// Send SMS using SendChamp API
  /// 
  /// Parameters:
  /// - [phoneNumber]: Recipient phone number in E.164 format (e.g., +2348012345678)
  /// - [message]: SMS message content
  /// - [apiKey]: SendChamp API key from admin settings
  /// - [senderId]: Sender ID from admin settings (optional, defaults to 'SendChamp')
  /// 
  /// Returns:
  /// - `true` if SMS sent successfully
  /// - `false` if SMS failed to send
  /// 
  /// Throws:
  /// - Exception if API credentials are invalid or network error occurs
  static Future<bool> sendSMS({
    required String phoneNumber,
    required String message,
    required String apiKey,
    String? senderId,
  }) async {
    try {
      // Validate inputs
      if (apiKey.isEmpty) {
        appLogger.e('SendChamp API key is empty');
        throw Exception('SendChamp API key is required');
      }

      if (phoneNumber.isEmpty) {
        appLogger.e('Phone number is empty');
        throw Exception('Phone number is required');
      }

      if (message.isEmpty) {
        appLogger.e('SMS message is empty');
        throw Exception('SMS message is required');
      }

      // Ensure phone number is in E.164 format
      String formattedPhone = phoneNumber;
      if (!phoneNumber.startsWith('+')) {
        appLogger.w('Phone number not in E.164 format, adding + prefix');
        formattedPhone = '+$phoneNumber';
      }

      appLogger.i('Sending SMS via SendChamp to $formattedPhone');

      // Prepare request payload
      final payload = {
        'to': [formattedPhone],
        'message': message,
        'sender_name': senderId ?? 'SendChamp',
        'route': 'non_dnd', // non_dnd route for international messages
      };

      appLogger.d('SendChamp payload: ${jsonEncode(payload)}');

      // Make API request
      final response = await http.post(
        Uri.parse('$_baseUrl$_smsEndpoint'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('SendChamp API request timeout');
        },
      );

      appLogger.d('SendChamp response status: ${response.statusCode}');
      appLogger.d('SendChamp response body: ${response.body}');

      // Check response status
      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        
        // Check if SMS was sent successfully
        if (responseData['status'] == 'success' || 
            responseData['code'] == 200 ||
            responseData['code'] == 201) {
          appLogger.i('✅ SMS sent successfully via SendChamp');
          return true;
        } else {
          appLogger.e('SendChamp API returned error: ${responseData['message'] ?? 'Unknown error'}');
          return false;
        }
      } else if (response.statusCode == 401) {
        appLogger.e('SendChamp authentication failed - invalid API key');
        throw Exception('SendChamp authentication failed - invalid API key');
      } else if (response.statusCode == 400) {
        final errorData = jsonDecode(response.body);
        appLogger.e('SendChamp bad request: ${errorData['message'] ?? 'Invalid request'}');
        throw Exception('SendChamp bad request: ${errorData['message'] ?? 'Invalid request'}');
      } else {
        appLogger.e('SendChamp API error: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e, stackTrace) {
      appLogger.e('SendChamp SMS service error', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Check if phone number has WhatsApp
  /// 
  /// Validates if a phone number is registered on WhatsApp
  /// 
  /// Parameters:
  /// - [phoneNumber]: Phone number in E.164 format (e.g., +2348012345678)
  /// - [apiKey]: SendChamp API key
  /// 
  /// Returns:
  /// - `true` if number has WhatsApp
  /// - `false` if number doesn't have WhatsApp or check failed
  static Future<bool> hasWhatsApp({
    required String phoneNumber,
    required String apiKey,
  }) async {
    try {
      if (apiKey.isEmpty || phoneNumber.isEmpty) {
        return false;
      }

      // Ensure phone number is in E.164 format
      String formattedPhone = phoneNumber;
      if (!phoneNumber.startsWith('+')) {
        formattedPhone = '+$phoneNumber';
      }

      appLogger.i('Checking WhatsApp availability for $formattedPhone');

      final response = await http.post(
        Uri.parse('$_baseUrl$_whatsappValidationEndpoint'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'phone_number': formattedPhone,
        }),
      ).timeout(const Duration(seconds: 10));

      appLogger.d('WhatsApp validation response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final isValid = data['data']?['is_valid'] == true || 
                       data['is_valid'] == true ||
                       data['status'] == 'success';
        
        if (isValid) {
          appLogger.i('✅ Phone number has WhatsApp');
        } else {
          appLogger.i('❌ Phone number does not have WhatsApp');
        }
        
        return isValid;
      }

      return false;
    } catch (e) {
      appLogger.w('WhatsApp validation check failed: $e');
      return false;
    }
  }

  /// Send OTP using SendChamp API (WhatsApp or SMS)
  /// 
  /// This uses SendChamp's unified OTP endpoint which automatically
  /// chooses the best channel (WhatsApp if available, SMS otherwise)
  /// 
  /// Parameters:
  /// - [phoneNumber]: Recipient phone number in E.164 format
  /// - [apiKey]: SendChamp API key from admin settings
  /// - [channel]: Preferred channel - 'whatsapp', 'sms', or 'auto'
  /// - [tokenLength]: OTP length (default: 6)
  /// 
  /// Returns map with:
  /// - success: bool
  /// - channel: actual channel used ('whatsapp' or 'sms')
  /// - reference: verification reference ID (for verification)
  static Future<Map<String, dynamic>> sendOTPViaSendChamp({
    required String phoneNumber,
    required String apiKey,
    String channel = 'auto', // auto, whatsapp, or sms
    int tokenLength = 6,
  }) async {
    try {
      if (apiKey.isEmpty) {
        throw Exception('SendChamp API key is required');
      }

      if (phoneNumber.isEmpty) {
        throw Exception('Phone number is required');
      }

      // Ensure phone number is in E.164 format
      String formattedPhone = phoneNumber;
      if (!phoneNumber.startsWith('+')) {
        formattedPhone = '+$phoneNumber';
      }

      // If auto mode, check for WhatsApp first
      String selectedChannel = channel;
      if (channel == 'auto') {
        final hasWA = await hasWhatsApp(
          phoneNumber: formattedPhone,
          apiKey: apiKey,
        );
        selectedChannel = hasWA ? 'whatsapp' : 'sms';
      }

      appLogger.i('Sending OTP via $selectedChannel to $formattedPhone');

      final payload = {
        'channel': selectedChannel,
        'sender': 'ZealChat',
        'token_type': 'numeric',
        'token_length': tokenLength,
        'expiration_time': 5, // 5 minutes
        'customer_email_address': '${formattedPhone.replaceAll('+', '')}@zealchat.app',
        'customer_mobile_number': formattedPhone,
        'meta_data': {
          'app': 'ZealChat',
          'purpose': 'verification',
        },
      };

      appLogger.d('SendChamp OTP payload: ${jsonEncode(payload)}');

      final response = await http.post(
        Uri.parse('$_baseUrl$_otpSendEndpoint'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 30));

      appLogger.d('SendChamp OTP response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        
        if (responseData['status'] == 'success' || responseData['code'] == 200) {
          final reference = responseData['data']?['reference'] ?? 
                          responseData['data']?['id'] ??
                          responseData['reference'];
          
          appLogger.i('✅ OTP sent successfully via $selectedChannel');
          
          return {
            'success': true,
            'channel': selectedChannel,
            'reference': reference,
          };
        }
      }

      throw Exception('Failed to send OTP: ${response.body}');
    } catch (e, stackTrace) {
      appLogger.e('SendChamp OTP send error', error: e, stackTrace: stackTrace);
      return {
        'success': false,
        'channel': channel,
        'error': e.toString(),
      };
    }
  }

  /// Verify OTP using SendChamp API
  /// 
  /// Verifies an OTP code against SendChamp's verification system
  /// 
  /// Parameters:
  /// - [reference]: Verification reference ID from sendOTPViaSendChamp
  /// - [otp]: The OTP code to verify
  /// - [apiKey]: SendChamp API key
  /// 
  /// Returns:
  /// - `true` if OTP is valid
  /// - `false` if OTP is invalid
  static Future<bool> verifyOTPViaSendChamp({
    required String reference,
    required String otp,
    required String apiKey,
  }) async {
    try {
      if (apiKey.isEmpty || reference.isEmpty || otp.isEmpty) {
        return false;
      }

      appLogger.i('Verifying OTP with reference: $reference');

      final payload = {
        'verification_reference': reference,
        'verification_code': otp,
      };

      final response = await http.post(
        Uri.parse('$_baseUrl$_otpVerifyEndpoint'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 15));

      appLogger.d('SendChamp verify response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final isValid = data['status'] == 'success' || data['code'] == 200;
        
        if (isValid) {
          appLogger.i('✅ OTP verified successfully');
        } else {
          appLogger.w('❌ OTP verification failed');
        }
        
        return isValid;
      }

      return false;
    } catch (e) {
      appLogger.e('OTP verification error', error: e);
      return false;
    }
  }

  /// Send OTP SMS using SendChamp (Legacy method - kept for backward compatibility)
  /// 
  /// Convenience method for sending OTP verification codes via SMS
  /// 
  /// Parameters:
  /// - [phoneNumber]: Recipient phone number in E.164 format
  /// - [otp]: 6-digit OTP code
  /// - [apiKey]: SendChamp API key from admin settings
  /// - [senderId]: Sender ID from admin settings
  /// 
  /// Returns:
  /// - `true` if OTP SMS sent successfully
  /// - `false` if OTP SMS failed to send
  static Future<bool> sendOTP({
    required String phoneNumber,
    required String otp,
    required String apiKey,
    String? senderId,
  }) async {
    final message = 'Your ZealChat verification code is: $otp\n\nThis code will expire in 5 minutes.\n\nDo not share this code with anyone.';
    
    return await sendSMS(
      phoneNumber: phoneNumber,
      message: message,
      apiKey: apiKey,
      senderId: senderId,
    );
  }

  /// Verify SendChamp credentials
  /// 
  /// Tests if the provided API key is valid by checking account balance
  /// 
  /// Parameters:
  /// - [apiKey]: SendChamp API key to verify
  /// 
  /// Returns:
  /// - `true` if credentials are valid
  /// - `false` if credentials are invalid
  static Future<bool> verifyCredentials(String apiKey) async {
    try {
      if (apiKey.isEmpty) {
        return false;
      }

      // Use wallet balance endpoint to verify credentials
      final response = await http.get(
        Uri.parse('$_baseUrl/wallet/balance'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        appLogger.i('✅ SendChamp credentials verified successfully');
        return true;
      } else if (response.statusCode == 401) {
        appLogger.e('❌ SendChamp credentials invalid');
        return false;
      } else {
        appLogger.w('⚠️ SendChamp credentials verification uncertain: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      appLogger.e('SendChamp credentials verification failed', error: e);
      return false;
    }
  }
}
