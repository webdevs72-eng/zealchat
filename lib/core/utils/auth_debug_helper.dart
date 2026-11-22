import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../services/auth_persistence_service.dart';
import 'logger.dart';

/// Auth Debug Helper
/// Generates comprehensive debug reports for auth persistence issues
class AuthDebugHelper {
  /// Generate full debug report
  static Future<String> generateDebugReport() async {
    final buffer = StringBuffer();
    buffer.writeln('═══════════════════════════════════════════════');
    buffer.writeln('🔍 AUTH PERSISTENCE DEBUG REPORT');
    buffer.writeln('═══════════════════════════════════════════════');
    buffer.writeln('Generated: ${DateTime.now()}');
    buffer.writeln('');
    
    // Device Information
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
        buffer.writeln('Is Physical Device: ${androidInfo.isPhysicalDevice}');
        buffer.writeln('Build ID: ${androidInfo.id}');
        
        // Critical for Android 14+
        if (androidInfo.version.sdkInt >= 34) {
          buffer.writeln('⚠️ CRITICAL: Android 14+ (SDK ${androidInfo.version.sdkInt}) detected');
          buffer.writeln('   This version has strict privacy/storage policies');
        }
      }
    } catch (e) {
      buffer.writeln('Error getting device info: $e');
    }
    buffer.writeln('');
    
    // Firebase Auth State
    buffer.writeln('🔐 FIREBASE AUTH STATE:');
    buffer.writeln('─────────────────────────────────────────────');
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      buffer.writeln('Status: ✅ LOGGED IN');
      buffer.writeln('User: ${currentUser.email ?? currentUser.phoneNumber ?? currentUser.uid}');
      buffer.writeln('UID: ${currentUser.uid}');
      buffer.writeln('Creation Time: ${currentUser.metadata.creationTime}');
      buffer.writeln('Last Sign In: ${currentUser.metadata.lastSignInTime}');
      buffer.writeln('Email Verified: ${currentUser.emailVerified}');
      buffer.writeln('Is Anonymous: ${currentUser.isAnonymous}');
      
      // Try to get token
      try {
        final token = await currentUser.getIdToken();
        buffer.writeln('Token: ${token != null ? "EXISTS (${token.substring(0, 20)}...)" : "NULL"}');
      } catch (e) {
        buffer.writeln('Token Error: $e');
      }
    } else {
      buffer.writeln('Status: ❌ LOGGED OUT');
      buffer.writeln('User: NULL');
    }
    buffer.writeln('');
    
    // Local Persistence State
    buffer.writeln('💾 LOCAL PERSISTENCE STATE:');
    buffer.writeln('─────────────────────────────────────────────');
    try {
      final lastUserId = await AuthPersistenceService.getLastUserId();
      final prefs = await SharedPreferences.getInstance();
      final lastAuthTime = prefs.getInt('last_auth_timestamp');
      final authMethod = prefs.getString('auth_method');
      
      buffer.writeln('Last User ID: ${lastUserId ?? "NULL"}');
      if (lastAuthTime != null) {
        final lastAuth = DateTime.fromMillisecondsSinceEpoch(lastAuthTime);
        final daysSince = DateTime.now().difference(lastAuth).inDays;
        buffer.writeln('Last Auth Time: $lastAuth ($daysSince days ago)');
      } else {
        buffer.writeln('Last Auth Time: NULL');
      }
      buffer.writeln('Auth Method: ${authMethod ?? "NULL"}');
      
      // State match check
      if (currentUser == null && lastUserId != null) {
        buffer.writeln('State Match: ❌ MISMATCH (Firebase: logged out, Local: has session)');
      } else if (currentUser != null && lastUserId == null) {
        buffer.writeln('State Match: ⚠️ MISMATCH (Firebase: logged in, Local: no record)');
      } else if (currentUser != null && lastUserId != null) {
        if (currentUser.uid == lastUserId) {
          buffer.writeln('State Match: ✅ MATCH');
        } else {
          buffer.writeln('State Match: ❌ DIFFERENT USERS');
        }
      } else {
        buffer.writeln('State Match: Both NULL (logged out)');
      }
    } catch (e) {
      buffer.writeln('Error reading local state: $e');
    }
    buffer.writeln('');
    
    // SharedPreferences Storage
    buffer.writeln('🗄️ SHAREDPREFERENCES STORAGE:');
    buffer.writeln('─────────────────────────────────────────────');
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      buffer.writeln('Total Keys Stored: ${keys.length}');
      
      // Auth-related keys only
      final authKeys = keys.where((k) => 
        k.contains('auth') || 
        k.contains('user') || 
        k.contains('token') ||
        k.contains('firebase')
      ).toList();
      
      buffer.writeln('Auth-Related Keys: ${authKeys.length}');
      if (authKeys.isNotEmpty) {
        for (final key in authKeys) {
          final value = prefs.get(key);
          final valueStr = value.toString();
          final displayValue = valueStr.length > 50 
            ? '${valueStr.substring(0, 50)}...' 
            : valueStr;
          buffer.writeln('  $key: $displayValue');
        }
      }
    } catch (e) {
      buffer.writeln('Error reading SharedPreferences: $e');
    }
    buffer.writeln('');
    
    // Auth Persistence Service State
    buffer.writeln('🔧 AUTH PERSISTENCE SERVICE:');
    buffer.writeln('─────────────────────────────────────────────');
    try {
      final hasRecent = await AuthPersistenceService.hasRecentAuthSession();
      buffer.writeln('Has Recent Session: ${hasRecent ? "✅ Yes" : "❌ No"}');
      
      final lastUserId = await AuthPersistenceService.getLastUserId();
      buffer.writeln('Last User ID: ${lastUserId ?? "NULL"}');
      
      final verified = await AuthPersistenceService.verifyAuthState();
      buffer.writeln('State Verified: ${verified ? "✅ Yes" : "❌ No"}');
    } catch (e) {
      buffer.writeln('Error checking auth service: $e');
    }
    buffer.writeln('');
    
    // System Information
    buffer.writeln('⚙️ SYSTEM INFORMATION:');
    buffer.writeln('─────────────────────────────────────────────');
    buffer.writeln('Note: Battery optimization and background data');
    buffer.writeln('settings can only be checked through system settings.');
    buffer.writeln('User confirms these are already disabled.');
    buffer.writeln('');
    
    // Diagnostic Summary
    buffer.writeln('📊 DIAGNOSTIC SUMMARY:');
    buffer.writeln('─────────────────────────────────────────────');
    
    final user = FirebaseAuth.instance.currentUser;
    final lastUserId = await AuthPersistenceService.getLastUserId();
    
    if (user != null && lastUserId != null && user.uid == lastUserId) {
      buffer.writeln('✅ All systems normal - user logged in and state matches');
    } else if (user == null && lastUserId == null) {
      buffer.writeln('ℹ️ User is logged out (expected state)');
    } else if (user != null && lastUserId == null) {
      buffer.writeln('⚠️ Firebase Auth logged in but no local persistence');
      buffer.writeln('   Action: Saving auth state now...');
      await AuthPersistenceService.saveAuthState(user);
    } else if (user == null && lastUserId != null) {
      buffer.writeln('❌ CRITICAL: Firebase Auth lost but local state exists');
      buffer.writeln('   This indicates auth session was cleared by system');
      buffer.writeln('   Action: Clearing stale local state...');
      await AuthPersistenceService.clearAuthState();
    }
    
    buffer.writeln('');
    buffer.writeln('═══════════════════════════════════════════════');
    buffer.writeln('END OF REPORT');
    buffer.writeln('═══════════════════════════════════════════════');
    
    final report = buffer.toString();
    appLogger.i(report);
    return report;
  }
  
  /// Print debug report to console
  static Future<void> printDebugReport() async {
    final report = await generateDebugReport();
    print(report);
  }
}
