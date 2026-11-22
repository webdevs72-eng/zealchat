# Creating Test Accounts Without OTP

When you don't want to use SendChamp OTP for testing, you can manually create test accounts using Firebase Console or a Dart script.

## Option 1: Dart Script (Recommended)

### Quick Setup

```bash
dart run scripts/create_test_user.dart
```

The script will:
1. Prompt you for phone number (e.g., `09037631196`)
2. Prompt for username (e.g., `testuser`)
3. Prompt for full name (e.g., `Test User`)
4. Create Firebase Auth user
5. Create Firestore profile
6. Skip KYC (mark as complete)
7. Show you login credentials

### What Gets Created

**Firebase Auth Account:**
- Email: `9037631196@zealchat.phone` (from your phone number)
- Password: Generated deterministically from phone + salt

**Firestore Collections:**
- `users/{userId}` - User record with KYC marked complete
- `profiles/{userId}` - User profile with phone, username, full name

### Login with Created Account

After running the script:
1. Open ZealChat app
2. Go to login screen
3. Enter email: `9037631196@zealchat.phone`
4. Enter password: [The generated password]
5. Should login directly (no onboarding needed)

---

## Option 2: Firebase Console (Manual)

### Step 1: Create Firebase Auth User

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select your ZealChat project
3. Go to **Authentication** → **Users**
4. Click **Add User** (or ⊕ button)
5. Fill in:
   - **Email**: `9037631196@zealchat.phone`
   - **Password**: `TestPassword123!` (remember this)
6. Click **Create User**
7. Copy the **User ID** (long alphanumeric string)

### Step 2: Create Firestore Profile

1. Go to **Firestore Database**
2. In `profiles` collection, click **Add Document**
3. Set document ID to the **User ID** from step 1
4. Add these fields:

```json
{
  "username": "testuser",
  "full_name": "Test User",
  "phone_number": "+2349037631196",
  "phone_verified": true,
  "avatar_url": null,
  "bio": null,
  "is_merchant": false,
  "is_online": true,
  "created_at": serverTimestamp(),
  "updated_at": serverTimestamp()
}
```

### Step 3: Create User Document

1. In `users` collection, click **Add Document**
2. Set document ID to the same **User ID** from step 1
3. Add these fields:

```json
{
  "email": "9037631196@zealchat.phone",
  "phone_number": "+2349037631196",
  "is_admin": false,
  "is_suspended": false,
  "role": "user",
  "kyc_step_1_completed": true,
  "created_at": serverTimestamp(),
  "updated_at": serverTimestamp()
}
```

### Step 4: Login

Use these credentials in the app:
- **Email**: `9037631196@zealchat.phone`
- **Password**: `TestPassword123!` (what you set in Firebase)

---

## Test Account Template

Use this as a template for creating multiple test accounts:

### Test User 1 (Your number)
```
Phone:      09037631196
Email:      9037631196@zealchat.phone
Username:   testuser
Full Name:  Test User
Password:   YourPassword123!
```

### Test User 2 (Another number)
```
Phone:      08012345678
Email:      8012345678@zealchat.phone
Username:   testuser2
Full Name:  Test User 2
Password:   AnotherPassword123!
```

---

## Quick Reference

### Email Format
```
{10-digit-number}@zealchat.phone
```

For phone `09037631196`:
```
9037631196@zealchat.phone
```

### Phone Format (Firestore)
```
+234{9-digit-number}
```

For `09037631196`:
```
+2349037631196
```

### Firestore Collections Structure

```
firestore/
├── users/
│   └── {userId}/
│       ├── email: "9037631196@zealchat.phone"
│       ├── phone_number: "+2349037631196"
│       ├── kyc_step_1_completed: true
│       └── ...
│
└── profiles/
    └── {userId}/
        ├── username: "testuser"
        ├── full_name: "Test User"
        ├── phone_number: "+2349037631196"
        ├── phone_verified: true
        └── ...
```

---

## Troubleshooting

### "Email already in use"
**Problem**: The email already exists in Firebase

**Solution**:
1. Delete the existing user from Firebase Console
2. Wait a few seconds
3. Try creating again
4. Or use a different phone number

### "User created but can't login"
**Problem**: Missing Firestore documents

**Solution**:
1. Check if `users/{userId}` document exists
2. Check if `profiles/{userId}` document exists
3. Recreate missing documents
4. Clear app cache and try again

### "Login works but shows onboarding"
**Problem**: KYC not marked as complete

**Solution**:
1. Go to Firestore `users/{userId}`
2. Add field: `kyc_step_1_completed: true`
3. Clear app cache
4. Logout and login again

### Firebase Auth credentials don't match
**Problem**: Using wrong email/password format

**Solution**:
1. Use format: `{digits}@zealchat.phone`
2. Use password you set in Firebase (not auto-generated)
3. Check Firebase Console for exact credentials

---

## Converting OTP Account to Test Account

If you created an account via OTP flow and want to test login:

1. Get the **User ID** from the user
2. Create `profiles` and `users` documents (if missing)
3. Set `kyc_step_1_completed: true`
4. Get the generated email: `{phoneDigits}@zealchat.phone`
5. If you forgot the password, delete user and recreate with new password

---

## Testing Different Scenarios

### Test Scenario 1: New User Registration
1. Create user manually as above
2. Set `kyc_step_1_completed: false`
3. Login should show onboarding flow
4. Complete onboarding to proceed

### Test Scenario 2: Existing User Login
1. Create user as above
2. Set `kyc_step_1_completed: true`
3. Login should go directly to home screen

### Test Scenario 3: Admin User
1. Create user as above
2. Set `is_admin: true` in `users` collection
3. User should see admin features/dashboard

### Test Scenario 4: Suspended User
1. Create user as above
2. Set `is_suspended: true` in `users` collection
3. Logout and login should be blocked or show suspension message

---

## Batch Creating Multiple Test Accounts

To create multiple test accounts quickly:

**Using Dart script:**
```bash
dart run scripts/create_test_user.dart
# Enter: 09037631196, testuser1, Test User 1

dart run scripts/create_test_user.dart
# Enter: 08012345678, testuser2, Test User 2

dart run scripts/create_test_user.dart
# Enter: 07012345678, testuser3, Test User 3
```

**Using Firebase Console:**
1. Repeat steps in "Option 2" for each user
2. Use different phone numbers each time

---

## References

- [Firebase Console](https://console.firebase.google.com)
- [Firebase Authentication](https://firebase.google.com/docs/auth)
- [Cloud Firestore](https://firebase.google.com/docs/firestore)
