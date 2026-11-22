import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io';
import '../../../core/services/auth_persistence_service.dart';
import '../../../core/utils/logger.dart';

/// Auth Debug Panel
/// 
/// Provides detailed diagnostics about auth persistence issues
/// Shows device info, Firebase Auth state, local persistence state, and full logs
class AuthDebugPanel extends StatefulWidget {
  const AuthDebugPanel({super.key});

  @override
  State<AuthDebugPanel> createState() => _AuthDebugPanelState();
}

class _AuthDebugPanelState extends State<AuthDebugPanel> {
  String _debugLog = 'Loading diagnostics...';
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _generateDebugLog();
  }

  Future<void> _generateDebugLog() async {
    final buffer = StringBuffer();
    
    buffer.writeln('═══════════════════════════════════════════════');
    buffer.writeln('🔍 AUTH PERSISTENCE DEBUG REPORT');
    buffer.writeln('═══════════════════════════════════════════════');
    buffer.writeln('Generated: ${DateTime.now().toIso8601String()}');
    buffer.writeln('');
    
    // 1. Device Information
    buffer.writeln('📱 DEVICE INFORMATION:');
    buffer.writeln('─────────────────────────────────────────────');
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        buffer.writeln('Platform: Android');
        buffer.writeln('Manufacturer: ${androidInfo.manufacturer}');
        buffer.writeln('Model: ${androidInfo.model}');
        buffer.writeln('Device: ${androidInfo.device}');
        buffer.writeln('Brand: ${androidInfo.brand}');
        buffer.writeln('Android Version: ${androidInfo.version.release}');
        buffer.writeln('SDK Version: ${androidInfo.version.sdkInt}');
        buffer.writeln('Build ID: ${androidInfo.id}');
        buffer.writeln('Is Physical Device: ${androidInfo.isPhysicalDevice}');
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        buffer.writeln('Platform: iOS');
        buffer.writeln('Model: ${iosInfo.model}');
        buffer.writeln('System Name: ${iosInfo.systemName}');
        buffer.writeln('System Version: ${iosInfo.systemVersion}');
        buffer.writeln('Is Physical Device: ${iosInfo.isPhysicalDevice}');
      }
    } catch (e) {
      buffer.writeln('Error getting device info: $e');
    }
    buffer.writeln('');
    
    // 2. Firebase Auth State
    buffer.writeln('🔐 FIREBASE AUTH STATE:');
    buffer.writeln('─────────────────────────────────────────────');
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        buffer.writeln('Status: ✅ LOGGED IN');
        buffer.writeln('User ID: ${user.uid}');
        buffer.writeln('Email: ${user.email ?? "N/A"}');
        buffer.writeln('Phone: ${user.phoneNumber ?? "N/A"}');
        buffer.writeln('Email Verified: ${user.emailVerified}');
        buffer.writeln('Created: ${user.metadata.creationTime?.toIso8601String() ?? "N/A"}');
        buffer.writeln('Last Sign In: ${user.metadata.lastSignInTime?.toIso8601String() ?? "N/A"}');
        
        // Try to get fresh token
        try {
          final token = await user.getIdToken(false);
          buffer.writeln('Token: ${token != null ? "Present (${token.length} chars)" : "NULL"}');
          
          // Try to refresh token
          final refreshedToken = await user.getIdToken(true);
          buffer.writeln('Token Refresh: ${refreshedToken != null ? "✅ Success" : "❌ Failed"}');
        } catch (e) {
          buffer.writeln('Token Error: ❌ $e');
        }
      } else {
        buffer.writeln('Status: ❌ LOGGED OUT');
        buffer.writeln('User: NULL');
      }
    } catch (e) {
      buffer.writeln('Error: $e');
    }
    buffer.writeln('');
    
    // 3. Local Persistence State
    buffer.writeln('💾 LOCAL PERSISTENCE STATE:');
    buffer.writeln('─────────────────────────────────────────────');
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final lastUserId = prefs.getString('last_authenticated_user_id');
      final lastAuthTime = prefs.getInt('last_auth_timestamp');
      final authMethod = prefs.getString('auth_method');
      
      buffer.writeln('Last User ID: ${lastUserId ?? "NULL"}');
      
      if (lastAuthTime != null) {
        final lastAuth = DateTime.fromMillisecondsSinceEpoch(lastAuthTime);
        final duration = DateTime.now().difference(lastAuth);
        buffer.writeln('Last Auth Time: ${lastAuth.toIso8601String()}');
        buffer.writeln('Time Since Auth: ${duration.inMinutes} minutes (${duration.inHours} hours)');
      } else {
        buffer.writeln('Last Auth Time: NULL');
      }
      
      buffer.writeln('Auth Method: ${authMethod ?? "NULL"}');
      
      // Check if states match
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null && lastUserId != null) {
        if (currentUser.uid == lastUserId) {
          buffer.writeln('State Match: ✅ Firebase and Local match');
        } else {
          buffer.writeln('State Match: ⚠️ MISMATCH!');
          buffer.writeln('  Firebase User: ${currentUser.uid}');
          buffer.writeln('  Local User: $lastUserId');
        }
      } else if (currentUser == null && lastUserId != null) {
        buffer.writeln('State Match: ❌ Firebase NULL but Local has data');
        buffer.writeln('  → AUTH PERSISTENCE FAILURE DETECTED!');
      } else if (currentUser != null && lastUserId == null) {
        buffer.writeln('State Match: ⚠️ Firebase has user but Local is NULL');
        buffer.writeln('  → Local state not saved after login');
      } else {
        buffer.writeln('State Match: Both NULL (logged out)');
      }
    } catch (e) {
      buffer.writeln('Error: $e');
    }
    buffer.writeln('');
    
    // 4. SharedPreferences Storage Check
    buffer.writeln('🗄️ SHAREDPREFERENCES STORAGE:');
    buffer.writeln('─────────────────────────────────────────────');
    try {
      final prefs = await SharedPreferences.getInstance();
      final allKeys = prefs.getKeys();
      buffer.writeln('Total Keys Stored: ${allKeys.length}');
      
      // Check for Firebase-related keys
      final firebaseKeys = allKeys.where((k) => 
        k.contains('firebase') || 
        k.contains('auth') || 
        k.contains('user')
      ).toList();
      
      buffer.writeln('Auth-Related Keys: ${firebaseKeys.length}');
      if (firebaseKeys.isNotEmpty) {
        for (var key in firebaseKeys.take(10)) {
          final value = prefs.get(key);
          final valueStr = value.toString();
          buffer.writeln('  $key: ${valueStr.length > 50 ? "${valueStr.substring(0, 50)}..." : valueStr}');
        }
      }
    } catch (e) {
      buffer.writeln('Error: $e');
    }
    buffer.writeln('');
    
    // 5. Persistence Service State
    buffer.writeln('🔧 AUTH PERSISTENCE SERVICE:');
    buffer.writeln('─────────────────────────────────────────────');
    try {
      final hasRecent = await AuthPersistenceService.hasRecentAuthSession();
      final lastUserId = await AuthPersistenceService.getLastUserId();
      final verified = await AuthPersistenceService.verifyAuthState();
      
      buffer.writeln('Has Recent Session: ${hasRecent ? "✅ Yes" : "❌ No"}');
      buffer.writeln('Last User ID: ${lastUserId ?? "NULL"}');
      buffer.writeln('State Verified: ${verified ? "✅ Yes" : "❌ No"}');
    } catch (e) {
      buffer.writeln('Error: $e');
    }
    buffer.writeln('');
    
    // 6. System Permissions & Settings
    buffer.writeln('⚙️ SYSTEM INFORMATION:');
    buffer.writeln('─────────────────────────────────────────────');
    if (Platform.isAndroid) {
      buffer.writeln('Note: Battery optimization and background data');
      buffer.writeln('settings can only be checked through system settings.');
      buffer.writeln('User confirms these are already disabled.');
    }
    buffer.writeln('');
    
    // 7. Diagnostic Summary
    buffer.writeln('📊 DIAGNOSTIC SUMMARY:');
    buffer.writeln('─────────────────────────────────────────────');
    
    final currentUser = FirebaseAuth.instance.currentUser;
    final prefs = await SharedPreferences.getInstance();
    final lastUserId = prefs.getString('last_authenticated_user_id');
    
    if (currentUser == null && lastUserId != null) {
      buffer.writeln('🚨 ISSUE DETECTED: Auth Persistence Failure');
      buffer.writeln('');
      buffer.writeln('Firebase Auth has NO user session, but local');
      buffer.writeln('storage indicates user was recently logged in.');
      buffer.writeln('');
      buffer.writeln('POSSIBLE CAUSES:');
      buffer.writeln('1. Android system cleared Firebase Auth data');
      buffer.writeln('2. App data cleared by system maintenance');
      buffer.writeln('3. SharedPreferences being wiped selectively');
      buffer.writeln('4. Firebase Auth token expired & refresh failed');
      buffer.writeln('');
      buffer.writeln('RECOMMENDATION:');
      buffer.writeln('Send this full log to developer for analysis.');
    } else if (currentUser != null && lastUserId == null) {
      buffer.writeln('⚠️ WARNING: Local state not saved');
      buffer.writeln('User is logged in but persistence not recorded.');
      buffer.writeln('This may cause issues on next app restart.');
    } else if (currentUser != null && lastUserId != null) {
      buffer.writeln('✅ Auth state is healthy');
      buffer.writeln('Both Firebase and local storage have valid data.');
    } else {
      buffer.writeln('ℹ️ User is logged out (expected state)');
    }
    
    buffer.writeln('');
    buffer.writeln('═══════════════════════════════════════════════');
    buffer.writeln('END OF REPORT');
    buffer.writeln('═══════════════════════════════════════════════');
    
    if (mounted) {
      setState(() {
        _debugLog = buffer.toString();
      });
    }
  }

  Future<void> _copyToClipboard() async {
    await Clipboard.setData(ClipboardData(text: _debugLog));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Debug log copied to clipboard!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Card(
      margin: const EdgeInsets.all(16),
      color: isDark ? Colors.grey[900] : Colors.grey[100],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.bug_report, color: Colors.orange),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Auth Debug Report',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Tap to view full diagnostics',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _isExpanded ? Icons.expand_less : Icons.expand_more,
                  ),
                ],
              ),
            ),
          ),
          
          // Copy Button (always visible)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ElevatedButton.icon(
              onPressed: _copyToClipboard,
              icon: const Icon(Icons.copy),
              label: const Text('Copy Debug Report'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
            ),
          ),
          
          // Expanded content
          if (_isExpanded)
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? Colors.black : Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
                ),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  _debugLog,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
