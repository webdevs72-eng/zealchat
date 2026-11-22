import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/services/phone_auth_service.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/phone_utils.dart';
import '../../admin/providers/admin_providers.dart';

/// Phone Registration Screen
/// 
/// Allows users to register/sign in using phone number with OTP verification.
/// Supports dual SMS providers (Firebase primary, SendChamp fallback).
class PhoneRegistrationScreen extends ConsumerStatefulWidget {
  const PhoneRegistrationScreen({super.key});

  @override
  ConsumerState<PhoneRegistrationScreen> createState() =>
      _PhoneRegistrationScreenState();
}

class _PhoneRegistrationScreenState
    extends ConsumerState<PhoneRegistrationScreen> {
  // Controllers
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();

  // Services
  late final PhoneAuthService _phoneAuthService;

  // State
  bool _isLoading = false;
  bool _otpSent = false;
  String? _verificationId;
  String? _phoneNumber;
  String? _errorMessage;
  String? _otpChannel; // 'whatsapp' or 'sms'
  int _resendCountdown = 0;

  // Mode: 'signin' or 'signup'
  String _mode = 'signin';

  // Channel preference
  String _selectedChannel = 'auto'; // 'auto', 'whatsapp', or 'sms'

  @override
  void initState() {
    super.initState();
    _phoneAuthService = PhoneAuthService();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _usernameController.dispose();
    _fullNameController.dispose();
    super.dispose();
  }

  // Send OTP
  Future<void> _sendOTP() async {
    if (_phoneNumber == null || _phoneNumber!.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a valid phone number';
      });
      return;
    }

    // Normalize phone number to handle all formats (0903..., 903..., 234903..., +234903...)
    final normalized = PhoneUtils.normalize(_phoneNumber!);
    final e164Format = PhoneUtils.toE164(normalized, defaultCountryCode: '234');
    
    // Validate the normalized number
    if (!PhoneUtils.isValid(normalized, defaultCountryCode: '234')) {
      setState(() {
        _errorMessage = 'Invalid phone number format';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Get admin settings for SendChamp credentials
      final adminSettings = await ref.read(adminSettingsProvider.future);

      // Send OTP using normalized phone number
      final result = await _phoneAuthService.sendOTP(
        phoneNumber: e164Format,  // Use E.164 format
        sendchampApiKey: adminSettings.sendchampApiKey,
        sendchampSenderId: adminSettings.sendchampSenderId,
        channel: _selectedChannel,
        onCodeSent: (verificationId, channel) {
          appLogger.i('OTP sent successfully via $channel');
        },
        onError: (error) {
          appLogger.e('OTP sending failed: $error');
        },
      );

      if (result != null && result['success'] == true) {
        setState(() {
          _otpSent = true;
          _verificationId = result['verificationId'];
          _otpChannel = result['channel'];
          _resendCountdown = 60;
        });

        // Start countdown timer
        _startResendCountdown();

        if (mounted) {
          final channelName = _otpChannel == 'whatsapp' ? 'WhatsApp' : 'SMS';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ OTP sent successfully via $channelName! Check your phone.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        setState(() {
          _errorMessage = result?['error'] ?? 'Failed to send OTP. Please try again.';
        });
      }
    } catch (e) {
      appLogger.e('Send OTP error', error: e);
      setState(() {
        _errorMessage = 'Error: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Verify OTP
  Future<void> _verifyOTP() async {
    if (_otpController.text.length != 6) {
      setState(() {
        _errorMessage = 'Please enter the 6-digit OTP';
      });
      return;
    }

    if (_verificationId == null) {
      setState(() {
        _errorMessage = 'Verification session expired. Please resend OTP.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Get admin settings for verification
      final adminSettings = await ref.read(adminSettingsProvider.future);

      if (_mode == 'signin') {
        // Sign in with existing account
        final userCredential = await _phoneAuthService.signInWithPhone(
          verificationId: _verificationId!,
          otp: _otpController.text,
          sendchampApiKey: adminSettings.sendchampApiKey,
        );

        if (userCredential == null) {
          // New user - redirect to sign up
          setState(() {
            _errorMessage = 'No account found. Please sign up first.';
            _mode = 'signup';
            _otpSent = false;
            _otpController.clear();
          });
          return;
        }

        if (mounted) {
          // Check if this is a new user by checking KYC status
          final userId = userCredential.user?.uid;
          if (userId != null) {
            final userDoc = await FirebaseFirestore.instance
                .collection('users')
                .doc(userId)
                .get();
            
            final isNewUser = !userDoc.exists || 
                userDoc.data()?['kyc_step_1_completed'] != true;
            
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('✅ Signed in successfully!'),
                backgroundColor: Colors.green,
              ),
            );
            
            // Navigate to onboarding for new users, home for existing users
            if (isNewUser) {
              Navigator.of(context).pushReplacementNamed('/onboarding');
            } else {
              Navigator.of(context).pushReplacementNamed('/home');
            }
          }
        }
      } else {
        // Sign up - need username and full name
        if (_usernameController.text.isEmpty ||
            _fullNameController.text.isEmpty) {
          setState(() {
            _errorMessage = 'Please provide username and full name';
            _isLoading = false;
          });
          return;
        }

        // Register new user with phone number
        final userCredential = await _phoneAuthService.registerWithPhone(
          verificationId: _verificationId!,
          otp: _otpController.text,
          username: _usernameController.text.trim(),
          fullName: _fullNameController.text.trim(),
          sendchampApiKey: adminSettings.sendchampApiKey,
        );

        if (userCredential != null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Account created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          
          // Navigate to onboarding for new users
          Navigator.of(context).pushReplacementNamed('/onboarding');
        }
      }
    } catch (e) {
      appLogger.e('Verify OTP error', error: e);
      setState(() {
        _errorMessage = e.toString().contains('Invalid OTP')
            ? 'Invalid OTP. Please try again.'
            : 'Verification failed. Please try again.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Start resend countdown
  void _startResendCountdown() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted && _resendCountdown > 0) {
        setState(() {
          _resendCountdown--;
        });
        return true;
      }
      return false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_otpSent ? 'Verify OTP' : 'Phone Authentication'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              const SizedBox(height: 20),
              Icon(
                _otpSent ? Icons.lock_outline : Icons.phone_android,
                size: 80,
                color: Theme.of(context).primaryColor,
              ),
              const SizedBox(height: 24),
              Text(
                _otpSent ? 'Enter Verification Code' : 'Enter Your Phone Number',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                _otpSent
                    ? 'We sent a 6-digit code to $_phoneNumber${_otpChannel != null ? ' via ${_otpChannel == "whatsapp" ? "WhatsApp" : "SMS"}' : ''}'
                    : 'We\'ll send you a verification code via WhatsApp or SMS',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),

              // Error message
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

              // Content based on state
              if (!_otpSent) ...[
                // Mode toggle (Sign In / Sign Up)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _mode = 'signin';
                        });
                      },
                      child: Text(
                        'Sign In',
                        style: TextStyle(
                          fontWeight: _mode == 'signin'
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const Text(' | '),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _mode = 'signup';
                        });
                      },
                      child: Text(
                        'Sign Up',
                        style: TextStyle(
                          fontWeight: _mode == 'signup'
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Sign up additional fields
                if (_mode == 'signup') ...[
                  TextField(
                    controller: _usernameController,
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _fullNameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Phone number input
                IntlPhoneField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    border: OutlineInputBorder(),
                  ),
                  initialCountryCode: 'NG', // Default to Nigeria
                  onChanged: (phone) {
                    setState(() {
                      _phoneNumber = phone.completeNumber;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Channel selection
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Send OTP via:',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[700],
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedChannel = 'auto';
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                                decoration: BoxDecoration(
                                  color: _selectedChannel == 'auto' ? Colors.blue[50] : Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _selectedChannel == 'auto' ? Colors.blue : Colors.grey[300]!,
                                    width: _selectedChannel == 'auto' ? 2 : 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.auto_awesome,
                                      color: _selectedChannel == 'auto' ? Colors.blue : Colors.grey,
                                      size: 24,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Auto',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: _selectedChannel == 'auto' ? FontWeight.bold : FontWeight.normal,
                                        color: _selectedChannel == 'auto' ? Colors.blue : Colors.grey[700],
                                      ),
                                    ),
                                    Text(
                                      'Fastest',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedChannel = 'whatsapp';
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                                decoration: BoxDecoration(
                                  color: _selectedChannel == 'whatsapp' ? Colors.green[50] : Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _selectedChannel == 'whatsapp' ? Colors.green : Colors.grey[300]!,
                                    width: _selectedChannel == 'whatsapp' ? 2 : 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.chat,
                                      color: _selectedChannel == 'whatsapp' ? Colors.green : Colors.grey,
                                      size: 24,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'WhatsApp',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: _selectedChannel == 'whatsapp' ? FontWeight.bold : FontWeight.normal,
                                        color: _selectedChannel == 'whatsapp' ? Colors.green : Colors.grey[700],
                                      ),
                                    ),
                                    Text(
                                      'Instant',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedChannel = 'sms';
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                                decoration: BoxDecoration(
                                  color: _selectedChannel == 'sms' ? Colors.orange[50] : Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _selectedChannel == 'sms' ? Colors.orange : Colors.grey[300]!,
                                    width: _selectedChannel == 'sms' ? 2 : 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.sms,
                                      color: _selectedChannel == 'sms' ? Colors.orange : Colors.grey,
                                      size: 24,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'SMS',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: _selectedChannel == 'sms' ? FontWeight.bold : FontWeight.normal,
                                        color: _selectedChannel == 'sms' ? Colors.orange : Colors.grey[700],
                                      ),
                                    ),
                                    Text(
                                      'Reliable',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Send OTP button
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
                      : const Text(
                          'Send OTP',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
              ] else ...[
                // OTP input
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
                  animationDuration: const Duration(milliseconds: 300),
                  backgroundColor: Colors.transparent,
                  enableActiveFill: true,
                  onChanged: (value) {
                    setState(() {
                      _errorMessage = null;
                    });
                  },
                  onCompleted: (value) {
                    // Auto-verify when complete
                    _verifyOTP();
                  },
                ),
                const SizedBox(height: 24),

                // Verify button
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
                      : const Text(
                          'Verify OTP',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
                const SizedBox(height: 16),

                // Resend OTP
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Didn\'t receive code? '),
                    TextButton(
                      onPressed: _resendCountdown == 0 && !_isLoading
                          ? () {
                              _sendOTP();
                            }
                          : null,
                      child: Text(
                        _resendCountdown > 0
                            ? 'Resend in ${_resendCountdown}s'
                            : 'Resend OTP',
                      ),
                    ),
                  ],
                ),

                // Change phone number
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
