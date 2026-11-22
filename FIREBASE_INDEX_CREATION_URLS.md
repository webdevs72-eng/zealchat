# Firebase Index Creation URLs

## Required Indexes for Admin Pages

The following Firestore indexes need to be created to enable the admin functionality. Click each URL to create the index automatically in Firebase Console.

### 1. Merchants - Approval Status Pending Index
```
https://console.firebase.google.com/v1/r/project/flutterpay-b3e07/firestore/indexes?create_composite=ClJwcm9qZWN0cy9mbHV0dGVycGF5LWIzZTA3L2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9tZXJjaGFudHMvaW5kZXhlcy9fEAEaEwoPYXBwcm92YWxfc3RhdHVzEAEaDgoKY3JlYXRlZF9hdBACGgwKCF9fbmFtZV9fEAI
```

**Fields:**
- Collection: `merchants`
- Filter: `approval_status == "pending"`
- Sort: `-created_at`, `-__name__`

---

### 2. Merchants - Approval Status Approved Index
```
https://console.firebase.google.com/v1/r/project/flutterpay-b3e07/firestore/indexes?create_composite=ClJwcm9qZWN0cy9mbHV0dGVycGF5LWIzZTA3L2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9tZXJjaGFudHMvaW5kZXhlcy9fEAEaEwoPYXBwcm92YWxfc3RhdHVzEAEaDgoKY3JlYXRlZF9hdBACGgwKCF9fbmFtZV9fEAI
```

**Fields:**
- Collection: `merchants`
- Filter: `approval_status == "approved"`
- Sort: `-created_at`, `-__name__`

---

### 3. Merchants - Approval Status Rejected Index
```
https://console.firebase.google.com/v1/r/project/flutterpay-b3e07/firestore/indexes?create_composite=ClJwcm9qZWN0cy9mbHV0dGVycGF5LWIzZTA3L2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9tZXJjaGFudHMvaW5kZXhlcy9fEAEaEwoPYXBwcm92YWxfc3RhdHVzEAEaDgoKY3JlYXRlZF9hdBACGgwKCF9fbmFtZV9fEAI
```

**Fields:**
- Collection: `merchants`
- Filter: `approval_status == "rejected"`
- Sort: `-created_at`, `-__name__`

---

## How to Create These Indexes

### Option 1: Auto-Create (Easiest)
1. Copy each URL above
2. Paste into your browser
3. Firebase Console will open and automatically prompt you to create the index
4. Click "Create Index"
5. Wait for index to finish building (usually 1-2 minutes)

### Option 2: Manual Creation
1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select project: `flutterpay-b3e07`
3. Navigate to **Firestore Database** → **Indexes** tab
4. Click **Create Index**
5. Fill in:
   - **Collection ID:** `merchants`
   - **Add field:** `approval_status` (Ascending)
   - **Add field:** `created_at` (Descending)
   - **Add field:** `__name__` (Descending)
6. Click **Create Index**
7. Repeat for each approval_status filter (pending, approved, rejected)

---

## Why These Indexes Are Needed

When you query Firestore with:
- Multiple filters (WHERE clauses)
- Combined with sorting (ORDER BY)

Firestore requires a **composite index** to efficiently retrieve results. Without these indexes, queries fail with the error:
```
FAILED_PRECONDITION: The query requires an index
```

The admin pages are filtering merchants by `approval_status` and sorting by `created_at`, which triggers this requirement.

---

## Status of Queries Waiting for Indexes

The following admin queries are currently blocked and will work once indexes are created:

✗ **Pending Merchants** - Waiting for index with `approval_status=pending`
✗ **Approved Merchants** - Waiting for index with `approval_status=approved`  
✗ **Rejected Merchants** - Waiting for index with `approval_status=rejected`

Once you create the indexes, these queries will immediately start working.

---

## Next Steps

1. Open each URL in a browser (or use Firebase Console manually)
2. Create all three composite indexes
3. Wait for "Index building" to complete (status will show in Firebase Console)
4. Return to the app and refresh the admin pages
5. Merchants will now load correctly

---

## Expected Firestore Query

The queries that need these indexes look like:

```dart
// Query 1: Pending merchants
merchants
  .where('approval_status', isEqualTo: 'pending')
  .orderBy('created_at', descending: true)
  .orderBy('__name__', descending: true)

// Query 2: Approved merchants
merchants
  .where('approval_status', isEqualTo: 'approved')
  .orderBy('created_at', descending: true)
  .orderBy('__name__', descending: true)

// Query 3: Rejected merchants
merchants
  .where('approval_status', isEqualTo: 'rejected')
  .orderBy('created_at', descending: true)
  .orderBy('__name__', descending: true)
```

All three require the same composite index structure with different `approval_status` values.

---

Generated: September 10, 2026  
Project: flutterpay-b3e07  
Platform: ZealChat Flutter
