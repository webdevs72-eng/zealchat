# ZealPoint Deduction & Receipt Display Fixes

## Issues Reported

### Issue 1: ZealPoints Not Deducted
**Problem:** User used 7 ZealPoints to purchase 100 Naira data, but points were not deducted and full amount was charged.

**Root Cause:** The `purchaseData` Cloud Function was missing the entire ZealPoint deduction logic:
- Did not read `zealpoints_to_use` parameter
- Did not calculate discount
- Did not deduct points from user balance
- Did not apply discount to final bill

### Issue 2: Receipt Display Confusion
**Problem:** Receipt showed "Amount: 100" and "Total Charged: 110" where 110MB is the data size, not the price.

**Root Cause:** The transaction metadata was storing plan details incorrectly, possibly mixing plan name/size with amounts.

## Solutions Implemented

### Fix 1: Complete ZealPoint Handling

Added to `functions/src/billPayment/purchaseData.ts`:

1. **Read zealpoints_to_use Parameter:**
   ```typescript
   const { phone, service_id, variation_code, amount, zealpoints_to_use } = data;
   ```

2. **Import ZealPoint Functions:**
   ```typescript
   import {
     getZealPointSettings,
     getUserBalance,
     calculatePointDiscount,
     calculatePointsEarned,
     awardPoints,
     deductPoints,
     updateDailyStats,
   } from '../helpers/zealpointHelper';
   ```

3. **Calculate Discount (Before Profit Calculation):**
   ```typescript
   let finalBillAmount = amount;
   let zealPointsUsed = 0;
   let zealPointDiscount = 0;

   if (zealpoints_to_use && zealpoints_to_use > 0) {
     // Validate ZealPoint settings
     // Check user balance
     // Check minimum redemption
     // Calculate discount
     const discountCalc = calculatePointDiscount(amount, zealpoints_to_use, zealPointSettings);
     zealPointsUsed = discountCalc.points_to_deduct;
     zealPointDiscount = discountCalc.discount_amount;
     finalBillAmount = discountCalc.final_bill_amount;
   }
   ```

4. **Deduct Points After Transaction Created:**
   ```typescript
   if (zealPointsUsed > 0) {
     await deductPoints(db, userId, zealPointsUsed, 'data', transactionId, amount);
     await updateDailyStats(db, 'spent', zealPointsUsed);
   }
   ```

5. **Refund on Failure:**
   - If wallet debit fails → refund ZealPoints
   - If Payscribe API fails → refund wallet + ZealPoints

6. **Add to Transaction Metadata:**
   ```typescript
   metadata: {
     service_id: serviceEnum,
     plan_name: planName,
     original_amount: amount,
     zealpoints_used: zealPointsUsed,
     zealpoint_discount: zealPointDiscount,
   }
   ```

7. **Return in Response:**
   ```typescript
   return {
     success: true,
     transaction_id: transactionId,
     reference: payscribeRef,
     status: TransactionStatus.COMPLETED,
     new_balance: debitResult.new_balance,
     plan_name: planName,
     zealpoints_used: zealPointsUsed,
     zealpoint_discount: zealPointDiscount,
   };
   ```

## How It Works Now

### Example: ₦100 Data Purchase with 7 ZealPoints

**ZealPoint Settings (from admin):**
- Redemption rate: 10 points = ₦1
- 7 points = ₦0.70 discount

**Flow:**
1. User selects ₦100 data plan (110MB)
2. User applies 7 ZealPoints
3. Frontend calculates discount: ₦0.70
4. Shows: "Amount to Pay: ₦99.30"
5. User enters PIN and confirms
6. Backend:
   - Validates 7 points available
   - Calculates discount: ₦0.70
   - Final bill: ₦99.30
   - Deducts 7 points from balance
   - Charges wallet ₦99.30 (plus profit)
   - Calls Payscribe with plan code
   - Awards earning points (based on ₦100 original amount)
7. Receipt shows:
   - Original Amount: ₦100
   - ZealPoints Used: 7
   - ZealPoint Discount: -₦0.70
   - Total Charged: ₦99.30

## Testing Checklist

1. ✅ ZealPoints deducted from balance
2. ✅ Wallet charged correct discounted amount
3. ✅ Receipt shows all fields correctly
4. ✅ Points refunded if transaction fails
5. ✅ Earning points still awarded (based on original amount)
6. ✅ Transaction history shows discount details

## Deployment

```bash
firebase deploy --only functions:purchaseData
```

Status: ✅ Deployed and live

## Notes

- Discount calculated BEFORE profit calculation (user pays less, we earn less profit)
- Points awarded based on ORIGINAL amount (not discounted amount)
- All refund scenarios handle ZealPoints correctly
- Same logic as `purchaseAirtime` now (consistent behavior)
