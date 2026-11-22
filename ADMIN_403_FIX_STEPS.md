# Admin 403 Error - Direct Fix Steps

## ✅ Cloud Functions ARE Deployed
Your `getDashboardStats` function is running on Firebase.

## ❌ The Problem
The function logs show: **"User does not have admin privileges"**

This means the function **cannot find** your admin document in Firestore.

---

## 🔍 Step 1: Verify Your Admin Document

1. Open Firebase Console: https://console.firebase.google.com
2. Select project: **flutterpay-b3e07**
3. Go to **Firestore Database**
4. Look for the **`admins`** collection (plural, not singular)
5. Check if you have a document with your user ID

### What to Check:
- ✅ Collection name is `admins` (not `admin`)
- ✅ Document ID matches your logged-in user ID: `pgYn5YwCFphwp0Rw1sY6BDwNfLs1`
- ✅ Document has `is_active: true`
- ✅ Document has `role: "super_admin"`

---

## 🔍 Step 2: Verify Your User ID

The user ID in your browser console shows: `pgYn5YwCFphwp0Rw1sY6BDwNfLs1`

**Make sure this EXACTLY matches the document ID in Firestore!**

To double-check your current user ID:
1. Open browser DevTools (F12)
2. Go to Console tab
3. Look for logs that say "User: pgYn5YwCFphwp0Rw1sY6BDwNfLs1"
4. Or check Application → Local Storage → look for auth data

---

## 🔧 Step 3: Create/Fix Admin Document

### Option A: Via Fireb ase Console (Recommended)

1. Go to Firestore Database in Firebase Console
2. Navigate to **`admins`** collection
   - If collection doesn't exist, create it
3. Click **"Add Document"**
4. **Document ID**: `pgYn5YwCFphwp0Rw1sY6BDwNfLs1`
5. Add these fields:

```
Field               Type        Value
─────────────────────────────────────────────────────
uid                 string      pgYn5YwCFphwp0Rw1sY6BDwNfLs1
email               string      your-email@example.com
full_name           string      abul
role                string      super_admin
permissions         array       ["all"]
is_active           boolean     true
created_at          timestamp   (now)
updated_at          timestamp   (now)
```

6. Click **Save**

### Option B: Via Settings Button

1. Go to app → Profile → Settings
2. Click "Make Me Admin" button
3. Wait for success message
4. Check Firestore to verify document was created

---

## 🔧 Step 4: Update User Document

Also update your user document:

1. Go to **`users`** collection in Firestore
2. Find document: `pgYn5YwCFphwp0Rw1sY6BDwNfLs1`
3. Add/update these fields:

```
is_admin        boolean     true
admin_role      string      super_admin
```

---

## 🔄 Step 5: Refresh Everything

After creating/fixing the admin document:

1. **Logout** from the app
2. **Close all browser tabs** of your app
3. **Clear browser cache**:
   - Chrome: F12 → Application → Clear storage → Clear site data
4. **Reopen app** and **login again**
5. **Go to Profile → Admin Dashboard**

---

## 🐛 Still Not Working?

### Check Firestore Rules

Make sure your Firestore rules allow reading the `admins` collection:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // ... other rules
    
    match /admins/{adminId} {
      allow read: if request.auth != null;
      allow write: if false;  // Only via Cloud Functions
    }
  }
}
```

### Check Function Logs Again

After fixing:

```bash
firebase functions:log
```

Look for the `getDashboardStats` entries. You should see successful executions instead of "permission-denied" errors.

---

## ✅ Success Indicators

You'll know it's fixed when:
1. No 403 errors in browser console
2. Admin dashboard loads with statistics
3. Function logs show successful executions
4. You can see transaction counts, revenue, etc.

---

## 📋 Quick Checklist

- [ ] Admin document exists in `/admins/{userId}` collection
- [ ] Document ID matches your logged-in user ID exactly
- [ ] Document has `is_active: true` and `role: "super_admin"`
- [ ] User document has `is_admin: true`
- [ ] Logged out and logged back in
- [ ] Browser cache cleared
- [ ] Hard refresh done (Ctrl + Shift + R)
- [ ] Admin Dashboard button clicked

---

## 💡 Why This Happens

Common mistakes:
1. **Wrong collection name**: Created in `admin` instead of `admins`
2. **Wrong document ID**: Doesn't match logged-in user
3. **Missing fields**: Document doesn't have required fields
4. **Cached auth token**: Old authentication before admin was created
5. **Different user**: Logged in as different user than admin document

The function code checks:
```typescript
const adminDoc = await admin
  .firestore()
  .collection('admins')  // ← Must be this collection
  .doc(userId)           // ← Must match your user ID
  .get();

if (!adminDoc.exists) {  // ← This is failing for you
  throw new functions.https.HttpsError(
    'permission-denied',
    'User does not have admin privileges.'
  );
}
```

Fix the Firestore document and it will work!

