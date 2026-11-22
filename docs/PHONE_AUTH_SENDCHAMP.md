# Phone Authentication with SendChamp (WhatsApp & SMS)

## Overview

ZealChat uses **SendChamp exclusively** for phone number authentication with **WhatsApp OTP as the primary channel** and SMS as fallback. This approach:
- ✅ Eliminates SHA fingerprints and SafetyNet/Play Integrity requirements
- ✅ Provides instant delivery via WhatsApp (when available)
- ✅ Falls back to reliable SMS delivery
- ✅ Gives users full control over delivery method
- ✅ Bypasses Firebase SMS quota management

### Delivery Channels

1. **WhatsApp OTP** (Primary)
   - Instant delivery
   - No SMS costs
   - Better user experience
   - Requires WhatsApp installed on phone

2. **SMS OTP** (Fallback)
   - Universal compatibility
   - Reliable delivery
   - Works on all phones

3. **Auto Mode** (Recommended)
   - Automatically detects WhatsApp availability
   - Uses WhatsApp if available, SMS otherwise
   - Best of both worlds

## How It Works

### 1. Send OTP Flow

```
User enters phone number (+2348012345678)
    ↓
User selects delivery method (Auto/WhatsApp/SMS)
    ↓
App requests admin_settings from Firestore (sendchamp_api_key)
    ↓
If Auto: SendChamp checks WhatsApp availability
    ↓
SendChamp sends OTP via WhatsApp or SMS
    ↓
Store verification reference from SendChamp
    ↓
Show OTP input screen to user
```

### 2. Verify OTP & Sign In (Existing User)

```
User enters OTP
    ↓
Verify OTP with SendChamp verification API
    ↓
Check if phone number exists in Firestore profiles
    ↓
If exists: Sign in with email/password (generated from phone)
    ↓
Navigate to home screen
```

### 3. Verify OTP & Register (New User)

```
User enters OTP + username + full name
    ↓
Verify OTP with SendChamp verification API
    ↓
Create Firebase Auth user (email/password account)
    ↓
Create Firestore profile with phone_number
    ↓
Create Firestore users document
    ↓
Navigate to onboarding screen
```

## Technical Details

### Email/Password from Phone Number

Since Firebase Auth requires an email for authentication, we generate a deterministic email from the phone number:

```dart
// Example: +2348012345678 becomes 2348012345678@zealchat.phone
email = phoneNumber.replaceAll('+', '') + '@zealchat.phone'

// Password is generated from phone + salt
password = hashOf(phoneNumber + 'ZealChat_Phone_Auth_2024')
```

This allows users to sign in with phone numbers while using Firebase's email/password authentication under the hood.

### OTP Storage & Verification

OTP codes are managed by SendChamp's verification API:

```dart
class _VerificationData {
  final String phoneNumber;
  final String otp; // Empty for SendChamp-managed OTPs
  final DateTime createdAt;
  final String? sendchampReference; // NEW: Reference for verification
  final String? channel; // NEW: 'whatsapp' or 'sms'
}

// Verification flow:
// 1. SendChamp generates and sends OTP
// 2. App stores verification reference
// 3. User enters OTP
// 4. App verifies with SendChamp API using reference + OTP
```

### SendChamp API Endpoints Used

1. **WhatsApp Validation**: `/whatsapp/validate/phone_number`
   - Checks if phone number has WhatsApp
   
2. **Send OTP**: `/verification/create`
   - Sends OTP via WhatsApp or SMS
   - Returns verification reference
   
3. **Verify OTP**: `/verification/confirm`
   - Validates OTP code
   - Uses verification reference from step 2

### Security Features

1. **Server-Side OTP Generation**: SendChamp generates OTPs (app never sees the code)
2. **OTP Expiration**: OTPs expire after 5 minutes  
3. **Single Use**: OTPs are invalidated after successful verification
4. **API Validation**: All OTPs verified through SendChamp API
5. **Multiple Channels**: WhatsApp and SMS provide redundancy

## Configuration

### Required: SendChamp Credentials in Firestore

Create a document in Firestore:

**Collection**: `admin_settings`  
**Document ID**: `app_config`

**Fields**:
```json
{
  "sendchamp_api_key": "sendchamp_live_$2a$10$0.D0oJ52K1uSimU49aASr.0aB3zMK1LgXJRJYUQf9xp4dQmXoN.rW",
  "sendchamp_sender_id": "ZealChat",
  "updated_at": "2024-09-12T07:00:00Z"
}
```

### Firestore Security Rules

The `admin_settings` collection must be publicly readable (for registration):

```javascript
match /admin_settings/{document=**} {
  allow read: if true;           // Public read for app configuration
  allow write: if isAdmin();     // Only admins can modify
}
```

## Advantages Over Firebase Phone Auth

1. ✅ **No SHA fingerprints required** - works without Play Services configuration
2. ✅ **No SafetyNet/Play Integrity** - no Google verification needed
3. ✅ **No Firebase SMS quota** - unlimited SMS (depends on SendChamp balance)
4. ✅ **Simpler setup** - just add SendChamp API key
5. ✅ **Better control** - you control OTP generation and validation
6. ✅ **Works on all devices** - including custom ROMs, emulators, etc.

## Cost Considerations

- **Firebase**: First 10K verifications/month free, then $0.06/verification
- **SendChamp**: Pay-as-you-go SMS pricing (check SendChamp dashboard)

## Testing

### Test with Real Numbers

1. Add SendChamp credentials to Firestore
2. Enter your phone number in the app
3. Receive SMS with OTP
4. Enter OTP to sign in/register

### Monitoring

Check logs for:
```
📱 Starting phone verification for: +234...
📧 Sending OTP via SendChamp
✅ OTP sent successfully via SendChamp
🔐 Verifying OTP for verification ID
✅ OTP verified successfully
```

## Troubleshooting

### OTP Not Received

1. Check SendChamp dashboard for SMS balance
2. Verify `sendchamp_api_key` in Firestore is correct
3. Check phone number format (must start with +)
4. Check SendChamp logs for delivery status

### "SendChamp API key not configured"

1. Make sure `admin_settings/app_config` document exists in Firestore
2. Verify `sendchamp_api_key` field is set
3. Check Firestore rules allow public read access to `admin_settings`

### "Failed to send OTP"

1. Check SendChamp API key validity
2. Verify sender ID is approved by SendChamp
3. Check phone number is in correct format
4. Verify network connection

## Migration Notes

If you were previously using Firebase Phone Auth:

1. ✅ Existing users can still sign in (phone numbers are stored in Firestore)
2. ✅ No data migration needed
3. ⚠️  Old Firebase phone auth credentials won't work anymore
4. ✅ Users will need to sign in again with SendChamp OTP

## API Reference

### PhoneAuthService Methods

```dart
// Send OTP
Future<String?> sendOTP({
  required String phoneNumber,
  String? sendchampApiKey,
  String? sendchampSenderId,
  Function(String verificationId)? onCodeSent,
  Function(String error)? onError,
})

// Verify OTP
Future<bool> verifyOTP({
  required String verificationId,
  required String otp,
})

// Sign in existing user
Future<UserCredential?> signInWithPhone({
  required String verificationId,
  required String otp,
})

// Register new user
Future<UserCredential?> registerWithPhone({
  required String verificationId,
  required String otp,
  required String username,
  required String fullName,
})
```

## Support

For SendChamp-specific issues:
- Dashboard: https://app.sendchamp.com/
- Documentation: https://docs.sendchamp.com/
- Support: support@sendchamp.com
