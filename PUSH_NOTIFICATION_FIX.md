# Push Notification Fix for Data Purchase

## Issue
Users were not receiving push notifications after successful data purchases.

## Root Cause
The `purchaseData` Cloud Function was missing the notification functionality that exists in `purchaseAirtime`.

## Solution

### Added to `functions/src/billPayment/purchaseData.ts`:

1. **Helper Function: `sendUserNotification()`**
   - Retrieves user's FCM token from Firestore
   - Sends push notification via Firebase Cloud Messaging
   - Handles both Android and iOS (APNs)
   - Uses `bill_payments` notification channel

2. **Notification Call After Successful Purchase**
   ```typescript
   sendUserNotification(
     userId,
     'Data Purchase Successful',
     `${planName || 'Data bundle'} for ${formattedPhone} - ₦${amount}`,
     {
       type: 'bill_payment',
       category: 'data',
       transaction_id: transactionId,
       amount: amount.toString(),
     }
   )
   ```

## Notification Details

**Title:** `Data Purchase Successful`

**Body:** `[Plan Name] for [Phone Number] - ₦[Amount]`  
Example: `500MB MTN for 08107760478 - ₦100`

**Data Payload:**
- `type`: `bill_payment`
- `category`: `data`
- `transaction_id`: Transaction ID
- `amount`: Purchase amount

**Android:**
- Priority: `high`
- Sound: `default`
- Channel: `bill_payments`

**iOS (APNs):**
- Sound: `default`
- Badge: `1`

## Deployment
```bash
firebase deploy --only functions:purchaseData
```

## Testing
1. Purchase data from the app
2. Check device receives push notification
3. Notification should appear with data purchase details
4. Tapping notification should open the app (if data payload is handled)

## Notes
- Notification is sent asynchronously (doesn't block response)
- If sending fails, error is logged but doesn't affect transaction
- User must have FCM token registered in Firestore
- Same notification pattern as airtime purchases
