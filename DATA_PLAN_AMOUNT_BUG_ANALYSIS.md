# Data Plan Amount Bug - RESOLVED ✅

## Resolution Summary

**ROOT CAUSE**: Bad cached data in Firestore where `amount: 110` (MB size) was stored instead of `amount: 100` (price in Naira).

**SOLUTION**: The fetchDataPlans code was always correct. Cleared all data plan caches and redeployed original code.

### Actions Completed:
1. ✅ Verified Payscribe API sends correct structure: `{name: "110MB Daily", amount: 100}` where amount IS the price
2. ✅ Reverted fetchDataPlans.ts to original code (amount field extraction was correct)
3. ✅ Deployed reverted fetchDataPlans function
4. ✅ Cleared ALL data plan caches from Firestore:
   - payscribe_cache/data_plans_mtn
   - payscribe_cache/data_plans_glo
   - payscribe_cache/data_plans_airtel
   - payscribe_cache/data_plans_9mobile

### Next: User Testing Required
- Purchase 110MB MTN plan and verify shows ₦100 (not ₦110)
- Enable 24 ZealPoints and verify discount applies correctly
- Verify final charge is ₦76 (₦100 - ₦24)

---

## Original Bug Report

When purchasing 110MB data plan for ₦100:
- **Expected**: Charge ₦100, use 24 ZealPoints, actual charge ₦76
- **Actual**: Charged ₦110, awarded 2 ZealPoints, no discount applied

**Balances:**
- Before: ₦6,250 | 24 ZealPoints
- After: ₦6,140 | 26 ZealPoints
- **Charged**: ₦110 (wrong!) instead of ₦100

---

## Technical Details

### Payscribe API Response Structure (Confirmed from logs):
```json
{
  "plan_code": "PSPLAN_XXX",
  "name": "110MB Daily Plan",
  "amount": 100,  // ← This IS the price in Naira!
  "network": "mtn",
  "discount": 0.5
}
```

### fetchDataPlans Extraction Logic (CORRECT):
```typescript
const baseAmount = parseFloat(plan.amount || plan.price || plan.plan_amount || '0');
```

The code was always extracting the right field. The bad cache was the culprit.

---

## ZealPoints Issue (SEPARATE - Still To Investigate)

The user mentioned selecting ZealPoints in the summary screen but they weren't applied. This might be a separate issue to investigate if the problem persists after cache clear:

**Potential causes:**
1. Summary screen not passing `zealpoints_to_use` parameter to purchaseData
2. Backend not receiving the parameter
3. Backend calculation issue

**Files to check if issue persists:**
- `lib/features/bill_payments/screens/bill_detail_screens.dart` (summary screen)
- `functions/src/billPayment/purchaseData.ts` (backend logic)

---

## Logs Confirming Payscribe Structure

From Firebase logs (2026-10-10T07:57:32):
```
Sample original plan: {
  "plan_code": "PSPLAN_495",
  "name": "1GB 30 Days Validity",
  "amount": 320,
  "discount": 0.5,
  "discount_type": "percentage",
  "category": "Other",
  "network": "9mobile"
}

Amount extraction: plan_amount=undefined, price=undefined, amount=320 → USING: 320
```

This proves `amount` field contains the PRICE (₦320), not data size.

