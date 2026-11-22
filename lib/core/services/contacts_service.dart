import 'package:flutter_contacts/flutter_contacts.dart';
import '../utils/logger.dart';

/// Service for accessing and matching device contacts with ZealChat users
class ContactsService {
  static ContactsService? _instance;
  static ContactsService get instance => _instance ??= ContactsService._();
  
  ContactsService._();
  
  // Cache of phone number -> contact display name
  final Map<String, String> _contactNameCache = {};
  bool _isInitialized = false;
  bool _isRequestingPermission = false;
  
  /// Check if contacts service is initialized AND permission is granted
  bool get isInitialized => _isInitialized;
  
  /// Check if contacts permission is granted (uses flutter_contacts v2 API)
  Future<bool> hasPermission() async {
    try {
      // IMPORTANT: Use flutter_contacts v2 permission API for Android 14+ compatibility
      final status = await FlutterContacts.permissions.check(PermissionType.read).timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          appLogger.w('Contacts permission check timed out');
          return PermissionStatus.denied;
        },
      );
      return status == PermissionStatus.granted;
    } catch (e) {
      appLogger.e('Failed to check contacts permission: $e');
      return false;
    }
  }
  
  /// Request contacts permission and load contacts into cache
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    
    // Prevent concurrent permission requests
    if (_isRequestingPermission) {
      appLogger.w('Permission request already in progress, waiting...');
      // Wait for ongoing request to complete
      while (_isRequestingPermission) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
      return _isInitialized;
    }
    
    _isRequestingPermission = true;
    
    try {
      // First check if permission is already granted
      final currentStatus = await FlutterContacts.permissions.check(PermissionType.read).timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          appLogger.w('Contacts permission check timed out');
          return PermissionStatus.denied;
        },
      );
      
      PermissionStatus status = currentStatus;
      
      // Only request if not already granted
      if (currentStatus != PermissionStatus.granted) {
        appLogger.i('Requesting contacts permission...');
        status = await FlutterContacts.permissions.request(PermissionType.readWrite).timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            appLogger.w('Contacts permission request timed out');
            return PermissionStatus.denied;
          },
        );
      } else {
        appLogger.i('Contacts permission already granted');
      }
      
      final permissionGranted = status == PermissionStatus.granted;
      
      if (!permissionGranted) {
        appLogger.w('Contacts permission denied');
        return false;
      }
      
      // Fetch all contacts with phone numbers (with timeout) - v2 API
      final contacts = await FlutterContacts.getAll(
        properties: {ContactProperty.name, ContactProperty.phone},
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          appLogger.w('Fetching contacts timed out');
          return <Contact>[];
        },
      );
      
      // Build cache: normalize phone numbers and map to display names
      for (final contact in contacts) {
        if (contact.phones.isEmpty) continue;
        
        final displayName = contact.displayName;
        if (displayName == null || displayName.isEmpty) continue;
        
        for (final phone in contact.phones) {
          final normalized = _normalizePhoneNumber(phone.number);
          if (normalized.isNotEmpty) {
            _contactNameCache[normalized] = displayName;
          }
        }
      }
      
      _isInitialized = true;
      appLogger.i('Contacts loaded: ${_contactNameCache.length} phone numbers cached');
      return true;
      
    } catch (e, stack) {
      appLogger.e('Failed to initialize contacts', error: e, stackTrace: stack);
      return false;
    } finally {
      _isRequestingPermission = false;
    }
  }
  
  /// Get contact name for a phone number, returns null if not found
  String? getContactName(String? phoneNumber) {
    if (phoneNumber == null || phoneNumber.isEmpty) return null;
    
    final normalized = _normalizePhoneNumber(phoneNumber);
    return _contactNameCache[normalized];
  }
  
  /// Check if a phone number exists in device contacts
  bool isInContacts(String? phoneNumber) {
    if (phoneNumber == null || phoneNumber.isEmpty) return false;
    
    final normalized = _normalizePhoneNumber(phoneNumber);
    return _contactNameCache.containsKey(normalized);
  }
  
  /// Normalize phone number by removing spaces, dashes, parentheses, and country codes
  /// This helps match phone numbers that might be formatted differently
  String _normalizePhoneNumber(String phoneNumber) {
    // Remove all non-digit characters except +
    String normalized = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    
    // Remove leading + and country code if present
    // Support common country codes: +1, +44, +234, etc.
    if (normalized.startsWith('+')) {
      normalized = normalized.substring(1);
    }
    
    // Remove country code patterns
    // Nigeria: +234 or 234
    if (normalized.startsWith('234') && normalized.length > 10) {
      normalized = normalized.substring(3);
    }
    // US/Canada: +1 or 1
    else if (normalized.startsWith('1') && normalized.length == 11) {
      normalized = normalized.substring(1);
    }
    // UK: +44 or 44
    else if (normalized.startsWith('44') && normalized.length > 10) {
      normalized = normalized.substring(2);
    }
    
    // Remove leading zeros (some countries use them)
    normalized = normalized.replaceFirst(RegExp(r'^0+'), '');
    
    return normalized;
  }
  
  /// Refresh contacts cache
  Future<void> refresh() async {
    _isInitialized = false;
    _isRequestingPermission = false;
    _contactNameCache.clear();
    await initialize();
  }
  
  /// Clear cache (useful when permission is revoked)
  void clear() {
    _contactNameCache.clear();
    _isInitialized = false;
    _isRequestingPermission = false;
  }
  
  /// Get total cached contacts count
  int get cachedContactsCount => _contactNameCache.length;
}
