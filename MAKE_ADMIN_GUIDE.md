# Make User Admin Guide

There are **two ways** to make a user an admin in ZealChat:

---

## ✅ Method 1: Via Settings Screen Button (Easiest)

### Steps:
1. **Login** to the app as the user you want to make admin
2. Go to **Profile Tab** → Click **Settings** (gear icon)
3. Scroll down to the **"Admin Access"** section
4. Click **"Make Me Admin"** button
5. Wait for the success message: **"✅ You are now an admin!"**
6. **Refresh the page** or restart the app
7. Now you can access the **Admin Dashboard** from the Profile tab

### What This Does:
- ✅ Creates an admin document in `/admins` collection
- ✅ Sets `is_admin: true` in your user document
- ✅ Gives you `super_admin` role with all permissions
- ❌ Does NOT create test data (stores, products, etc.)

---

## ✅ Method 2: Via Terminal Script

### Prerequisites:
- Firebase CLI installed and logged in: `firebase login`
- Node.js installed

### Steps:

#### 1. Get the User ID
First, find the user's Firebase UID. You can:
- Check browser console logs (look for `uid` in the logs)
- Or check Firebase Console → Authentication → Users
- Example: `pgYn5YwCFphwp0Rw1sY6BDwNfLs1`

#### 2. Run the Script
```bash
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter

# Make user admin
node functions/scripts/make-admin.js <USER_ID>

# Example:
node functions/scripts/make-admin.js pgYn5YwCFphwp0Rw1sY6BDwNfLs1
```

#### 3. Expected Output
```
🔧 Making user pgYn5YwCFphwp0Rw1sY6BDwNfLs1 an admin...
✅ Found user: abul (abul@example.com)
✅ Admin document created in /admins collection
✅ User document updated with admin flag

🎉 SUCCESS! User is now a full admin with all privileges.
   They can now access the Admin Dashboard.
```

### What This Does:
- ✅ Creates admin document in `/admins/{userId}` with:
  - `role: "super_admin"`
  - `permissions: ["all"]`
  - `is_active: true`
- ✅ Updates user document with `is_admin: true`
- ❌ Does NOT create test data

---

## 🔍 Verify Admin Status

### Option A: Check Firestore Console
1. Open Firebase Console → Firestore Database
2. Check `/admins` collection
3. Look for document with your user ID
4. Should have `role: "super_admin"` and `is_active: true`

### Option B: Check in App
1. Login to the app
2. Go to Profile Tab
3. You should see **"Admin"** section with **"Admin Dashboard"** button
4. Click it - you should see the admin dashboard with stats

---

## 🚨 Troubleshooting

### Script Hangs or Times Out
The script might take time to initialize Firebase. Try:
```bash
# Set Firebase project explicitly
firebase use <your-project-id>

# Then run script again
node functions/scripts/make-admin.js <USER_ID>
```

### "User not found" Error
- Make sure the user ID is correct
- Check that the user exists in Firebase Authentication
- Verify the user has a document in `/users` collection

### Still Getting 403 on Admin Dashboard
1. **Refresh the page** completely (Ctrl+Shift+R)
2. **Logout and login again**
3. **Clear browser cache** (Chrome DevTools → Application → Clear storage)
4. Check Firestore rules allow admin access to admin endpoints

---

## 📝 Admin Document Structure

When you create an admin, this document is created in `/admins/{userId}`:

```json
{
  "uid": "pgYn5YwCFphwp0Rw1sY6BDwNfLs1",
  "email": "abul@example.com",
  "full_name": "abul",
  "role": "super_admin",
  "permissions": ["all"],
  "is_active": true,
  "created_at": "2026-09-26T12:00:00Z",
  "updated_at": "2026-09-26T12:00:00Z"
}
```

And your user document is updated:
```json
{
  // ... existing fields
  "is_admin": true,
  "admin_role": "super_admin",
  "updated_at": "2026-09-26T12:00:00Z"
}
```

---

## 🎯 What Admins Can Access

Once you're an admin, you can:

✅ **Admin Dashboard** (`/admin/bill-dashboard`)
- View transaction statistics
- Monitor system health
- See recent transactions
- Access revenue/profit reports

✅ **StroWallet Configuration** (`/admin/strowallet-config`)
- Manage API keys
- Configure profit margins

✅ **Profit Settings** (`/admin/profit-settings`)
- Set profit percentages per category

✅ **Transaction Monitoring** (`/admin/transactions`)
- View all bill payment transactions
- Filter by status, category, date

✅ **User Management** (`/admin/bill-users`)
- View all users
- Manage user accounts

✅ **System Health** (`/admin/health`)
- Check API status
- View error logs

✅ **Activity Logs** (`/admin/logs`)
- Audit admin actions
- Track system events

---

## 🔐 Security Note

**Super Admin** has access to everything. For production:
- Use role-based access: `admin`, `moderator`, `support`
- Limit `super_admin` role to 1-2 trusted users
- Set specific permissions instead of `["all"]`
- Enable audit logging for admin actions

