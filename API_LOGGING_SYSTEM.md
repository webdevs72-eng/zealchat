# 📊 StroWallet API Logging System

## Overview

A comprehensive logging system that tracks **every API activity** in your wallet and bill payment system for easy debugging and monitoring.

---

## 🎯 What Gets Logged

### 1. **Virtual Account Creation**
- User ID
- Name, email, phone
- Account number created
- Bank name
- Success/failure status
- Duration (ms)
- Error messages (if failed)

### 2. **Bill Payments**
- Airtime, Data, Cable TV, Electricity purchases
- User ID
- Amount, provider, recipient
- Reference number
- Success/failure status
- Duration (ms)
- StroWallet API response
- Error messages (if failed)

### 3. **Webhook Events**
- Bank transfers received
- Session ID, account number
- Amount deposited
- Source bank name
- User credited
- Success/failure status
- Duration (ms)

### 4. **Balance Checks**
- User ID checking balance
- Account number
- Current balance
- Success/failure status

### 5. **Wallet Transactions**
- Credit/debit operations
- Amount
- Balance before/after
- Reference number
- Purpose (airtime, data, etc.)

### 6. **Admin Actions**
- Who made the change
- What was changed
- Target user affected

---

## 📁 Firestore Collection Structure

```javascript
// Collection: strowallet_api_logs
{
  // Document ID: auto-generated
  
  timestamp: Timestamp,
  user_id: "xyz123",
  operation: "create_virtual_account",
  category: "virtual_account", // or bill_payment, webhook, etc.
  status: "success", // or initiated, failed, error
  
  request: {
    endpoint: "/api/virtual-bank/new-customer",
    method: "POST",
    params: {...}
  },
  
  response: {
    status_code: 200,
    data: {...}
  },
  
  metadata: {
    duration_ms: 1234,
    function_name: "createVirtualAccount",
    full_name: "John Doe",
    email: "john@example.com",
    account_number: "7012345678",
    bank_name: "Nombank MFB"
  },
  
  error: { // Only if failed
    message: "Account creation failed",
    code: "ERR_001",
    stack: "..."
  }
}
```

---

## 🚀 Deployed Cloud Functions

### 1. **getAPILogs** (Admin Only)
Query and filter API logs

**Call from Flutter:**
```dart
final result = await FirebaseFunctions.instance
    .httpsCallable('getAPILogs')
    .call({
      'user_id': 'xyz123', // Optional: filter by user
      'category': 'bill_payment', // Optional: filter by category
      'status': 'failed', // Optional: filter by status
      'start_date': '2026-01-01T00:00:00Z', // Optional
      'end_date': '2026-01-31T23:59:59Z', // Optional
      'limit': 50,
      'offset': 0,
    });

// Returns:
// {
//   success: true,
//   logs: [...],
//   stats: {
//     total: 123,
//     by_status: {success: 100, failed: 23},
//     by_category: {...},
//     avg_duration_ms: 456
//   },
//   pagination: {...}
// }
```

### 2. **getRecentErrors** (Admin Only)
Get last 50 errors for quick debugging

**Call from Flutter:**
```dart
final result = await FirebaseFunctions.instance
    .httpsCallable('getRecentErrors')
    .call({'limit': 50});

// Returns:
// {
//   success: true,
//   errors: [...],
//   count: 23
// }
```

---

## 📊 Log Categories

| Category | Operations Tracked |
|----------|-------------------|
| `virtual_account` | create_virtual_account |
| `bill_payment` | purchase_airtime, purchase_data, purchase_cabletv, purchase_electricity |
| `webhook` | webhook_deposit |
| `balance_check` | check_balance |
| `transaction` | wallet_credit, wallet_debit |
| `admin` | admin actions |

---

## 🔍 Query Examples

### Get All Logs for a User
```dart
final logs = await getAPILogs(user_id: 'xyz123');
```

### Get All Failed Bill Payments
```dart
final logs = await getAPILogs(
  category: 'bill_payment',
  status: 'failed',
);
```

### Get Today's Virtual Account Creations
```dart
final today = DateTime.now();
final startOfDay = DateTime(today.year, today.month, today.day);

final logs = await getAPILogs(
  category: 'virtual_account',
  start_date: startOfDay.toIso8601String(),
);
```

### Get Last 24 Hours of Errors
```dart
final yesterday = DateTime.now().subtract(Duration(days: 1));

final errors = await getRecentErrors(limit: 100);
```

---

## 🎨 Log Status Emojis

| Status | Emoji | Meaning |
|--------|-------|---------|
| `initiated` | 🔵 | Operation started |
| `success` | ✅ | Completed successfully |
| `failed` | ❌ | Failed (expected error) |
| `error` | 🚨 | Unexpected error |

---

## 📈 Statistics Provided

When querying logs, you get automatic statistics:

```javascript
{
  stats: {
    total: 150,                    // Total logs matching filters
    by_status: {
      success: 120,
      failed: 25,
      error: 5,
      initiated: 0
    },
    by_category: {
      virtual_account: 10,
      bill_payment: 100,
      webhook: 30,
      transaction: 10
    },
    avg_duration_ms: 1234          // Average API call duration
  }
}
```

---

## 🔐 Security

- ✅ **Admin-only access** - Only users in `admins` collection can read logs
- ✅ **Backend-only writes** - Only Cloud Functions can create logs
- ✅ **Firestore rules** enforced
- ✅ **No sensitive data** exposed (API keys, passwords filtered out)

---

## 🧪 Testing the Logger

### Step 1: Deploy Functions
```powershell
cd functions
firebase deploy --only functions:getAPILogs,functions:getRecentErrors
cd ..
```

### Step 2: Update Firestore Rules
```powershell
firebase deploy --only firestore:rules
```

### Step 3: Test Creating Virtual Account
1. Run your app
2. Create a virtual account
3. Check Firestore: `strowallet_api_logs` collection should have a new document

### Step 4: View Logs
```powershell
# In Firebase Console
# Go to Firestore → strowallet_api_logs → View documents

# Or call from Flutter (as admin)
final logs = await getAPILogs(limit: 10);
```

---

## 📝 Real-World Usage Examples

### Debugging: User Can't Create Account
```dart
// Get user's recent activity
final logs = await getAPILogs(
  user_id: 'xyz123',
  category: 'virtual_account',
  limit: 10,
);

// Check for errors
logs.forEach((log) {
  if (log['error'] != null) {
    print('Error: ${log['error']['message']}');
    print('Details: ${log['metadata']}');
  }
});
```

### Monitoring: Daily Failed Payments Report
```dart
final today = DateTime.now();
final startOfDay = DateTime(today.year, today.month, today.day);

final failedPayments = await getAPILogs(
  category: 'bill_payment',
  status: 'failed',
  start_date: startOfDay.toIso8601String(),
);

print('Failed payments today: ${failedPayments.length}');
```

### Alert: Webhook Not Working
```dart
// Check if webhooks received in last hour
final oneHourAgo = DateTime.now().subtract(Duration(hours: 1));

final webhooks = await getAPILogs(
  category: 'webhook',
  status: 'success',
  start_date: oneHourAgo.toIso8601String(),
);

if (webhooks.length == 0) {
  print('⚠️ WARNING: No webhooks received in last hour!');
  // Send alert notification
}
```

---

## 🛠️ Maintenance

### Clean Up Old Logs (Optional)
Create a Cloud Function to delete logs older than 90 days:

```typescript
// functions/src/maintenance/cleanupOldLogs.ts
export const cleanupOldLogs = functions.pubsub
  .schedule('every 24 hours')
  .onRun(async () => {
    const db = admin.firestore();
    const ninetyDaysAgo = new Date();
    ninetyDaysAgo.setDate(ninetyDaysAgo.getDate() - 90);
    
    const oldLogs = await db
      .collection('strowallet_api_logs')
      .where('timestamp', '<', admin.firestore.Timestamp.fromDate(ninetyDaysAgo))
      .get();
    
    const batch = db.batch();
    oldLogs.docs.forEach(doc => batch.delete(doc.ref));
    await batch.commit();
    
    console.log(`Deleted ${oldLogs.size} old log entries`);
  });
```

---

## 📊 Sample Log Entries

### Successful Virtual Account Creation
```json
{
  "timestamp": "2026-09-27T10:30:00Z",
  "user_id": "xyz123",
  "operation": "create_virtual_account",
  "category": "virtual_account",
  "status": "success",
  "metadata": {
    "full_name": "John Doe",
    "email": "john@example.com",
    "phone": "+2348012345678",
    "account_number": "7012345678",
    "bank_name": "Nombank MFB",
    "duration_ms": 1234,
    "function_name": "createVirtualAccount"
  }
}
```

### Failed Airtime Purchase
```json
{
  "timestamp": "2026-09-27T10:35:00Z",
  "user_id": "xyz123",
  "operation": "purchase_airtime",
  "category": "bill_payment",
  "status": "failed",
  "metadata": {
    "bill_type": "airtime",
    "amount": 100,
    "provider": "MTN",
    "recipient": "+2348012345678",
    "reference": "TXN_123456",
    "duration_ms": 567,
    "function_name": "purchaseAirtime"
  },
  "error": {
    "message": "Insufficient balance"
  }
}
```

### Webhook Deposit
```json
{
  "timestamp": "2026-09-27T10:40:00Z",
  "user_id": "xyz123",
  "operation": "webhook_deposit",
  "category": "webhook",
  "status": "success",
  "metadata": {
    "session_id": "STW_12345",
    "account_number": "7012345678",
    "amount": 5000,
    "source_bank": "GTBank",
    "duration_ms": 234,
    "function_name": "stroWalletWebhook"
  }
}
```

---

## ✅ Summary

You now have a **complete logging system** that:

- ✅ Logs every API operation automatically
- ✅ Tracks success, failure, and error states
- ✅ Records duration for performance monitoring
- ✅ Stores detailed metadata for debugging
- ✅ Provides admin-only query functions
- ✅ Includes statistics and analytics
- ✅ Works across all bill payment operations

**Next:** Deploy the functions and start debugging with confidence! 🎉
