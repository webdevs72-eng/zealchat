# 🔧 Debug Login Screen - Temporary Testing

## Overview

A temporary debug login screen has been added to bypass the OTP system during development. This lets you login and signup using just phone number + password.

**⚠️ IMPORTANT: Remove before production!**

---

## How to Access

### Method 1: From Login Screen (Easiest)
1. Build and run the app
2. Go to Login screen
3. Tap **"🔧 Debug Login (Temporary)"** at the bottom
4. You're on the debug screen!

### Method 2: Direct URL
Navigate directly to: `/debug-login`

---

## Features

### ✅ Login with Phone + Password
- Enter any phone number (09037631196, 08012345678, etc.)
- Enter the corresponding password
- Instant login (no OTP needed)

### ✅ Sign Up with Phone + Password
- Enter phone number
- Enter password (any password you want)
- Enter username
- Enter full name
- Creates account instantly

### ✅ Test Credentials
Pre-filled for convenience:
- **Phone**: 09037631196
- **Password**: Test@12345

---

## Usage

### Login Flow
1. **Phone**: Enter any phone number (format doesn't matter, auto-cleaned)
2. **Password**: Enter your password
3. **Login**: Tap "Login" button
4. ✅ Goes to home screen

### Sign Up Flow
1. **Phone**: Enter phone number
2. **Password**: Enter password
3. **Username**: Enter username
4. **Full Name**: Enter full name
5. **Sign Up**: Tap "Sign Up" button
6. ✅ Goes to onboarding screen

---

## Phone Number Format

Any format works - the screen auto-cleans it:
```
✅ 09037631196
✅ 9037631196
✅ +2349037631196
✅ +234-903-763-1196
✅ (0903) 763-1196
```

All become: `9037631196@zealchat.phone`

---

## Testing Scenarios

### Test Account 1
```
Phone: 09037631196
Password: Test@12345
```
(Already created - use for immediate testing)

### Create New Test Account
```
Phone: 08012345678
Password: MyPassword123!
Username: testuser2
Full Name: Test User 2
```
Then create in Firebase if needed.

---

## Email Format (Internal)

The phone number is converted to an email:
```
Phone: 09037631196
Email: 9037631196@zealchat.phone
```

This email is used for Firebase Auth.

---

## What Gets Created

### In Firebase Auth
- Email: `{phone}@zealchat.phone`
- Password: Your entered password

### In Firestore
- `profiles/{userId}` - Profile data
- `users/{userId}` - User account data
- KYC marked as complete (no onboarding)

---

## Testing Workflow

### Day 1: Quick Test
1. Use pre-filled test credentials
2. Login with 09037631196 / Test@12345
3. Explore app features
4. Logout

### Day 2: Create More Users
1. Create user with different phone
2. Test messages between accounts
3. Test all features

### Day 3: Prepare for Production
1. Remove debug login screen
2. Test phone registration flow
3. Deploy

---

## Before Production

**Delete these files/code:**
1. Remove `/debug-login` route from router
2. Delete `lib/features/authentication/screens/debug_login_screen.dart`
3. Remove debug button from `login_screen.dart`
4. Remove `debug-login` from `_publicRoutes`

Or use a build flag:
```dart
if (kDebugMode) {
  // Show debug button only in debug mode
}
```

---

## Troubleshooting

### "Login failed: user-not-found"
**Cause**: Account doesn't exist

**Solution**:
1. Create account first (use Sign Up tab)
2. Or manually create in Firebase Console

### "Login failed: wrong-password"
**Cause**: Password doesn't match

**Solution**:
1. Use correct password
2. Create account with desired password
3. Check for typos (caps matter)

### "Email already in use"
**Cause**: Account already exists

**Solution**:
1. Try logging in instead of signing up
2. Use different phone number
3. Or delete old user from Firebase

### Go to home but shows onboarding
**Cause**: KYC not marked complete

**Solution**:
1. Set `kyc_step_1_completed: true` in Firestore
2. Logout and login again

---

## Files Modified

- `lib/app/router.dart` - Added `/debug-login` route
- `lib/features/authentication/screens/login_screen.dart` - Added debug button
- `lib/features/authentication/screens/debug_login_screen.dart` - NEW debug screen

---

## Security Notes

- ⚠️ This screen should NEVER reach production
- Remove all trace before deploying
- Don't commit this to main branch (keep on dev)
- The debug screen logs everything for testing

---

## Next Steps

1. **Today**: Test login with 09037631196 / Test@12345
2. **Tomorrow**: Create more test accounts
3. **This Week**: Test app features
4. **Next Week**: Fund SendChamp and test phone registration
5. **Before Deployment**: Remove debug screen

---

## Quick Command Reference

```bash
# Build app
flutter run

# Go to login screen → tap "Debug Login"
# Or navigate to: /debug-login
```

---

## Remember

- ✅ This is temporary for development
- ✅ Remove before production
- ✅ Test thoroughly before releasing
- ✅ Users in production must use phone OTP

**Happy testing! 🚀**
