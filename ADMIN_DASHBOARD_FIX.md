# Admin Dashboard 403 Error - Complete Fix Guide

## Problem
You created the admin document in Firestore, but the admin dashboard still returns **403 Forbidden** errors.

## Root Cause
The **Cloud Functions haven't been deployed** to Firebase. The web app is trying to call functions that either:
1. Don't exist on the server yet
2. Are running old code without your admin document

## ✅ Solution: Deploy Cloud Functions

### Step 1: Verify Your Admin Document in Firestore

First, let's make sure your admin document exists:

1. Open Firebase Console: https://console.firebase.google.com
2. Select your project (`flutterpay-b3e07`)
3. Go to **Firestore Database**
4. Check if you have a document at:
   - Collection: `admins`
   - Document ID: `pgYn5YwCFphwp0Rw1sY6BDwNfLs1`

Your document should look like:
```json
{
  "uid": "pgYn5YwCFphwp0Rw1sY6BDwNfLs1",
  "email": "your-email@example.com",
  "full_name": "abul",
  "role": "super_admin",
  "permissions": ["all"],
  "is_active": true,
  "created_at": "2026-09-26T...",
  "updated_at": "2026-09-26T..."
}
```

Also check your user document at:
- Collection: `users`
- Document ID: `pgYn5YwCFphwp0Rw1sY6BDwNfLs1`

Should have:
```json
{
  // ... existing fields
  "is_admin": true,
  "admin_role": "super_admin"
}
```

---

### Step 2: Deploy Cloud Functions

```bash
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter

# Login to Firebase (if not already)
firebase login

# Set the project
firebase use flutterpay-b3e07

# Deploy ALL Cloud Functions
firebase deploy --only functions

# OR deploy only the admin function
firebase deploy --only functions:getDashboardStats
```

**Expected Output:**
```
✔  Deploy complete!

Functions URL (getDashboardStats):
https://us-central1-flutterpay-b3e07.cloudfunctions.net/getDashboardStats
```

**⏱️ This will take 2-5 minutes.**

---

### Step 3: Clear Browser Cache & Reload

After deployment:

1. **Hard refresh** your browser: `Ctrl + Shift + R` (Windows) or `Cmd + Shift + R` (Mac)
2. **Clear browser cache**:
   - Chrome: DevTools (F12) → Application → Clear storage → Clear site data
3. **Logout and login again** to get fresh authentication tokens

---

### Step 4: Test Admin Dashboard

1. Go to your app
2. Navigate to **Profile Tab**
3. Click **"Admin Dashboard"** button
4. You should now see the dashboard with stats

---

## 🔍 Troubleshooting

### Error: "Firebase CLI not found"
```bash
npm install -g firebase-tools
firebase login
```

### Error: "You don't have permission to deploy"
- Make sure you're logged in with an account that has access to the project
- Check that you're the project owner in Firebase Console → Project Settings → Users and permissions

### Error: "Functions deployment failed"
```bash
# Install dependencies first
cd functions
npm install
cd ..

# Try deploying again
firebase deploy --only functions
```

### Still Getting 403 After Deployment?

1. **Check Firebase Functions logs:**
   ```bash
   firebase functions:log
   ```

2. **Or check in Firebase Console:**
   - Go to Firebase Console → Functions
   - Click on `getDashboardStats`
   - Check the "Logs" tab
   - Look for errors related to your user ID

3. **Verify the function is checking the right collection:**
   - The function checks `/admins/{userId}`
   - Make sure your document is in the `admins` collection (not `admin`)

4. **Test the function directly:**
   Create a test script `test-admin-function.js`:
   ```javascript
   const admin = require('firebase-admin');
   const serviceAccount = require('./service-account-key.json');

   admin.initializeApp({
     credential: admin.credential.cert(serviceAccount)
   });

   const db = admin.firestore();

   async function testAdmin() {
     const userId = 'pgYn5YwCFphwp0Rw1sY6BDwNfLs1';
     
     const adminDoc = await db.collection('admins').doc(userId).get();
     
     if (adminDoc.exists) {
       console.log('✅ Admin document exists:', adminDoc.data());
     } else {
       console.log('❌ Admin document NOT found');
     }

     const userDoc = await db.collection('users').doc(userId).get();
     
     if (userDoc.exists) {
       const data = userDoc.data();
       console.log('✅ User document exists');
       console.log('   is_admin:', data.is_admin);
       console.log('   admin_role:', data.admin_role);
     } else {
       console.log('❌ User document NOT found');
     }

     process.exit(0);
   }

   testAdmin();
   ```

   Run it:
   ```bash
   node test-admin-function.js
   ```

---

## 🚀 Quick Fix Alternative: Test Without Cloud Functions

If you can't deploy Cloud Functions right now, you can temporarily modify the admin dashboard to work without them:

1. Open `lib/features/admin/screens/admin_dashboard_home_screen.dart`
2. Find where `getDashboardStats` is called
3. Comment it out and use mock data for testing

But **this is only for testing** - you'll need to deploy functions for production.

---

## 📝 What Cloud Functions You Need to Deploy

For full admin dashboard functionality:

```bash
# Deploy all admin functions
firebase deploy --only functions:getDashboardStats
firebase deploy --only functions:getTransactionReports  
firebase deploy --only functions:checkStroWalletBalance
```

Or deploy everything at once:
```bash
firebase deploy --only functions
```

---

## ✅ Success Checklist

After following these steps, verify:

- [ ] Admin document exists in Firestore `/admins/{userId}`
- [ ] User document has `is_admin: true`
- [ ] Cloud Functions are deployed (check Firebase Console → Functions)
- [ ] Browser cache cleared and hard refresh done
- [ ] Logged out and logged back in
- [ ] Admin Dashboard loads without 403 errors
- [ ] Can see transaction statistics
- [ ] Can navigate to other admin screens

---

## 💡 Why This Happened

The settings button creates the admin document in Firestore, but the admin dashboard makes calls to **Cloud Functions** (serverless backend code) that check this document. These functions need to be deployed to Firebase servers to work - they don't run locally in your browser.

Think of it like this:
- ✅ **Firestore data** (your admin document) = Database ✓ Working
- ❌ **Cloud Functions** = Server code ✗ Not deployed yet

Once you deploy the functions, the server will be able to check your admin document and return the dashboard data.

