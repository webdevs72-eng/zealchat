# Create Test User - Manual Setup (No Code Needed)

## Fastest Method: Firebase Console (5 minutes)

### Step 1: Create Firebase Auth User

1. Open [Firebase Console](https://console.firebase.google.com)
2. Select your **ZealChat** project
3. Go to **Authentication** (left menu)
4. Click **Users** tab
5. Click **+ Create user** button
6. Fill in:
   - **Email**: `9037631196@zealchat.phone`
   - **Password**: `Test@12345` (or any password you prefer)
7. Click **Create user**
8. **Copy the User ID** (long string like `aB1cD2eF3gH4...`)

✅ Auth user created

---

### Step 2: Create Firestore Profile Document

1. Go to **Firestore Database** (left menu)
2. Click on `profiles` collection
3. Click **+ Add document**
4. Enter ID: Paste the **User ID** from Step 1
5. Click **Auto-ID** is deselected, make sure you use the User ID
6. Add these fields (click + for each):

| Field Name | Type | Value |
|---|---|---|
| `username` | string | `testuser` |
| `full_name` | string | `Test User` |
| `phone_number` | string | `+2349037631196` |
| `phone_verified` | boolean | `true` |
| `avatar_url` | string | (leave empty) |
| `bio` | string | (leave empty) |
| `is_merchant` | boolean | `false` |
| `is_online` | boolean | `true` |
| `created_at` | timestamp | Server timestamp |
| `updated_at` | timestamp | Server timestamp |
| `last_seen_at` | timestamp | Server timestamp |

7. Click **Save**

✅ Profile created

---

### Step 3: Create Firestore User Document

1. Go to `users` collection
2. Click **+ Add document**
3. Enter ID: Same **User ID** from Step 1
4. Add these fields:

| Field Name | Type | Value |
|---|---|---|
| `email` | string | `9037631196@zealchat.phone` |
| `phone_number` | string | `+2349037631196` |
| `is_admin` | boolean | `false` |
| `is_suspended` | boolean | `false` |
| `role` | string | `user` |
| `kyc_step_1_completed` | boolean | `true` |
| `created_at` | timestamp | Server timestamp |
| `updated_at` | timestamp | Server timestamp |

5. Click **Save**

✅ User document created

---

## Now Test Login

### In Your App:

1. Open ZealChat app
2. Go to **Login** screen
3. Enter:
   - **Email**: `9037631196@zealchat.phone`
   - **Password**: `Test@12345` (same as Step 1)
4. Click **Login**
5. Should go directly to **Home screen** ✅

---

## Visual Guide

### Firebase Console Locations

```
Firebase Console
├─ Authentication
│  └─ Users Tab
│     └─ Create user button
│
└─ Firestore Database
   ├─ profiles collection
   │  └─ Add document (User ID)
   │
   └─ users collection
      └─ Add document (User ID)
```

---

## Troubleshooting

### "Email already in use"
- Delete the old user from Firebase Console
- Wait 5 seconds
- Create new one

### Can't find collections
- Go to **Firestore Database**
- Collections appear after first document is created
- If empty, collections might not show - just click collection name and add document

### Login fails
**Check:**
1. Email format: `9037631196@zealchat.phone` (with @zealchat.phone)
2. Password matches what you set (not auto-generated)
3. Both `users` and `profiles` documents exist in Firestore
4. User ID is the same in both collections

### Shows onboarding after login
- Set `kyc_step_1_completed: true` in `users` collection
- Or go through onboarding normally

---

## If You Want Multiple Test Users

Repeat Steps 1-3 with different phone numbers:

**User 2:**
- Email: `8012345678@zealchat.phone`
- Phone: `+2348012345678`
- Username: `testuser2`

**User 3:**
- Email: `7012345678@zealchat.phone`
- Phone: `+2347012345678`
- Username: `testuser3`

This lets you test conversations between multiple accounts!

---

## Reference

### Email Template
```
{10-digit-phone}@zealchat.phone
```

For `09037631196`: `9037631196@zealchat.phone`

### Phone Template (Firestore)
```
+234{9-digit-phone}
```

For `09037631196`: `+2349037631196`

---

## What Each Collection Does

### `profiles` Collection
Stores user profile information:
- Username, full name
- Profile picture URL
- Bio, merchant status
- Online status

### `users` Collection
Stores user account information:
- Email, phone number
- Admin/suspension status
- Role (user/merchant/admin)
- KYC completion status

---

## Next Steps

1. ✅ Create test user (follow steps above)
2. ✅ Login in app
3. ✅ Explore features
4. ✅ Create another user to test chats
5. ✅ When ready: Fund SendChamp (₦1,000+) for OTP testing

---

## Still Having Issues?

1. **Clear app cache**: Settings → Apps → ZealChat → Storage → Clear Cache
2. **Restart app**
3. **Check Firestore rules**: Make sure `users` and `profiles` are readable
4. **Check Firebase Console**: Confirm both documents exist

---

## Quick Reference Card

| Item | Value |
|---|---|
| **Firebase URL** | https://console.firebase.google.com |
| **Email Format** | `{phone}@zealchat.phone` |
| **Phone Format** | `+234{phone}` |
| **Your Email** | `9037631196@zealchat.phone` |
| **Your Phone** | `+2349037631196` |
| **Your Password** | `Test@12345` |
| **Username** | `testuser` |
| **Full Name** | `Test User` |
