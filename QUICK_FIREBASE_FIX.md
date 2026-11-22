# Quick Firebase Fix - Do These 2 Things

## 🚀 You MUST do these 2 steps in Firebase Console RIGHT NOW:

---

## STEP 1: Fix Firestore Security Rules (2 minutes)

1. Open: https://console.firebase.google.com
2. Select project: **flutterpay-b3e07**
3. Left sidebar → **Firestore Database**
4. Click **Rules** tab
5. **Delete all existing rules**
6. **Copy and paste THIS:**

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid} {
      allow create: if request.auth.uid == uid;
      allow read, update: if request.auth.uid == uid;
    }
    match /profiles/{uid} {
      allow create: if request.auth.uid == uid;
      allow read: if true;
      allow update: if request.auth.uid == uid;
    }
    match /conversations/{convId} {
      allow read: if request.auth.uid in resource.data.participant_ids;
      allow create: if request.auth.uid != null;
      allow update: if request.auth.uid in resource.data.participant_ids;
      match /{document=**} {
        allow read: if request.auth.uid in get(/databases/$(database)/documents/conversations/$(convId)).data.participant_ids;
        allow create, update: if request.auth.uid != null;
      }
    }
    match /users/{uid}/conversations/{convId} {
      allow read, write: if request.auth.uid == uid;
    }
    match /products/{prodId} {
      allow read: if true;
      allow create, update, delete: if request.auth.uid != null;
    }
    match /orders/{orderId} {
      allow read: if request.auth.uid == resource.data.user_id || request.auth.uid == resource.data.merchant_id;
      allow create: if request.auth.uid == request.resource.data.user_id;
      allow update: if request.auth.uid == resource.data.user_id || request.auth.uid == resource.data.merchant_id;
    }
    match /wallet/{walletId} {
      allow read, update: if request.auth.uid == resource.data.user_id;
      allow create: if request.auth.uid != null;
    }
    match /transactions/{txnId} {
      allow read: if request.auth.uid == resource.data.user_id;
      allow create: if request.auth.uid != null;
    }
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
    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

7. Click **PUBLISH** button
8. Wait for "Published" confirmation ✓

---

## STEP 2: Enable Email/Password Auth (1 minute)

1. Still in Firebase Console
2. Left sidebar → **Authentication**
3. Click **Sign-in method** tab
4. Find **"Email/Password"** in the list
5. If it shows red X or "Disabled":
   - Click on it
   - Toggle **ON**
   - Click **SAVE**
6. Should now show **GREEN checkmark** ✓

---

## ✅ Done!

Once you complete these 2 steps, let me know and we'll:
1. Rebuild the APK
2. Test registration
3. Verify logs show success

**Estimated time: 5 minutes total**

---

## ❓ Need Help?

If you can't find something:
- Firestore Rules: https://console.firebase.google.com → Select flutterpay-b3e07 → Firestore Database → Rules
- Authentication: https://console.firebase.google.com → Select flutterpay-b3e07 → Authentication → Sign-in method

**Let me know when you've completed both steps!**
