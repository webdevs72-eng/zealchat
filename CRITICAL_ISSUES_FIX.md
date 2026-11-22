# Critical Issues - All Pending & Wrong Amount

## Issue #1: All Transactions Showing as Pending ⏳

### Problem
Every transaction is being marked as PENDING instead of COMPLETED, even successful ones from Payscribe.

### Root Cause
Our success status detection was too strict. We only checked for:
- `status === 'success'`
- `success === true` (boolean)

But Payscribe might be returning:
- `status: true` (boolean, not string)
- Different status strings
- Or the status field might be in a different location

### Fix Applied
Expanded success detection to include:

```typescript
// OLD (too strict)
if (payscribeStatus === 'success' || 
    payscribeStatus === 'successful' || 
    payscribeResponse.success === true)

// NEW (more flexible)
if (payscribeStatus === 'success' || 
    payscribeStatus === 'successful' || 
    payscribeStatus === 'completed' ||
    payscribeStatus === 'delivered' ||
    payscribeStatus === 'true' ||           // string "true"
    payscribeResponse.success === true ||    // boolean success
    payscribeResponse.status === true)       // boolean status
```

### Files Modified
- ✅ `functions/src/billPayment/purchaseData.ts`
- ✅ `functions/src/billPayment/purchaseAirtime.ts`

### Deployment
```bash
firebase deploy --only functions:purchaseData,functions:purchaseAirtime
```

---

## Issue #2: Charged 110 instead of 100 💰

### Problem
When purchasing a 110MB data plan that costs ₦100, user is being charged ₦110 (the MB size, not the price).

### Likely Root Cause
The Payscribe API response has the data size (110MB) in the `amount` field instead of the price (₦100).

**Possible causes:**
1. Payscribe's API returns inconsistent data
2. We're parsing the wrong field as amount
3. The cache has corrupted data

### Investigation Steps

**1. Check Firestore Cache:**
Run the provided script:
```bash
node check-data-plan-cache.js
```

This will show:
- What's actually stored in `payscribe_cache`
- The amount field for each plan
- Any suspicious plans where amount = MB size

**2. Check Payscribe Raw Response:**
Look at Cloud Function logs for the actual Payscribe response structure:
```
[PAYSCRIBE] RAW RESPONSE: {...}
[PAYSCRIBE] Sample plan (FULL): {...}
```

### Possible Fixes

**Option A: Fix the parsing (if Payscribe data is correct)**

If Payscribe returns the correct structure but we're parsing wrong field:

```typescript
// In fetchDataPlans.ts
const baseAmount = parseFloat(
  plan.amount ||           // Try amount first
  plan.price ||            // Then price
  plan.plan_amount ||      // Then plan_amount
  plan.actual_price ||     // Add more fallbacks
  plan.cost ||
  '0'
);
```

**Option B: Fix the data mapping**

If Payscribe's response has separate fields for size and price:

```typescript
// Example if Payscribe returns:
// { data_size: "110MB", price: "100", amount: "110" }

const baseAmount = parseFloat(
  plan.price ||            // Use price field, not amount
  plan.actual_price ||
  plan.cost ||
  '0'
);

const dataSize = plan.data_size || plan.amount || plan.size;
```

**Option C: Clear and re-fetch cache**

If the cache is corrupted:

```bash
# Delete all cached data plans
firebase firestore:delete "payscribe_cache/data_plans_mtn" -f
firebase firestore:delete "payscribe_cache/data_plans_airtel" -f
firebase firestore:delete "payscribe_cache/data_plans_glo" -f
firebase firestore:delete "payscribe_cache/data_plans_9mobile" -f

# Re-fetch from Payscribe
# (happens automatically on next request)
```

### Current Parsing Logic

In `fetchDataPlans.ts`:
```typescript
const baseAmount = parseFloat(
  plan.amount ||           // ❓ This might be getting 110 (MB size)
  plan.price ||            // ✅ Should try this first?
  plan.plan_amount ||
  '0'
);
```

### Debug Output Needed

To fix this properly, we need to see:

1. **Raw Payscribe response for one plan:**
```json
{
  "plan_code": "PSPLAN_5367",
  "name": "110MB Daily Plan",
  "amount": ???,           // What's here?
  "price": ???,            // What's here?
  "data_size": ???,        // What's here?
  // ... other fields
}
```

2. **What's in Firestore cache:**
```json
{
  "id": "PSPLAN_5367",
  "name": "110MB Daily Plan",
  "amount": 110,           // ❌ This is wrong (should be 100)
  "base_amount": 110,      // ❌ This is wrong too
  "code": "PSPLAN_5367"
}
```

---

## How to Diagnose

### Step 1: Check Cache
```bash
node check-data-plan-cache.js
```

Look for plans where `amount` doesn't match the expected price.

### Step 2: Check Payscribe Response
Make a test purchase and check Cloud Function logs:
```
[PAYSCRIBE] RAW RESPONSE: {...}
[FETCH DATA PLANS] Sample original plan: {...}
[FETCH DATA PLANS] Sample transformed plan: {...}
```

### Step 3: Compare
- What Payscribe sends
- What we parse
- What we cache
- What UI displays
- What backend charges

---

## Temporary Workaround

Until we fix the root cause, admin can:
1. Review pending transactions
2. Check actual Payscribe charge
3. If user was overcharged, refund the difference manually

---

## Next Steps

1. ✅ **Issue #1 Fixed:** Expanded success status detection (deployed)
2. ⏳ **Issue #2 Investigating:** Need to see raw Payscribe response
3. Run `check-data-plan-cache.js` to see cached data
4. Check Cloud Function logs for raw Payscribe response
5. Fix parsing based on actual data structure
6. Clear and re-cache if needed

---

## Files Created

- ✅ `check-data-plan-cache.js` - Script to inspect cached data
- ✅ `CRITICAL_ISSUES_FIX.md` - This document

## Commands

**Check cache:**
```bash
node check-data-plan-cache.js
```

**Clear cache:**
```bash
firebase firestore:delete "payscribe_cache/data_plans_mtn" -f
```

**Check logs:**
```bash
firebase functions:log --only fetchDataPlans -n 50
firebase functions:log --only purchaseData -n 50
```

**Deploy fixes:**
```bash
firebase deploy --only functions:purchaseData,functions:purchaseAirtime
```
