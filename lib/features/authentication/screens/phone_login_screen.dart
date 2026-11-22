import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import '../../../core/services/phone_auth_service.dart';
import '../../../core/utils/logger.dart';
import '../../admin/providers/admin_providers.dart';

/// Phone Login Screen
/// 
/// Simplified phone authentication for existing users.
/// Shows phone input -> OTP verification -> Login
class PhoneLoginScreen extends ConsumerStatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  ConsumerState<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends ConsumerState<PhoneLoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  late final PhoneAuthService _phoneAuthService;

  bool _isLoading = false;
  bool _otpSent = false;
  String? _verificationId;
  String? _phoneNumber;
  String? _errorMessage;
  int _resendCountdown = 0;

  @override
  void initState() {
    super.initState();
    _phoneAuthService = PhoneAuthService();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendOTP() async {
    if (_phoneNumber == null || _phoneNumber!.isEmpty) {
      setState(() => _errorMessage = 'Please enter a valid phone number');
      return;
    }

    // Validate phone number format and length
    final phoneDigits = _phoneNumber!.replaceAll('+', '');
    
    // For Nigerian numbers: must be exactly 13 digits (234 + 10 digits)
    if (phoneDigits.startsWith('234')) {
      if (phoneDigits.length != 13) {
        setState(() => _errorMessage = 'Invalid phone number. Nigerian numbers must be 11 digits (e.g., 08012345678)');
        return;
      }
    } else if (phoneDigits.length < 10 || phoneDigits.length > 15) {
      setState(() => _errorMessage = 'Invalid phone number length');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final adminSettings = await ref.read(adminSettingsProvider.future);

      final result = await _phoneAuthService.sendOTP(
        phoneNumber: _phoneNumber!,
        sendchampApiKey: adminSettings.sendchampApiKey,
        sendchampSenderId: adminSettings.sendchampSenderId,
        onCodeSent: (verificationId, channel) => appLogger.i('OTP sent via $channel'),
        onError: (error) => appLogger.e('OTP failed: $error'),
      );

      if (result != null && result['success'] == true) {
        setState(() {
          _otpSent = true;
          _verificationId = result['verificationId'];
          _resendCountdown = 60;
        });
        _startResendCountdown();

        if (mounted) {
          final channel = result['channel'] == 'whatsapp' ? 'WhatsApp' : 'SMS';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ OTP sent via $channel'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        setState(() => _errorMessage = result?['error'] ?? 'Failed to send OTP. Please try again.');
      }
    } catch (e) {
      appLogger.e('Send OTP error', error: e);
      setState(() => _errorMessage = 'Error: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOTP() async {
    if (_otpController.text.length != 6) {
      setState(() => _errorMessage = 'Please enter the 6-digit OTP');
      return;
    }

    if (_verificationId == null) {
      setState(
          () => _errorMessage = 'Session expired. Please resend OTP.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final adminSettings = await ref.read(adminSettingsProvider.future);
      
      final userCredential = await _phoneAuthService.signInWithPhone(
        verificationId: _verificationId!,
        otp: _otpController.text,
        sendchampApiKey: adminSettings.sendchampApiKey,
      );

      if (userCredential != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Signed in successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pushReplacementNamed('/home');
      }
    } catch (e) {
      appLogger.e('Verify OTP error', error: e);
      setState(() => _errorMessage = 'Invalid OTP. Please try again.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _startResendCountdown() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted && _resendCountdown > 0) {
        setState(() => _resendCountdown--);
        return true;
      }
      return false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_otpSent ? 'Verify OTP' : 'Phone Login'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              Icon(
                _otpSent ? Icons.lock_outline : Icons.phone_android,
                size: 80,
                color: Theme.of(context).primaryColor,
              ),
              const SizedBox(height: 24),
              Text(
                _otpSent ? 'Enter Verification Code' : 'Sign In with Phone',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                _otpSent
                    ? 'Code sent to $_phoneNumber'
                    : 'Enter your phone number to receive OTP',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),

              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red[300]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red[700]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(color: Colors.red[700]),
                        ),
                      ),
                    ],
                  ),
                ),

              if (!_otpSent) ...[
                IntlPhoneField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    border: OutlineInputBorder(),
                  ),
                  initialCountryCode: 'NG',
                  onChanged: (phone) {
                    setState(() => _phoneNumber = phone.completeNumber);
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isLoading ? null : _sendOTP,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Send OTP', style: TextStyle(fontSize: 16)),
                ),
              ] else ...[
                PinCodeTextField(
                  appContext: context,
                  length: 6,
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  animationType: AnimationType.fade,
                  pinTheme: PinTheme(
                    shape: PinCodeFieldShape.box,
                    borderRadius: BorderRadius.circular(8),
                    fieldHeight: 50,
                    fieldWidth: 45,
                    activeFillColor: Colors.white,
                    selectedFillColor: Colors.white,
                    inactiveFillColor: Colors.grey[100],
                    activeColor: Theme.of(context).primaryColor,
                    selectedColor: Theme.of(context).primaryColor,
                    inactiveColor: Colors.grey[400],
                  ),
                  backgroundColor: Colors.transparent,
                  enableActiveFill: true,
                  onChanged: (_) => setState(() => _errorMessage = null),
                  onCompleted: (_) => _verifyOTP(),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isLoading ? null : _verifyOTP,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Verify', style: TextStyle(fontSize: 16)),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Didn\'t receive code? '),
                    TextButton(
                      onPressed:
                          _resendCountdown == 0 && !_isLoading ? _sendOTP : null,
                      child: Text(
                        _resendCountdown > 0
                            ? 'Resend in ${_resendCountdown}s'
                            : 'Resend',
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _otpSent = false;
                      _verificationId = null;
                      _otpController.clear();
                      _errorMessage = null;
                    });
                  },
                  child: const Text('Change phone number'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
