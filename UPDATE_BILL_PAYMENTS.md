# Instructions to Update Remaining Bill Payment Functions

Since purchaseData.ts, purchaseElectricity.ts, and purchaseCableTV.ts are very similar to purchaseAirtime.ts, here's what needs to be added to each:

## Step 1: Add Imports (at the top of each file)

```typescript
import {
  getUserPINData,
  isPINLocked,
  verifyPIN as verifyPINHash,
  incrementFailedAttempts,
  resetFailedAttempts,
} from '../helpers/pinHelper';
import {
  getZealPointSettings,
  getUserBalance,
  calculatePointsEarned,
  calculatePointDiscount,
  awardPoints,
  deductPoints,
  updateDailyStats,
} from '../helpers/zealpointHelper';
```

## Step 2: Extract PIN from Request

Add `pin` and `zealpoints_to_use` to the destructured request:

```typescript
// OLD:
const { phone, service_id, variation_code, amount } = data;

// NEW:
const { phone, service_id, variation_code, amount, pin, zealpoints_to_use } = data;
```

## Step 3: Add PIN Verification (before profit calculation)

```typescript
// Initialize db if not already done
const db = admin.firestore();

// ========================================================================
// STEP 1: PIN VERIFICATION (Required for all bill payments)
// ========================================================================
if (!pin) {
  throw new functions.https.HttpsError(
    'invalid-argument',
    'PIN is required for bill payment transactions'
  );
}

const pinData = await getUserPINData(db, userId);
if (!pinData) {
  throw new functions.https.HttpsError(
    'failed-precondition',
    'No PIN set. Please set up your transaction PIN first.'
  );
}

if (isPINLocked(pinData)) {
  throw new functions.https.HttpsError(
    'failed-precondition',
    'PIN is locked due to too many failed attempts. Please try again later.'
  );
}

const isPINValid = await verifyPINHash(pin, pinData.pin_hash);
if (!isPINValid) {
  const result = await incrementFailedAttempts(
    db,
    userId,
    pinData.pin_failed_attempts
  );

  throw new functions.https.HttpsError(
    'permission-denied',
    result.locked
      ? 'PIN locked due to too many failed attempts'
      : `Incorrect PIN. ${result.attemptsRemaining} attempts remaining.`
  );
}

// Reset failed attempts on successful PIN verification
await resetFailedAttempts(db, userId);
```

## Step 4: Add ZealPoints Discount Calculation (before profit calculation)

```typescript
let transactionId: string | undefined;
let zealPointsUsed = 0;
let zealPointDiscount = 0;

try {
  // ========================================================================
  // STEP 2: ZEALPOINTS - Calculate discount if user wants to use points
  // ========================================================================
  const zealPointSettings = await getZealPointSettings(db);
  let finalBillAmount = amount;

  if (zealpoints_to_use && zealpoints_to_use > 0) {
    if (!zealPointSettings.system_enabled || !zealPointSettings.allow_redemption) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        'ZealPoint redemption is currently disabled'
      );
    }

    const userBalance = await getUserBalance(db, userId);
    if (!userBalance || userBalance.balance < zealpoints_to_use) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Insufficient ZealPoints. Available: ${userBalance?.balance || 0}, Requested: ${zealpoints_to_use}`
      );
    }

    if (zealpoints_to_use < zealPointSettings.min_redemption_points) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        `Minimum ${zealPointSettings.min_redemption_points} points required for redemption`
      );
    }

    // Calculate discount
    const discountCalc = calculatePointDiscount(
      amount,
      zealpoints_to_use,
      zealPointSettings
    );

    zealPointsUsed = discountCalc.points_to_deduct;
    zealPointDiscount = discountCalc.discount_amount;
    finalBillAmount = discountCalc.final_bill_amount;

    console.log(`ZealPoints: Using ${zealPointsUsed} points for ₦${zealPointDiscount} discount`);
  }

  // Calculate profit on final bill amount (after discount)
  const profit = await calculateProfit({
    bill_amount: finalBillAmount,  // Changed from 'amount' to 'finalBillAmount'
    category: BillCategory.DATA,    // or ELECTRICITY, CABLE_TV depending on function
    provider: service_id,
  });
```

## Step 5: Update Transaction Metadata

```typescript
const request: ProcessBillPaymentRequest = {
  user_id: userId,
  category: BillCategory.DATA,  // or ELECTRICITY, CABLE_TV
  provider: service_id,
  recipient: formattedPhone,  // or meter_number, smartcard_number
  amount: finalBillAmount,    // Changed from 'amount'
  metadata: {
    // ... existing metadata
    original_amount: amount,
    zealpoints_used: zealPointsUsed,
    zealpoint_discount: zealPointDiscount,
  },
};
```

## Step 6: Deduct ZealPoints After Creating Transaction

```typescript
transactionId = await createBillPaymentTransaction(request, profit, TransactionStatus.PROCESSING);

// Debit ZealPoints if used
if (zealPointsUsed > 0) {
  await deductPoints(
    db,
    userId,
    zealPointsUsed,
    'data',  // or 'electricity', 'cable_tv'
    transactionId,
    amount
  );
  await updateDailyStats(db, 'spent', zealPointsUsed);
  console.log(`Deducted ${zealPointsUsed} ZealPoints from user ${userId}`);
}
```

## Step 7: Update Wallet Debit Description

```typescript
const debitResult = await debitWallet({
  user_id: userId,
  amount: profit.total_charged,
  reference: transactionId,
  description: `Data purchase: ${service_id} ₦${amount}${zealPointsUsed > 0 ? ` (${zealPointsUsed} points used)` : ''}`,  // Updated
  metadata: {
    transaction_id: transactionId,
    category: BillCategory.DATA,
    // ... existing metadata
    zealpoints_used: zealPointsUsed,
  },
});

if (!debitResult.success) {
  // Refund ZealPoints if wallet debit failed
  if (zealPointsUsed > 0) {
    await awardPoints(
      db,
      userId,
      zealPointsUsed,
      'data',
      transactionId,
      amount
    );
  }

  await updateBillPaymentTransaction(transactionId, {
    status: TransactionStatus.FAILED,
    error_message: debitResult.error,
  });

  throw new functions.https.HttpsError(
    'internal',
    debitResult.error || 'Failed to debit wallet'
  );
}
```

## Step 8: Award Points on Success

```typescript
if (isSuccessResponse(stroWalletResponse)) {
  // Success
  await updateBillPaymentTransaction(transactionId, {
    status: TransactionStatus.COMPLETED,
    strowallet_reference: stroWalletResponse.reference,
    completed_at: admin.firestore.Timestamp.now(),
  });

  // Record ledger entry
  await recordLedgerEntry(
    transactionId,
    BillCategory.DATA,  // or ELECTRICITY, CABLE_TV
    service_id,
    finalBillAmount,
    profit.total_charged,
    profit.profit_amount,
    profit.profit_mode,
    profit.profit_value
  );

  // ========================================================================
  // STEP 3: ZEALPOINTS - Award points for this purchase
  // ========================================================================
  if (zealPointSettings.system_enabled && zealPointSettings.data.enabled) {
    const pointsEarned = calculatePointsEarned(
      amount, // Award based on original amount, not discounted
      zealPointSettings.data  // or electricity, cable_tv
    );

    if (pointsEarned > 0) {
      await awardPoints(
        db,
        userId,
        pointsEarned,
        'data',  // or 'electricity', 'cable_tv'
        transactionId,
        amount
      );
      await updateDailyStats(db, 'earned', pointsEarned);
      console.log(`Awarded ${pointsEarned} ZealPoints to user ${userId}`);
    }
  }

  console.log(`Data purchase completed: ${transactionId}`);

  return {
    success: true,
    transaction_id: transactionId,
    reference: stroWalletResponse.reference,
    status: TransactionStatus.COMPLETED,
    new_balance: debitResult.new_balance,
    plan_name: planName,  // only for data
    zealpoints_used: zealPointsUsed,
    zealpoint_discount: zealPointDiscount,
  };
}
```

## Step 9: Refund Points on Failure

```typescript
else {
  // StroWallet API failed - refund user
  const errorMessage = getErrorMessage(stroWalletResponse);
  console.error('StroWallet API error:', errorMessage);

  await updateBillPaymentTransaction(transactionId, {
    status: TransactionStatus.FAILED,
    error_message: errorMessage,
  });

  // Refund wallet
  await refundWallet(
    userId,
    profit.total_charged,
    transactionId,
    `Data purchase failed: ${errorMessage}`
  );

  // Refund ZealPoints if used
  if (zealPointsUsed > 0) {
    await awardPoints(
      db,
      userId,
      zealPointsUsed,
      'data',  // or 'electricity', 'cable_tv'
      transactionId,
      amount
    );
    console.log(`Refunded ${zealPointsUsed} ZealPoints to user ${userId}`);
  }

  throw new functions.https.HttpsError(
    'internal',
    `Data purchase failed: ${errorMessage}`
  );
}
```

## Summary of Changes for Each Function:

### purchaseData.ts
- Bill type: `'data'`
- Settings key: `zealPointSettings.data`
- Category: `BillCategory.DATA`

### purchaseElectricity.ts
- Bill type: `'electricity'`
- Settings key: `zealPointSettings.electricity`
- Category: `BillCategory.ELECTRICITY`

### purchaseCableTV.ts
- Bill type: `'cable_tv'`
- Settings key: `zealPointSettings.cable_tv`
- Category: `BillCategory.CABLE_TV`

---

**Note:** The logic is identical for all three, just change:
1. The bill type string ('data', 'electricity', 'cable_tv')
2. The settings key (data, electricity, cable_tv)
3. The category enum value

This ensures consistent behavior across all bill payment types!
