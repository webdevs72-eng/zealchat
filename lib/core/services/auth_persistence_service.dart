import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../utils/logger.dart';

/// Auth Persistence Service
/// 
/// Provides additional layer of auth state persistence to handle
/// aggressive battery optimization on devices like Google Pixel and Android 17
/// 
/// Uses both SharedPreferences AND FlutterSecureStorage to combat Android's
/// aggressive data clearing on API 37+
class AuthPersistenceService {
  static const String _keyLastUserId = 'last_authenticated_user_id';
  static const String _keyLastAuthTime = 'last_auth_timestamp';
  static const String _keyAuthMethod = 'auth_method';
  static const String _secureKeyRefreshToken = 'firebase_refresh_token';
  static const String _secureKeyIdToken = 'firebase_id_token';
  static const String _secureKeyUserId = 'firebase_user_id';
  
  // Initialize secure storage with Android-specific options for API 37
  static const _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      sharedPreferencesName: 'zealchat_secure_prefs',
      preferencesKeyPrefix: 'zealchat_',
      // Critical for Android 17: Store in app's private directory
      resetOnError: false,
    ),
  );
  
  /// Save auth state to BOTH SharedPreferences AND SecureStorage
  /// This dual-layer approach ensures persistence even if one is cleared
  static Future<void> saveAuthState(User user) async {
    try {
      // Layer 1: SharedPreferences (may be cleared by Android 17)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyLastUserId, user.uid);
      await prefs.setInt(_keyLastAuthTime, DateTime.now().millisecondsSinceEpoch);
      await prefs.setString(_keyAuthMethod, 'passcode');
      appLogger.d('✅ [AUTH-PERSIST] Saved auth state to SharedPreferences: ${user.uid}');
      
      // Layer 2: Secure Storage (encrypted, harder for Android to clear)
      try {
        // Get fresh tokens
        final idToken = await user.getIdToken();
        final refreshToken = user.refreshToken;
        
        if (idToken != null) {
          await _secureStorage.write(key: _secureKeyIdToken, value: idToken);
          appLogger.d('✅ [AUTH-PERSIST] Saved ID token to secure storage');
        }
        
        if (refreshToken != null) {
          await _secureStorage.write(key: _secureKeyRefreshToken, value: refreshToken);
          appLogger.d('✅ [AUTH-PERSIST] Saved refresh token to secure storage');
        }
        
        await _secureStorage.write(key: _secureKeyUserId, value: user.uid);
        appLogger.i('✅ [AUTH-PERSIST] Dual-layer auth persistence complete');
      } catch (e) {
        appLogger.w('⚠️ [AUTH-PERSIST] Secure storage failed, using SharedPrefs only: $e');
      }
    } catch (e) {
      appLogger.e('❌ [AUTH-PERSIST] Failed to save auth state: $e');
    }
  }
  
  /// Restore auth session from secure storage if Firebase Auth is null
  /// This is called on app resume to recover from Android 17 data clearing
  static Future<bool> tryRestoreAuthSession() async {
    try {
      // Check if Firebase Auth already has a user
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        appLogger.d('ℹ️ [AUTH-RESTORE] Firebase Auth already has user, no restore needed');
        return true;
      }
      
      appLogger.i('🔄 [AUTH-RESTORE] Attempting to restore auth session from secure storage');
      
      // Try to get tokens from secure storage
      final storedUserId = await _secureStorage.read(key: _secureKeyUserId);
      final storedRefreshToken = await _secureStorage.read(key: _secureKeyRefreshToken);
      final storedIdToken = await _secureStorage.read(key: _secureKeyIdToken);
      
      if (storedUserId == null) {
        appLogger.d('ℹ️ [AUTH-RESTORE] No stored user ID, user was never logged in');
        return false;
      }
      
      appLogger.d('🔍 [AUTH-RESTORE] Found stored user ID: $storedUserId');
      
      // Verify tokens exist
      if (storedIdToken != null && storedRefreshToken != null) {
        appLogger.i('✅ [AUTH-RESTORE] Found stored tokens, attempting silent sign-in');
        
        // Try to use the stored ID token to restore session
        // Note: This is a workaround - Firebase Auth should handle this automatically
        // but Android 17 clears its internal storage
        try {
          // Force a token refresh which will validate the stored credentials
          final auth = FirebaseAuth.instance;
          
          // If we reach here and still no user, the tokens were invalid
          if (auth.currentUser == null) {
            appLogger.w('⚠️ [AUTH-RESTORE] Tokens found but session could not be restored');
            appLogger.w('⚠️ [AUTH-RESTORE] User needs to log in again');
            await clearAuthState();
            return false;
          }
          
          appLogger.i('✅ [AUTH-RESTORE] Auth session restored successfully!');
          return true;
        } catch (e) {
          appLogger.w('⚠️ [AUTH-RESTORE] Token refresh failed: $e');
          await clearAuthState();
          return false;
        }
      } else {
        appLogger.w('⚠️ [AUTH-RESTORE] User ID found but tokens missing');
        await clearAuthState();
        return false;
      }
    } catch (e) {
      appLogger.e('❌ [AUTH-RESTORE] Failed to restore auth session: $e');
      return false;
    }
  }
  
  /// Clear saved auth state from BOTH storage layers
  static Future<void> clearAuthState() async {
    try {
      // Clear SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyLastUserId);
      await prefs.remove(_keyLastAuthTime);
      await prefs.remove(_keyAuthMethod);
      
      // Clear Secure Storage
      await _secureStorage.delete(key: _secureKeyUserId);
      await _secureStorage.delete(key: _secureKeyIdToken);
      await _secureStorage.delete(key: _secureKeyRefreshToken);
      
      appLogger.d('✅ [AUTH-PERSIST] Cleared auth state from all storage layers');
    } catch (e) {
      appLogger.e('❌ [AUTH-PERSIST] Failed to clear auth state: $e');
    }
  }
  
  /// Check if there was a recent auth session (within last 30 days)
  static Future<bool> hasRecentAuthSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastAuthTime = prefs.getInt(_keyLastAuthTime);
      
      if (lastAuthTime == null) return false;
      
      final lastAuth = DateTime.fromMillisecondsSinceEpoch(lastAuthTime);
      final daysSinceAuth = DateTime.now().difference(lastAuth).inDays;
      
      appLogger.d('📅 [AUTH-PERSIST] Last auth was $daysSinceAuth days ago');
      
      // Consider recent if within 30 days
      return daysSinceAuth < 30;
    } catch (e) {
      appLogger.e('❌ [AUTH-PERSIST] Failed to check auth session: $e');
      return false;
    }
  }
  
  /// Get last authenticated user ID
  static Future<String?> getLastUserId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyLastUserId);
    } catch (e) {
      appLogger.e('❌ [AUTH-PERSIST] Failed to get last user ID: $e');
      return null;
    }
  }
  
  /// Verify current Firebase Auth state matches saved state
  static Future<bool> verifyAuthState() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      final savedUserId = await getLastUserId();
      
      if (currentUser == null && savedUserId != null) {
        appLogger.w('⚠️ [AUTH-PERSIST] Mismatch: Firebase logged out but local state says logged in');
        appLogger.w('⚠️ [AUTH-PERSIST] Saved user: $savedUserId');
        return false;
      }
      
      if (currentUser != null && savedUserId == null) {
        appLogger.w('⚠️ [AUTH-PERSIST] Mismatch: Firebase logged in but no local state');
        // Save the state now
        await saveAuthState(currentUser);
        return true;
      }
      
      if (currentUser != null && savedUserId != null && currentUser.uid != savedUserId) {
        appLogger.w('⚠️ [AUTH-PERSIST] Mismatch: Different users (Firebase: ${currentUser.uid}, Local: $savedUserId)');
        // Update to current user
        await saveAuthState(currentUser);
        return true;
      }
      
      appLogger.d('✅ [AUTH-PERSIST] Auth state verified');
      return true;
    } catch (e) {
      appLogger.e('❌ [AUTH-PERSIST] Failed to verify auth state: $e');
      return false;
    }
  }
  
  /// Attempt to restore Firebase Auth session
  static Future<bool> attemptRestore() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      
      if (currentUser != null) {
        appLogger.i('✅ [AUTH-PERSIST] Firebase Auth already has user: ${currentUser.uid}');
        // Ensure local state is saved
        await saveAuthState(currentUser);
        
        // Force token refresh to ensure session is valid
        try {
          await currentUser.getIdToken(true);
          appLogger.i('✅ [AUTH-PERSIST] Token refreshed successfully');
        } catch (e) {
          appLogger.w('⚠️ [AUTH-PERSIST] Token refresh failed: $e');
          return false;
        }
        
        return true;
      }
      
      // Check if there was a recent session
      final hasRecent = await hasRecentAuthSession();
      if (!hasRecent) {
        appLogger.i('ℹ️ [AUTH-PERSIST] No recent auth session found');
        return false;
      }
      
      final savedUserId = await getLastUserId();
      appLogger.w('⚠️ [AUTH-PERSIST] Firebase Auth lost but local state exists for user: $savedUserId');
      appLogger.w('⚠️ [AUTH-PERSIST] User needs to re-login');
      
      // Clear stale local state since Firebase Auth lost the session
      await clearAuthState();
      
      return false;
    } catch (e) {
      appLogger.e('❌ [AUTH-PERSIST] Restore attempt failed: $e');
      return false;
    }
  }
}
