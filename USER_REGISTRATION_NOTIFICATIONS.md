# User Registration Notifications

## Overview
Admins receive push notifications when new users register on the platform. Each admin can toggle this notification on/off from their notification settings.

## Feature Details

### Notification Trigger
**Event:** New document created in `users` collection  
**Type:** Firestore onCreate trigger  
**Function:** `onUserRegistration`

### Notification Content
**Title:** "👤 New User Registered"  
**Body:** "{User Name} just joined ZealChat"

**Example:**
```
┌─────────────────────────────────┐
│ 👤 New User Registered          │
│ John Doe just joined ZealChat   │
└─────────────────────────────────┘
```

### Admin Preference
Each admin can enable/disable user registration notifications.

**Preference Key:** `user_registration_notifications_enabled`  
**Default:** `true` (enabled)  
**Location:** `admins/{adminId}/notification_preferences`

## Implementation

### Backend Function

#### File: `functions/src/notifications/sendUserRegistrationNotifications.ts`

**Trigger:** Firestore onCreate  
**Path:** `users/{userId}`

**Logic:**
1. Triggered when new user document is created
2. Extracts user details (name, email, phone)
3. Queries all admin documents
4. Checks each admin's notification preferences
5. Sends notifications to admins with registration alerts enabled
6. Logs activity to `admin_activity_logs`

**Key Features:**
- Respects admin notification preferences
- Sends both FCM push and in-app notifications
- Non-blocking (doesn't fail user registration if notifications fail)
- Comprehensive logging for monitoring

## Database Structure

### Admin Notification Preferences
**Collection:** `admins/{adminId}`  
**Subcollection/Field:** `notification_preferences`

```typescript
{
  // Existing preferences
  deposit_notifications_enabled: true,
  failed_deposit_notifications_enabled: true,
  bill_payment_notifications_enabled: true,
  vtu_balance_notifications_enabled: true,
  
  // New preference
  user_registration_notifications_enabled: true
}
```

### In-App Notification Document
**Collection:** `notifications/{notificationId}`

```typescript
{
  id: 'notificationId',
  user_id: 'adminUserId',
  type: 'user_registration',
  title: '👤 New User Registered',
  body: 'John Doe just joined ZealChat',
  data: {
    new_user_id: 'userId123',
    user_name: 'John Doe',
    user_email: 'john@example.com',
    user_phone: '+2348012345678',
    registered_at: '2024-01-15T10:30:00Z'
  },
  read: false,
  created_at: Timestamp
}
```

### FCM Push Notification
**Topic:** `admin_{adminId}`

```json
{
  "notification": {
    "title": "👤 New User Registered",
    "body": "John Doe just joined ZealChat"
  },
  "data": {
    "type": "user_registration",
    "new_user_id": "userId123",
    "user_name": "John Doe",
    "user_email": "john@example.com",
    "click_action": "ADMIN_USERS"
  }
}
```

## Admin Settings UI

### Notification Settings Screen
Add toggle to admin notification settings:

```dart
// In Admin Settings → Notifications

SwitchListTile(
  title: Text('User Registrations'),
  subtitle: Text('Get notified when new users sign up'),
  value: _userRegistrationNotificationsEnabled,
  onChanged: (value) {
    // Update admin notification preferences
    FirebaseFirestore.instance
      .collection('admins')
      .doc(currentAdminId)
      .update({
        'notification_preferences.user_registration_notifications_enabled': value,
      });
  },
)
```

### Settings Layout Example
```
Admin Notifications
├── ☑️ Deposit Notifications
├── ☑️ Failed Deposit Notifications
├── ☑️ Bill Payment Notifications
├── ☑️ VTU Balance Alerts
└── ☑️ User Registrations  ← New toggle
```

## User Registration Flow

```
┌──────────────────────┐
│ User Signs Up        │
│ (creates account)    │
└──────────┬───────────┘
           │
           ▼
┌──────────────────────┐
│ Firestore: Create    │
│ users/{userId}       │
└──────────┬───────────┘
           │
           ▼
┌──────────────────────┐
│ Trigger: onCreate    │
│ onUserRegistration() │
└──────────┬───────────┘
           │
           ▼
     ┌────┴────┐
     │ Get All │
     │ Admins  │
     └────┬────┘
          │
          ▼
  ┌───────────────────┐
  │ For Each Admin:   │
  │ Check Preference  │
  └───────┬───────────┘
          │
    ┌─────┴──────┐
    │ Enabled?   │
    └─────┬──────┘
          │
    ┌─────┴──────┐
    │ YES   │ NO │
    ▼       ▼    
┌──────┐ ┌────┐
│ Send │ │Skip│
│ FCM  │ └────┘
└──┬───┘
   │
   ▼
┌──────┐
│ Send │
│ In-  │
│ App  │
└──────┘
```

## Testing

### Manual Test
1. Create a new test admin account
2. Enable user registration notifications in admin settings
3. Create a new user account (sign up)
4. Admin should receive push notification
5. Admin should see in-app notification

### Test with Notification Disabled
1. Disable user registration notifications for an admin
2. Create a new user account
3. Admin should NOT receive notification

### Function Logs
```bash
# View registration notification logs
firebase functions:log --only onUserRegistration

# Expected output:
# ✅ New user registered: userId123
# 📧 User email: john@example.com
# 📊 Found 3 admin(s)
# 📤 Sending registration notification to admin: admin1
# ✅ 3 user registration notification(s) sent
```

## Deployment

### Deploy Function
```bash
cd functions
npm run build
firebase deploy --only functions:onUserRegistration
```

### Verify Deployment
```bash
# List deployed functions
firebase functions:list | grep onUserRegistration

# Check function details
firebase functions:config:get
```

## Monitoring

### Cloud Functions Logs
```bash
# Real-time logs
firebase functions:log --only onUserRegistration

# Filter for errors
firebase functions:log --only onUserRegistration | grep ERROR
```

### Admin Activity Logs
Query Firestore for notification activity:
```javascript
const logs = await admin.firestore()
  .collection('admin_activity_logs')
  .where('action', '==', 'user_registered')
  .orderBy('timestamp', 'desc')
  .limit(10)
  .get();
```

## Performance & Cost

### Trigger Frequency
- Executes once per new user registration
- Typically low volume (depends on user growth)

### Execution Time
- ~1-2 seconds (depends on number of admins)
- Sends notifications in parallel

### Cost Estimate
**Assumptions:**
- 100 new users/month
- 5 admins with notifications enabled
- 2 seconds execution time per trigger

**Firestore:**
- 100 reads (admin documents) = Free (within tier)
- 500 writes (notifications) = Free (within tier)

**Cloud Functions:**
- 100 invocations × 2s = 200 seconds
- Cost: ~$0.00 (within free tier)

**FCM:**
- 500 messages = Free (unlimited)

**Total:** ~$0.00/month (within free tier)

## Error Handling

### Function Fails
- User registration succeeds regardless
- Error logged to `admin_activity_logs`
- Admin notification simply doesn't send

### FCM Fails
- In-app notification still created
- Error logged but function continues
- Other admins still receive notifications

### No Admins Found
- Function logs info message
- No notifications sent
- No error thrown

## Security

### Authorization
- Function runs with Firebase Admin SDK privileges
- No user authentication required (triggered by Firestore)
- Only sends to verified admin documents

### Data Privacy
- User email/phone included in admin notifications
- Admins must be trusted users with access to PII
- Consider GDPR/privacy requirements

### Notification Content
- No sensitive data (passwords, tokens) included
- User public profile info only
- Click action directs to admin panel (authenticated)

## Customization

### Change Notification Message
Edit in `sendUserRegistrationNotifications.ts`:
```typescript
const notification = {
  title: '🎉 New Member!', // Custom title
  body: `Welcome ${userName} to the platform`, // Custom body
  // ...
};
```

### Add More User Details
Include additional fields in notification data:
```typescript
data: {
  new_user_id: userId,
  user_name: userName,
  user_email: userEmail,
  user_phone: userPhone,
  user_country: userData.country, // New field
  referral_code: userData.referral_code, // New field
  registered_at: registeredAt.toDate().toISOString(),
}
```

### Change Default Preference
To default to disabled, change in function:
```typescript
const userRegistrationEnabled = 
  notificationPrefs?.user_registration_notifications_enabled === true; // Explicitly true
```

## Troubleshooting

### Notifications Not Received
**Check:**
1. Admin document exists in `admins` collection
2. Notification preference not explicitly set to `false`
3. FCM topic subscription: `admin_{adminId}`
4. Function deployed successfully
5. Function logs show notification sent

### Duplicate Notifications
**Possible Causes:**
- User document updated multiple times
- Function deployed multiple times
- Check function logs for multiple triggers

**Solution:**
- Function triggers on `onCreate` only (not onUpdate)
- Ensure only one deployment active

### Missing User Data
**Check:**
- User document contains required fields
- `full_name` or `display_name` exists
- `email` field populated
- `created_at` timestamp present

## Future Enhancements

### Possible Additions:
1. **Daily/Weekly Digest:** Batch registration notifications
2. **User Segmentation:** Filter by user type, country, etc.
3. **Registration Source:** Track where users came from
4. **Email Notifications:** Send emails in addition to FCM
5. **Admin Action Links:** Direct links to approve/view user
6. **Rich Notifications:** Include user avatar, location
7. **Analytics Integration:** Track user acquisition trends
8. **Slack/Discord Integration:** Send to team channels
9. **Registration Milestones:** Alert on 100th, 1000th user
10. **Referral Tracking:** Show who referred new users
