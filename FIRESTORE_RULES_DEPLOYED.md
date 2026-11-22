# Firestore Rules - Deployed Summary

## ✅ Deployed Rules for Webhook Collections

### 1. `webhook_events` Collection
```javascript
match /webhook_events/{eventId} {
  allow read: if isAdmin();
  allow write: if false; // Only Cloud Functions
}
```
- **Purpose**: Successfully processed webhook events (audit trail)
- **Read**: Admins only
- **Write**: Cloud Functions only

---

### 2. `unsupported_webhook_responses` Collection ⭐ NEW
```javascript
match /unsupported_webhook_responses/{docId} {
  allow read: if isAdmin();
  allow write: if false; // Only Cloud Functions
}
```
- **Purpose**: Failed/unrecognized webhooks for debugging
- **Read**: Admins only
- **Write**: Cloud Functions only

---

## Deployment Status

**Command**: `firebase deploy --only firestore:rules`

**Result**: ✅ Successfully deployed

**Timestamp**: 2026-10-10

**Compilation**: 
- ✅ No errors
- ⚠️ Minor warnings (unused functions - safe to ignore)

---

## Access Control

### `isAdmin()` Helper Function
```javascript
function isAdmin() {
  return isAuthenticated() && (
    get(/databases/$(database)/documents/users/$(request.auth.uid)).data.is_admin == true ||
    exists(/databases/$(database)/documents/admins/$(request.auth.uid))
  );
}
```

Checks:
1. User is authenticated (`request.auth != null`)
2. Either:
   - User document has `is_admin: true` **OR**
   - User exists in `admins` collection

---

## Testing Access

### ✅ Admin User Can Read:
```javascript
// Firebase Console or Admin Dashboard
db.collection('unsupported_webhook_responses')
  .orderBy('received_at', 'desc')
  .limit(20)
  .get()
```

### ❌ Regular User Cannot Read:
```javascript
// Will throw permission denied error
db.collection('unsupported_webhook_responses').get()
// Error: Missing or insufficient permissions
```

### ✅ Cloud Function Can Write:
```typescript
await db.collection('unsupported_webhook_responses').add({
  webhook_type: 'payscribe_virtual_account',
  event_type: 'bills.created',
  reason: 'missing_required_fields',
  payload: req.body,
  received_at: admin.firestore.FieldValue.serverTimestamp(),
});
```

---

## Other Collections with Similar Rules

The following collections also use admin-only read access:

1. `admin_activity_logs` - Admin action audit trail
2. `strowallet_api_logs` - StroWallet API calls logging
3. `system_health` - System health metrics
4. `zealpoint_daily_stats` - Daily ZealPoints statistics
5. `system_cache` - System-wide cache (all users can read)
6. `webhook_events` - Successfully processed webhooks

---

## Summary

✅ **Firestore rules deployed and active**
✅ **Admins can query unsupported webhooks**
✅ **Users are protected from seeing webhook data**
✅ **Cloud Functions can write without restrictions**

The system is now ready to capture and store all unrecognized Payscribe webhooks for analysis! 🎯
