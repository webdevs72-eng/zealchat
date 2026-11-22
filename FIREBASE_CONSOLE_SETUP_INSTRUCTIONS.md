# Firebase Console Setup Instructions

**Project:** flutterpay-b3e07
**Package:** com.zealchat.com

---

## ✅ TASK #2: Fix Firestore Security Rules

### Why this matters:
Firestore is currently blocking write access during registration because security rules are too restrictive.

### Steps to fix:

1. **Go to Firebase Console:**
   - Open https://console.firebase.google.com
   - Select project: **flutterpay-b3e07**

2. **Navigate to Firestore:**
   - Left sidebar → **Firestore Database**
   - Click **Rules** tab at the top

3. **Replace ALL rules with this:**

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Allow authenticated users to create and access their own user data
    match /users/{uid} {
      allow create: if request.auth.uid == uid;
      allow read, update: if request.auth.uid == uid;
    }
    
    match /profiles/{uid} {
      allow create: if request.auth.uid == uid;
      allow read: if true;  // Public profiles
      allow update: if request.auth.uid == uid;
    }
    
    // Conversations
    match /conversations/{convId} {
      allow read: if request.auth.uid in resource.data.participant_ids;
      allow create: if request.auth.uid != null;
      allow update: if request.auth.uid in resource.data.participant_ids;
      
      // Messages and subcollections
      match /{document=**} {
        allow read: if request.auth.uid in get(/databases/$(database)/documents/conversations/$(convId)).data.participant_ids;
        allow create, update: if request.auth.uid != null;
      }
    }
    
    // User conversations
    match /users/{uid}/conversations/{convId} {
      allow read, write: if request.auth.uid == uid;
    }
    
    // Products (public read)
    match /products/{prodId} {
      allow read: if true;
      allow create, update, delete: if request.auth.uid != null;
    }
    
    // Orders
    match /orders/{orderId} {
      allow read: if request.auth.uid == resource.data.user_id || request.auth.uid == resource.data.merchant_id;
      allow create: if request.auth.uid == request.resource.data.user_id;
      allow update: if request.auth.uid == resource.data.user_id || request.auth.uid == resource.data.merchant_id;
    }
    
    // Wallet
    match /wallet/{walletId} {
      allow read, update: if request.auth.uid == resource.data.user_id;
      allow create: if request.auth.uid != null;
    }
    
    // Transactions
    match /transactions/{txnId} {
      allow read: if request.auth.uid == resource.data.user_id;
      allow create: if request.auth.uid != null;
    }
    
    // Other collections - public read, authenticated write
    match /categories/{catId} {
      allow read: if true;
    }
    
    match /merchants/{merchantId} {
      allow read: if true;
      allow create, update: if request.auth.uid == merchantId;
    }
    
    match /reviews/{reviewId} {
      allow read: if true;
      allow create: if request.auth.uid == request.resource.data.reviewer_id;
      allow update: if request.auth.uid == resource.data.reviewer_id;
    }
    
    match /coupons/{couponId} {
      allow read: if true;
    }
    
    match /call_history/{callId} {
      allow read: if request.auth.uid == resource.data.initiator_id || request.auth.uid == resource.data.receiver_id;
      allow create: if request.auth.uid != null;
    }
    
    // Deny everything else by default
    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

4. **Click "Publish"** button
   - Confirm the update

5. **Verify:** You should see "Published" status

---

## ✅ TASK #3: Enable Email/Password Authentication

### Steps:

1. **In Firebase Console, go to:**
   - Left sidebar → **Authentication**
   - Click **Sign-in method** tab

2. **Look for "Email/Password":**
   - Should see it in the list of sign-in providers
   - If it shows a **red X or "Disabled"** → Click to enable it
   - If it shows a **green checkmark** → Already enabled ✓

3. **If enabling:**
   - Click "Email/Password"
   - Toggle **ON** (enable both "Email/Password" options)
   - Click **Save**

4. **Verify:**
   - Should show green checkmark next to "Email/Password"

---

## ✅ TASK #4: Verify google-services.json

### Check file location:
```
android/app/google-services.json
```

### File should contain:

```json
{
  "project_info": {
    "project_number": "432926245490",
    "project_id": "flutterpay-b3e07",
    "storage_bucket": "flutterpay-b3e07.appspot.com"
  },
  "client": [
    {
      "client_info": {
        "mobilesdk_app_id": "1:432926245490:android:fba84983052eac8928b8eb",
        "android_client_info": {
          "package_name": "com.zealchat.com"
        }
      },
      "api_key": [
        {
          "current_key": "AIzaSyB4rA9Q7MYG7v5h-epKk10jUvNzYdLpPSI"
        }
      ]
    }
  ],
  "configuration_version": "1"
}
```

### Key things to verify:
- [ ] `project_id` = `flutterpay-b3e07`
- [ ] `package_name` = `com.zealchat.com`
- [ ] `mobilesdk_app_id` contains `fba84983052eac8928b8eb` (zealchat app)
- [ ] File is in: `android/app/google-services.json`

---

## 📋 Verification Checklist

After completing the above, verify in Firebase Console:

### Authentication:
- [ ] Go to Authentication → Users
- [ ] Try creating a test account
- [ ] User should appear in the list

### Firestore:
- [ ] Go to Firestore Database → Data
- [ ] You should see these collections:
  - [ ] `users`
  - [ ] `profiles`
  - [ ] Other collections (products, orders, etc.)
- [ ] New user documents should be created when registering

---

## 🧪 Testing After Setup

1. **Rebuild the APK:**
   ```bash
   flutter clean
   flutter build apk --release
   ```

2. **Test Registration:**
   - Install APK on device/emulator
   - Go to Register screen
   - Fill in form with test data:
     - Full Name: Test User
     - Username: testuser123
     - Email: test@example.com
     - Password: Test@123456
   - Click "Create Account"

3. **Check Logs:**
   - Look for "SIGNUP SUCCESS" message
   - Should show "✓ Auth user created: [UID]"
   - Should show "✓ Firestore users document created"
   - Should show "✓ Firestore profiles document created"

4. **Verify in Firebase Console:**
   - Authentication → Users: Test user should appear
   - Firestore → Data:
     - `users/[uid]` document should exist
     - `profiles/[uid]` document should exist

---

## ⚠️ Common Issues & Fixes

| Issue | Cause | Fix |
|-------|-------|-----|
| "Permission denied" | Security rules too restrictive | Apply rules above |
| "User creation failed" | Email/Password not enabled | Enable in Auth settings |
| No user appears in Auth | Google-services.json wrong | Verify package_name matches |
| Firestore docs not created | Rules blocking writes | Check rules allow `create` |
| "Invalid API key" | google-services.json corrupted | Replace with correct version |

---

## 📞 If Still Having Issues

1. **Check app logs in device:**
   ```bash
   adb logcat | grep -i "firebase\|zealchat\|auth"
   ```

2. **Look for error pattern:**
   - "========== SIGNUP START =========="
   - "Step 1: Creating Firebase Auth user..."
   - Check where it fails

3. **Share the error code and message** so I can help debug

---

**Next:** After completing these 3 tasks in Firebase Console, we'll rebuild and test!
