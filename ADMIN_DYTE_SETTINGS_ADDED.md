# Dyte API Keys Added to Admin Settings

## ✅ Implementation Complete

I've successfully added Dyte API key configuration fields to the admin platform settings screen.

## Changes Made

### 1. Admin Settings Model (`lib/features/admin/models/admin_models.dart`)

**Added fields:**
```dart
final String? dyteOrgId;
final String? dyteApiKey;
```

**Updated methods:**
- `AdminSettings()` constructor
- `fromJson()` - Added parsing for `dyte_org_id` and `dyte_api_key`
- `toJson()` - Added serialization for Dyte fields
- `copyWith()` - Added Dyte parameters

### 2. Admin Settings Screen (`lib/features/admin/screens/admin_settings_screen.dart`)

**Added controllers:**
```dart
late TextEditingController _dyteOrgIdController;
late TextEditingController _dyteApiKeyController;
```

**Added UI Section:** "Video Calling Services"
- Dyte Organization ID field
- Dyte API Key field (obscured)
- Info box with instructions on getting Dyte credentials
- Integrated into save/load logic

### 3. Database Fields

The following fields are now stored in Firestore `admin_settings` collection:
- `dyte_org_id` (String)
- `dyte_api_key` (String)

## Admin Settings Screen Layout

Now includes **4 service sections**:

1. **Bill Payment Services** (Strowallet)
   - Public Key
   - Secret Key

2. **Wallet & Deposits** (Payscribe)
   - Public Key
   - Secret Key
   - Base URL

3. **Voice Calling Services** (LiveKit)
   - Server URL
   - API Key

4. **Video Calling Services** (Dyte) ← **NEW!**
   - Organization ID
   - API Key

5. **Error Monitoring**
   - Error Logging Settings Button

## How to Use

### 1. Get Dyte Credentials

Admin needs to:
1. Sign up at https://dyte.io
2. Create a project
3. Get Organization ID from dashboard
4. Generate API Key from developer settings

### 2. Enter in Admin Settings

1. Navigate to Admin → Platform Settings
2. Scroll to "Video Calling Services" section
3. Enter Dyte Organization ID
4. Enter Dyte API Key
5. Click "Save Settings"

### 3. Credentials Are Stored Securely

- Saved to Firestore `admin_settings` collection
- API key is obscured in the UI (password field)
- Available to Cloud Functions for creating Dyte meetings

## Cloud Functions Integration

The Dyte credentials are accessible in Cloud Functions:

```typescript
// In functions/src/calls/dyteCallFunctions.ts
const settingsSnapshot = await admin.firestore()
  .collection('admin_settings')
  .doc('platform')
  .get();

const dyteOrgId = settingsSnapshot.data()?.dyte_org_id;
const dyteApiKey = settingsSnapshot.data()?.dyte_api_key;

// Use for Dyte API calls
const response = await fetch('https://api.dyte.io/v2/meetings', {
  headers: {
    'Authorization': `Bearer ${dyteApiKey}`,
    'X-Organization-ID': dyteOrgId
  }
});
```

## Testing

### 1. Verify Fields Load
```dart
// Check in admin settings screen
print('Dyte Org ID: ${settings.dyteOrgId}');
print('Dyte API Key: ${settings.dyteApiKey != null ? "***" : "null"}');
```

### 2. Verify Save Works
1. Enter test values
2. Click Save
3. Refresh page
4. Values should persist

### 3. Verify Cloud Functions Can Access
```typescript
// In any Cloud Function
const settings = await getAdminSettings();
console.log('Dyte configured:', !!settings.dyte_api_key);
```

## Documentation References

- **Dyte Docs**: https://docs.dyte.io/
- **Dyte API Reference**: https://docs.dyte.io/api/
- **Getting Started**: https://docs.dyte.io/getting-started

## Migration Notes

### If Admin Settings Don't Exist Yet

The fields will be `null` until an admin enters them. Add these to your initialization script if needed:

```dart
// lib/scripts/init_admin_settings.dart
final initialSettings = {
  'dyte_org_id': '', // Leave empty, admin will fill
  'dyte_api_key': '', // Leave empty, admin will fill
  // ... other settings
};
```

### Existing Admin Settings

Existing admin settings documents will automatically support the new fields without migration - they'll just be `null` until updated.

## Summary

✅ Dyte Organization ID field added
✅ Dyte API Key field added (obscured)
✅ Model updated with new fields
✅ UI section added with instructions
✅ Save/load logic integrated
✅ Ready for Cloud Functions to use

**Status**: Complete and ready for use!

