# VTU Naija Balance Monitoring

## Overview
Added VTU.ng wallet balance monitoring to the admin dashboard with:
1. Manual balance check function (callable by admins)
2. Scheduled hourly balance checks
3. Low balance alerts (push notifications)
4. Admin notification preference toggle

## Features

### 1. Manual Balance Check
Admins can manually check VTU.ng balance from the dashboard.

**Function:** `checkVTUNaijaBalance`
**Trigger:** Admin button click
**Returns:**
```typescript
{
  success: true,
  balance: 12500.50,
  currency: 'NGN',
  status: 'healthy', // 'low' if < 5000
  threshold: 5000
}
```

### 2. Scheduled Balance Checks
Automatic hourly checks of VTU.ng balance.

**Function:** `checkVTUBalanceScheduled`
**Schedule:** Every 1 hour
**Timezone:** Africa/Lagos
**Actions:**
- Calls VTU.ng balance API
- Updates `system_health/vtu_naija` document
- Sends alerts if balance < ₦5,000

### 3. Low Balance Alerts
When balance drops below ₦5,000, admins receive:
- Push notification
- In-app notification

**Alert Content:**
- Title: "⚠️ VTU Balance Low"
- Body: "VTU.ng wallet balance is NGN 3,500. Please top up to avoid service disruption."

### 4. Admin Notification Preferences
Each admin can toggle VTU balance notifications on/off.

**Preference Key:** `vtu_balance_notifications_enabled`
**Default:** `true` (enabled)
**Location:** `admins/{adminId}/notification_preferences`

## Implementation Files

### Backend Functions

#### 1. `functions/src/admin/checkVTUNaijaBalance.ts`
Manual balance check function (callable by admins).

**Key Features:**
- Authenticates admin user
- Calls VTU.ng `/api/v2/balance` endpoint
- Updates `system_health/vtu_naija`
- Logs activity to `admin_activity_logs`

#### 2. `functions/src/notifications/checkVTUBalanceScheduled.ts`
Scheduled function that runs every hour.

**Key Features:**
- Runs via Cloud Scheduler (Pub/Sub trigger)
- Checks balance automatically
- Sends notifications if balance < ₦5,000
- Respects admin notification preferences

#### 3. `functions/src/admin/getDashboardStats.ts` (Updated)
Now includes VTU balance in dashboard stats.

**New Fields:**
```typescript
{
  vtu_naija_balance: 12500.50,
  vtu_naija_status: 'healthy', // 'low' | 'healthy' | 'unknown'
  vtu_naija_last_checked: '2024-01-15T10:30:00Z'
}
```

### Database Collections

#### `system_health/vtu_naija`
Stores VTU balance information.

```typescript
{
  balance: 12500.50,
  currency: 'NGN',
  last_checked: Timestamp,
  last_checked_by: 'system' | 'adminUserId',
  status: 'healthy' | 'low'
}
```

#### `admins/{adminId}/notification_preferences`
Admin notification settings.

```typescript
{
  // Existing preferences
  deposit_notifications_enabled: true,
  failed_deposit_notifications_enabled: true,
  bill_payment_notifications_enabled: true,
  
  // New preference
  vtu_balance_notifications_enabled: true
}
```

#### `notifications/{notificationId}`
In-app notifications for admins.

```typescript
{
  id: 'notificationId',
  user_id: 'adminUserId',
  type: 'vtu_low_balance',
  title: '⚠️ VTU Balance Low',
  body: 'VTU.ng wallet balance is NGN 3,500',
  data: {
    balance: '3500',
    currency: 'NGN',
    threshold: '5000'
  },
  read: false,
  created_at: Timestamp
}
```

## VTU.ng API Integration

### Balance Endpoint
```
GET https://vtu.ng/wp-json/api/v2/balance
```

**Headers:**
```
Authorization: Bearer {jwt_token}
Content-Type: application/json
```

**Response:**
```json
{
  "balance": "12500.50",
  "currency": "NGN"
}
```

### Token Management
Uses existing `getVTUToken()` from `helpers/vtuNgClient.ts`:
- Retrieves token from `admin_settings/vtu_ng`
- Generates new token if expired (7-day expiry)
- Caches token for reuse

## Alert Flow

```
┌─────────────────────────────┐
│  Scheduled Trigger (Hourly) │
└──────────┬──────────────────┘
           │
           ▼
┌─────────────────────────────┐
│  checkVTUBalanceScheduled   │
│  - Get VTU token            │
│  - Call balance API         │
│  - Update system_health     │
└──────────┬──────────────────┘
           │
           ▼
      Balance < 5000?
           │
    ┌──────┴──────┐
    │ YES         │ NO
    ▼             ▼
┌─────────┐   ┌─────────┐
│ Send    │   │ Do      │
│ Alerts  │   │ Nothing │
└─────────┘   └─────────┘
    │
    ├─> FCM Push Notification
    │
    └─> In-App Notification
```

## User Experience

### Admin Dashboard
Displays VTU balance alongside StroWallet balance:

```
┌──────────────────────────────────┐
│ API Wallets                      │
├──────────────────────────────────┤
│ StroWallet:    ₦50,234.50       │
│ VTU Naija:     ₦12,500.50 ✅    │
│                [Refresh]         │
└──────────────────────────────────┘
```

**Status Indicators:**
- ✅ Healthy (≥ ₦5,000)
- ⚠️ Low (< ₦5,000)
- ❓ Unknown (never checked)

### Notification Settings
In Admin Settings → Notifications:

```
☑️ Deposit Notifications
☑️ Failed Deposit Notifications
☑️ Bill Payment Notifications
☑️ VTU Balance Alerts  ← New toggle
```

### Push Notification
When balance is low, admins receive:

```
┌─────────────────────────────────┐
│ ⚠️ VTU Balance Low              │
│ VTU.ng wallet balance is        │
│ NGN 3,500                       │
└─────────────────────────────────┘
```

## Testing

### Manual Balance Check Test
```typescript
// Call from Flutter admin panel
final result = await Functions.instance
  .httpsCallable('checkVTUNaijaBalance')
  .call();

print(result.data['balance']); // 12500.50
print(result.data['status']); // 'healthy' or 'low'
```

### Scheduled Function Test
```bash
# Deploy scheduled function
firebase deploy --only functions:checkVTUBalanceScheduled

# Manually trigger for testing
gcloud scheduler jobs run checkVTUBalanceScheduled --location=us-central1
```

### Low Balance Alert Test
1. Temporarily lower threshold to 50,000
2. Wait for next hourly check
3. Verify admins with alerts enabled receive notifications

## Configuration

### Balance Threshold
Current threshold: ₦5,000

To change, update `LOW_BALANCE_THRESHOLD` in:
- `functions/src/notifications/checkVTUBalanceScheduled.ts`

### Check Frequency
Current: Every 1 hour

To change, update schedule in:
- `functions/src/notifications/checkVTUBalanceScheduled.ts`

```typescript
// Options:
.schedule('every 30 minutes')
.schedule('every 2 hours')
.schedule('0 */6 * * *') // Every 6 hours
```

## Deployment

### Deploy All Functions
```bash
cd functions
npm run build
firebase deploy --only functions
```

### Deploy Specific Functions
```bash
firebase deploy --only functions:checkVTUNaijaBalance
firebase deploy --only functions:checkVTUBalanceScheduled
firebase deploy --only functions:getDashboardStats
```

## Monitoring

### Cloud Scheduler
View scheduled job status:
```bash
gcloud scheduler jobs list
```

### Logs
View function logs:
```bash
# Scheduled checks
firebase functions:log --only checkVTUBalanceScheduled

# Manual checks
firebase functions:log --only checkVTUNaijaBalance
```

### System Health Check
Query current VTU balance:
```javascript
const vtuHealth = await admin.firestore()
  .collection('system_health')
  .doc('vtu_naija')
  .get();

console.log(vtuHealth.data());
```

## Security

### Admin Authentication
- Only authenticated admins can call `checkVTUNaijaBalance`
- Checks `admins/{userId}` collection for authorization

### Token Security
- VTU.ng credentials stored securely in Firestore
- JWT tokens cached with 7-day expiry
- Automatic token refresh when expired

### Error Handling
- Failures logged to `admin_activity_logs`
- Scheduled function doesn't throw errors (continues running)
- FCM failures logged but don't block function

## Troubleshooting

### Balance Not Updating
1. Check VTU.ng credentials in `admin_settings/vtu_ng`
2. Verify token generation works
3. Check function logs for errors

### Notifications Not Sending
1. Verify admin has `vtu_balance_notifications_enabled: true`
2. Check admin FCM topic subscription
3. Verify balance is actually below threshold

### Scheduled Function Not Running
1. Check Cloud Scheduler status: `gcloud scheduler jobs describe checkVTUBalanceScheduled`
2. Verify function deployed: `firebase functions:list`
3. Check billing enabled for Cloud Scheduler

## Cost Estimate

### Cloud Scheduler
- 1 job running hourly = 720 executions/month
- First 3 jobs free, then $0.10/job/month
- **Cost:** Free (only 1 job)

### Cloud Functions
- ~5 seconds execution time
- ~256MB memory
- 720 executions/month
- **Cost:** ~$0.01/month (within free tier)

### Firestore
- 1 write per hour = 720 writes/month
- **Cost:** Free (within free tier)

**Total:** ~$0.01/month

## Future Enhancements

### Possible Additions:
1. **Email Alerts:** Send emails for critical low balance
2. **SMS Alerts:** Send SMS to admin phone numbers
3. **Balance History:** Track balance over time
4. **Predictive Alerts:** Warn before balance gets too low
5. **Auto Top-Up:** Automatically fund VTU when low
6. **Multiple Thresholds:** Warning at ₦10k, critical at ₦5k
7. **Balance Trends:** Show graph of balance over time
8. **Spending Rate:** Calculate daily spending rate
