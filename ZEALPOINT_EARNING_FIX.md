# ZealPoint Earning Fix for Data Purchase

## Issue
Users were NOT earning ZealPoints when purchasing data bundles, only airtime purchases awarded points.

## Root Cause
The `purchaseData` Cloud Function was missing the ZealPoint awarding logic that exists in `purchaseAirtime`.

## Solution

### Added to `functions/src/billPayment/purchaseData.ts`:

1. **Imports:**
   ```typescript
   import {
     getZealPointSettings,
     calculatePointsEarned,
     awardPoints,
     updateDailyStats,
   } from '../helpers/zealpointHelper';
   ```

2. **Get ZealPoint Settings:**
   ```typescript
   const zealPointSettings = await getZealPointSettings(db);
   ```

3. **Award Points After Successful Purchase:**
   ```typescript
   if (zealPointSettings.system_enabled && zealPointSettings.data.enabled) {
     const pointsEarned = calculatePointsEarned(
       amount,
       zealPointSettings.data
     );

     if (pointsEarned > 0) {
       awardPoints(db, userId, pointsEarned, 'data', transactionId, amount)
         .then(async () => {
           await updateDailyStats(db, 'earned', pointsEarned);
           console.log(`Awarded ${pointsEarned} ZealPoints to user ${userId}`);
         })
         .catch((error) => {
           console.error('Error awarding points:', error);
         });
     }
   }
   ```

## How It Works

1. **Admin Configuration:** Admin sets ZealPoint earning rate for data purchases in settings
2. **Purchase:** User buys data bundle for ₦100
3. **Calculation:** Backend calculates points based on admin's rate (e.g., 5% = 5 points)
4. **Award:** Points are credited to user's ZealPoint balance asynchronously
5. **Stats:** Daily earning stats are updated

## Configuration Location

ZealPoint settings are stored in Firestore:
- Collection: `system_settings`
- Document: `zealpoints`
- Field: `data.enabled` (enable/disable)
- Field: `data.earn_rate` (percentage or fixed amount)

## Example

**Admin Settings:**
- Data earning: Enabled
- Earn rate: 5% of purchase amount

**User Purchase:**
- Data bundle: ₦100
- Points earned: 5 ZealPoints

**User Purchase:**
- Data bundle: ₦500
- Points earned: 25 ZealPoints

## Deployment
```bash
firebase deploy --only functions:purchaseData
```

## Testing
1. Admin: Configure data ZealPoint earning rate
2. User: Purchase data bundle
3. Check user's ZealPoint balance increased
4. Check `zealpoint_transactions` collection for earning record
5. Check logs for "Awarded X ZealPoints to user"

## Notes
- Points are awarded asynchronously (doesn't block transaction)
- If awarding fails, error is logged but transaction succeeds
- Award based on original amount (before any discounts)
- Points appear immediately in user balance
- Same logic as airtime purchases

## Status
✅ Deployed and live
✅ Users now earn ZealPoints for both airtime AND data purchases
