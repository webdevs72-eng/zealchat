import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

/// Test script for SendChamp OTP integration
/// Tests WhatsApp validation, OTP sending, and verification

const String apiKey = 'sendchamp_live_\$2a\$10\$0.D0oJ52K1uSimU49aASr.0aB3zMK1LgXJRJYUQf9xp4dQmXoN.rW';
const String phoneNumber = '+2349037631196'; // Nigeria number format
const String senderId = 'SC-OTP';
const String baseUrl = 'https://api.sendchamp.com/api/v1';

void main() async {
  print('═══════════════════════════════════════════════════════════');
  print('SendChamp OTP Integration Test');
  print('═══════════════════════════════════════════════════════════\n');

  print('Configuration:');
  print('Phone: $phoneNumber');
  print('Sender ID: $senderId');
  print('API Key: ${apiKey.substring(0, 30)}...\n');

  // Step 1: Check WhatsApp availability
  print('📱 STEP 1: Checking WhatsApp availability...');
  final hasWhatsApp = await checkWhatsAppAvailability();
  print('');

  // Step 2: Send OTP
  print('📤 STEP 2: Sending OTP...');
  String? verificationRef;
  String? selectedChannel;
  if (hasWhatsApp) {
    print('✅ WhatsApp available - sending via WhatsApp\n');
    final result = await sendOTPViaWhatsApp();
    verificationRef = result['reference'];
    selectedChannel = 'whatsapp';
  } else {
    print('❌ WhatsApp not available - falling back to SMS\n');
    final result = await sendOTPViaSMS();
    verificationRef = result['reference'];
    selectedChannel = 'sms';
  }

  if (verificationRef == null) {
    print('❌ Failed to send OTP\n');
    return;
  }

  print('✅ OTP sent successfully via $selectedChannel');
  print('Verification Reference: $verificationRef\n');

  // Step 3: Wait for user to enter code
  print('═══════════════════════════════════════════════════════════');
  print('📥 STEP 3: Enter the OTP code you received');
  print('═══════════════════════════════════════════════════════════');
  print('\n⏳ Waiting for OTP code...\n');
  stdout.write('Enter the 6-digit code: ');

  // Read from stdin
  final otpCode = stdin.readLineSync() ?? '';

  if (otpCode.isEmpty || otpCode.length != 6) {
    print('❌ Invalid OTP code format (must be 6 digits)\n');
    return;
  }

  // Step 4: Verify OTP
  print('\n🔐 STEP 4: Verifying OTP code...\n');
  final isValid = await verifyOTP(verificationRef, otpCode);

  if (isValid) {
    print('═══════════════════════════════════════════════════════════');
    print('✅ SUCCESS! OTP verified successfully');
    print('═══════════════════════════════════════════════════════════');
    print('Phone: $phoneNumber');
    print('Channel: $selectedChannel');
    print('OTP Code: $otpCode');
    print('Reference: $verificationRef\n');
  } else {
    print('═══════════════════════════════════════════════════════════');
    print('❌ FAILED! OTP verification unsuccessful');
    print('═══════════════════════════════════════════════════════════\n');
  }
}

/// Check if phone number has WhatsApp
Future<bool> checkWhatsAppAvailability() async {
  try {
    final url = '$baseUrl/whatsapp/validate/phone_number';
    print('Calling: $url');
    
    final response = await http.post(
      Uri.parse(url),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'phone_number': phoneNumber,
      }),
    );

    print('Response Status: ${response.statusCode}');
    print('Response Body: ${response.body}\n');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      print('Parsed Response: $data\n');

      final isValid = data['data']?['is_valid'] == true || 
                     data['is_valid'] == true ||
                     data['status'] == 'success';
      
      if (isValid) {
        print('✅ Phone number has WhatsApp\n');
      } else {
        print('❌ Phone number does not have WhatsApp\n');
      }
      
      return isValid;
    }

    print('❌ WhatsApp check failed (Status: ${response.statusCode})\n');
    return false;
  } catch (e) {
    print('❌ Error checking WhatsApp: $e\n');
    return false;
  }
}

/// Send OTP via WhatsApp
Future<Map<String, dynamic>> sendOTPViaWhatsApp() async {
  return sendOTPWithChannel('whatsapp');
}

/// Send OTP via SMS
Future<Map<String, dynamic>> sendOTPViaSMS() async {
  return sendOTPWithChannel('sms');
}

/// Send OTP with specified channel
Future<Map<String, dynamic>> sendOTPWithChannel(String channel) async {
  try {
    final payload = {
      'channel': channel,
      'sender': senderId,
      'token_type': 'numeric',
      'token_length': 6,
      'expiration_time': 5,
      'customer_email_address': '9037631196@zealchat.app',
      'customer_mobile_number': phoneNumber,
      'meta_data': {
        'app': 'ZealChat',
        'purpose': 'verification',
        'test': 'true',
      },
    };

    final url = '$baseUrl/verification/create';
    print('Calling: $url');
    print('Payload: ${jsonEncode(payload)}\n');

    final response = await http.post(
      Uri.parse(url),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(payload),
    );

    print('Response Status: ${response.statusCode}');
    print('Response Body: ${response.body}\n');

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      print('Parsed Response: $data\n');

      if (data['status'] == 'success' || data['code'] == 200) {
        final reference = data['data']?['reference'] ?? 
                         data['data']?['id'] ??
                         data['reference'];
        
        return {
          'success': true,
          'channel': channel,
          'reference': reference,
        };
      }
    }

    return {'success': false, 'error': response.body};
  } catch (e) {
    print('❌ Error sending OTP: $e\n');
    return {'success': false, 'error': e.toString()};
  }
}

/// Verify OTP code
Future<bool> verifyOTP(String reference, String otpCode) async {
  try {
    final payload = {
      'verification_reference': reference,
      'verification_code': otpCode,
    };

    final url = '$baseUrl/verification/confirm';
    print('Calling: $url');
    print('Payload: ${jsonEncode(payload)}\n');

    final response = await http.post(
      Uri.parse(url),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(payload),
    );

    print('Response Status: ${response.statusCode}');
    print('Response Body: ${response.body}\n');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      print('Parsed Response: $data\n');

      return data['status'] == 'success' || data['code'] == 200;
    }

    return false;
  } catch (e) {
    print('❌ Error verifying OTP: $e\n');
    return false;
  }
}
