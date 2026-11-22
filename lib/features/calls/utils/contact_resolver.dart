import '../../../core/services/contacts_service.dart';

/// Resolves the display name for a call participant
/// Priority: Contact name from phone number > recipientName > phone number > 'Unknown'
class ContactResolver {
  /// Get display name for a call participant
  /// 
  /// This function checks the device contacts for the phone number and returns:
  /// 1. Contact name from device contacts (if phone number matches)
  /// 2. The provided recipientName (if not empty/null)
  /// 3. The phone number itself (if available)
  /// 4. 'Unknown' as final fallback
  static String getDisplayName({
    String? recipientName,
    String? recipientPhone,
  }) {
    print('📇 ========== CONTACT RESOLVER ==========');
    print('📇 [ContactResolver.getDisplayName] Parameters:');
    print('   recipientName: $recipientName');
    print('   recipientPhone: $recipientPhone');
    
    // Try to get contact name from phone number first
    if (recipientPhone != null && recipientPhone.isNotEmpty) {
      print('📇 [ContactResolver] Attempting to resolve phone: $recipientPhone');
      final contactName = ContactsService.instance.getContactName(recipientPhone);
      if (contactName != null && contactName.isNotEmpty) {
        print('📇 [ContactResolver] ✅ Found contact: $contactName for $recipientPhone');
        return contactName;
      } else {
        print('📇 [ContactResolver] ❌ No contact found for $recipientPhone');
      }
    } else {
      print('📇 [ContactResolver] ⚠️ No phone number provided');
    }

    // Fall back to provided recipient name
    if (recipientName != null && 
        recipientName.isNotEmpty && 
        recipientName != 'Unknown' &&
        recipientName != 'User') {
      print('📇 [ContactResolver] Using provided name: $recipientName');
      return recipientName;
    }

    // Fall back to phone number
    if (recipientPhone != null && recipientPhone.isNotEmpty) {
      print('📇 [ContactResolver] Using phone number: $recipientPhone');
      return recipientPhone;
    }

    // Final fallback
    print('📇 [ContactResolver] No name/phone available, using "Unknown"');
    return 'Unknown';
  }

  /// Get display name with async initialization of contacts if needed
  /// Use this when you want to ensure contacts are loaded before resolving
  static Future<String> getDisplayNameAsync({
    String? recipientName,
    String? recipientPhone,
  }) async {
    // Initialize contacts if not already done
    if (!ContactsService.instance.isInitialized) {
      print('📇 [ContactResolver] Initializing contacts...');
      await ContactsService.instance.initialize();
    }

    return getDisplayName(
      recipientName: recipientName,
      recipientPhone: recipientPhone,
    );
  }
}
