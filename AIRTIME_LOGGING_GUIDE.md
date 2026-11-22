# Airtime Purchase - Comprehensive Logging Guide

## Overview

I've added **comprehensive logging** to every step of the airtime purchase flow. You'll now see exactly what's happening at each stage.

---

## Log Emoji Legend

- 🎯 **[AIRTIME]** - Airtime purchase screen
- 🔐 **[SUMMARY]** - Purchase summary screen  
- 🔵 **[PROVIDER]** - Bill payment provider (state management)
- 🟢 **[REPOSITORY]** - Repository (Cloud Function caller)
- 📱 Phone/Network events
- 💳 Purchase initiation
- 📦 Payload construction
- 📡 Cloud Function call
- 📨 Response received
- ✅ Success
- ❌ Error
- ⚠️ Warning
- 🔄 State change

---

## Complete Flow with Logs

### Step 1: Screen Initialization
```
═══════════════════════════════════════════════════════════
🎯 [AIRTIME] AirtimePurchaseScreen initialized
═══════════════════════════════════════════════════════════
```

### Step 2: User Enters Phone Number
```
📱 [AIRTIME] Auto-detecting network for prefix: 0803
✅ [AIRTIME] Network detected: MTN (mtn)
```

### Step 3: User Clicks "Buy Airtime"
```
═══════════════════════════════════════════════════════════
💳 [AIRTIME] PURCHASE INITIATED
═══════════════════════════════════════════════════════════
📊 [AIRTIME] Purchase Details:
   Network: MTN (mtn)
   Phone: 08031234567
   Amount: ₦500.00
   Wallet Balance: ₦5,000.00
✅ [AIRTIME] Validation passed, navigating to summary screen
📦 [AIRTIME] Payload for summary screen:
   {
     type: "airtime",
     network: mtn,
     phone: "08031234567",
     amount: 500.0
   }
🚀 [AIRTIME] Navigated to /bills/summary
```

### Step 4: User Enters PIN
```
═══════════════════════════════════════════════════════════
🔐 [SUMMARY] CONFIRM PURCHASE - Showing PIN dialog
═══════════════════════════════════════════════════════════
✅ [SUMMARY] PIN received (length: 4)
```

### Step 5: Processing Purchase (Provider)
```
═══════════════════════════════════════════════════════════
💳 [SUMMARY] PROCESSING PURCHASE
═══════════════════════════════════════════════════════════
📊 [SUMMARY] Purchase Type: airtime
📱 [SUMMARY] Phone: 08031234567
💰 [SUMMARY] Original Amount: ₦500.00
🎁 [SUMMARY] ZealPoints Used: ₦0.00
💵 [SUMMARY] Final Amount: ₦500.00
📡 [SUMMARY] Calling purchaseAirtime() with:
   Network: MTN (ID: mtn)
   Phone: 08031234567
   Amount: 500.0
   PIN: ****
   ZealPoints: null
🚀 [SUMMARY] Initiating provider.purchaseAirtime()...
```

```
═══════════════════════════════════════════════════════════
🔵 [PROVIDER] purchaseAirtime() called
═══════════════════════════════════════════════════════════
📥 [PROVIDER] Input parameters:
   phone: 08031234567
   amount: 500.0
   network: MTN (ID: mtn)
   pin: ****
   zealPointsToUse: null
🔄 [PROVIDER] State updated: isPurchasing=true, progress=0%
📊 [PROVIDER] Progress updated to 50%
🚀 [PROVIDER] Calling repository.purchaseAirtime()...
```

### Step 6: Cloud Function Call (Repository)
```
═══════════════════════════════════════════════════════════
🟢 [REPOSITORY] purchaseAirtime() called
═══════════════════════════════════════════════════════════
📦 [REPOSITORY] Preparing Cloud Function payload:
📋 [REPOSITORY] Payload constructed:
   {
     phone: "08031234567",
     amount: 500.0,
     network: "mtn",
     pin: "****",
     zealpoints_to_use: null
   }
🔌 [REPOSITORY] Getting Cloud Function callable...
✅ [REPOSITORY] Callable obtained
📡 [REPOSITORY] Calling Cloud Function "purchaseAirtime"...
⏳ [REPOSITORY] Waiting for response...
```

### Step 7: Response Received
```
📨 [REPOSITORY] Cloud Function response received!
📄 [REPOSITORY] Raw response data:
   Type: _Map<String, dynamic>
   Data: {success: true, message: Airtime purchase successful, transactionId: TXN123456}
✅ [REPOSITORY] Response parsed successfully:
   success: true
   message: Airtime purchase successful
   error: null
   transactionId: TXN123456
🏁 [REPOSITORY] purchaseAirtime() completed
```

```
📩 [PROVIDER] Repository returned result:
   success: true
   message: Airtime purchase successful
   error: null
   transactionId: TXN123456
✅ [PROVIDER] Purchase completed successfully
🏁 [PROVIDER] purchaseAirtime() completed
```

```
✅ [SUMMARY] provider.purchaseAirtime() completed successfully
🎉 [SUMMARY] Purchase successful! Navigating to success screen
```

---

## Error Scenarios with Logs

### Scenario A: Cloud Function Not Invoked
```
📡 [REPOSITORY] Calling Cloud Function "purchaseAirtime"...
⏳ [REPOSITORY] Waiting for response...
❌ [REPOSITORY] Exception in purchaseAirtime()
🔴 [REPOSITORY] Error type: FirebaseFunctionsException
🔴 [REPOSITORY] Error message: [firebase_functions/not-found] Function not found
🔴 [REPOSITORY] Stack trace:
   <stack trace details>
⚠️ [REPOSITORY] Returning error result
```

**This means**: The Cloud Function doesn't exist or isn't deployed.

### Scenario B: "PRODUCT DOES NOT EXIST" Error
```
📨 [REPOSITORY] Cloud Function response received!
📄 [REPOSITORY] Raw response data:
   Type: _Map<String, dynamic>
   Data: {success: false, error: PRODUCT DOES NOT EXIST}
✅ [REPOSITORY] Response parsed successfully:
   success: false
   message: null
   error: PRODUCT DOES NOT EXIST
   transactionId: null
```

**This means**: Cloud Function executed but Strowallet API returned error.

### Scenario C: Timeout
```
📡 [REPOSITORY] Calling Cloud Function "purchaseAirtime"...
⏳ [REPOSITORY] Waiting for response...
(30+ seconds of waiting)
❌ [REPOSITORY] Exception in purchaseAirtime()
🔴 [REPOSITORY] Error type: TimeoutException
🔴 [REPOSITORY] Error message: Operation timed out after 30 seconds
```

**This means**: Cloud Function is taking too long (likely stuck calling Strowallet API).

---

## How to Capture Logs

### Method 1: Flutter Console (Debug Mode)
```bash
flutter run --verbose
```

All logs will appear in your IDE console.

### Method 2: Android Logcat
```bash
adb logcat | Select-String "AIRTIME|SUMMARY|PROVIDER|REPOSITORY"
```

### Method 3: Save to File
```bash
adb logcat > airtime_debug.txt
# Perform purchase
# Stop with Ctrl+C
# Open airtime_debug.txt
```

### Method 4: Real-time Filtered
```bash
adb logcat -s flutter:V | Select-String "🎯|🔐|🔵|🟢|📡|❌"
```

---

## What Each Log Section Shows

### 🎯 [AIRTIME] - Purchase Screen
- Screen initialization
- Network auto-detection
- Form validation
- Navigation to summary

### 🔐 [SUMMARY] - Summary Screen
- PIN entry
- Final amount calculation
- Purchase initiation

### 🔵 [PROVIDER] - State Management
- State changes (isPurchasing, progress)
- Calling repository
- Handling results/errors

### 🟢 [REPOSITORY] - Cloud Function
- **MOST IMPORTANT** - Shows exact payload sent
- Cloud Function call status
- Raw response from Cloud Function
- Error details if failed

---

## Debugging Checklist

When testing, look for these in order:

1. ✅ Screen initializes: `🎯 [AIRTIME] AirtimePurchaseScreen initialized`
2. ✅ Network detected: `✅ [AIRTIME] Network detected: MTN (mtn)`
3. ✅ Purchase initiated: `💳 [AIRTIME] PURCHASE INITIATED`
4. ✅ Navigated to summary: `🚀 [AIRTIME] Navigated to /bills/summary`
5. ✅ PIN received: `✅ [SUMMARY] PIN received (length: 4)`
6. ✅ Provider called: `🔵 [PROVIDER] purchaseAirtime() called`
7. ✅ Repository called: `🟢 [REPOSITORY] purchaseAirtime() called`
8. ✅ **Payload sent**: `📋 [REPOSITORY] Payload constructed: {...}`
9. ✅ **Cloud Function called**: `📡 [REPOSITORY] Calling Cloud Function "purchaseAirtime"...`
10. ✅ **Response received**: `📨 [REPOSITORY] Cloud Function response received!`

**If logs stop at any point, that's where the issue is.**

---

## Expected vs Actual

### ✅ Working Flow
```
🎯 → 🔐 → 🔵 → 🟢 → 📡 → 📨 → ✅
Screen → Summary → Provider → Repository → Call → Response → Success
```

### ❌ "PRODUCT DOES NOT EXIST" Flow
```
🎯 → 🔐 → 🔵 → 🟢 → 📡 → 📨 → {success: false, error: PRODUCT DOES NOT EXIST}
```
**Diagnosis**: Cloud Function executes, Strowallet API rejects.

### ❌ Cloud Function Not Called
```
🎯 → 🔐 → 🔵 → 🟢 → 📡 → ❌ [firebase_functions/not-found]
```
**Diagnosis**: Function not deployed or wrong name.

### ❌ Timeout
```
🎯 → 🔐 → 🔵 → 🟢 → 📡 → ⏳ (stuck for 30s) → ❌ TimeoutException
```
**Diagnosis**: Cloud Function hanging (likely Strowallet API timeout).

---

## Key Log Lines to Share

If reporting an issue, share these specific lines:

1. **Payload sent**:
```
📋 [REPOSITORY] Payload constructed:
   {
     phone: "08031234567",
     amount: 500.0,
     network: "mtn",
     pin: "****",
     zealpoints_to_use: null
   }
```

2. **Cloud Function call status**:
```
📡 [REPOSITORY] Calling Cloud Function "purchaseAirtime"...
```

3. **Response or error**:
```
📨 [REPOSITORY] Cloud Function response received!
📄 [REPOSITORY] Raw response data:
   Data: {success: false, error: PRODUCT DOES NOT EXIST}
```

OR

```
❌ [REPOSITORY] Exception in purchaseAirtime()
🔴 [REPOSITORY] Error message: [error details]
```

---

## Test Commands

### 1. Clear logs and test
```bash
adb logcat -c
# Perform purchase
adb logcat -d | Select-String "AIRTIME|SUMMARY|PROVIDER|REPOSITORY" > test_logs.txt
```

### 2. Watch live
```bash
adb logcat -s flutter:V | Select-String "🟢|📡|📨|❌"
```

### 3. Check Cloud Function logs
```bash
firebase functions:log --only purchaseAirtime --limit 50
```

---

## Success Criteria

✅ **WORKING** when you see:
- All log sections in order (🎯 → 🔐 → 🔵 → 🟢)
- `📡 [REPOSITORY] Calling Cloud Function "purchaseAirtime"...`
- `📨 [REPOSITORY] Cloud Function response received!`
- `success: true`

❌ **STILL BROKEN** when you see:
- Logs stop before `📡 [REPOSITORY] Calling...`
- `❌ [REPOSITORY] Exception...`
- `success: false, error: PRODUCT DOES NOT EXIST`
- Stuck at `⏳ [REPOSITORY] Waiting for response...`

---

## Next Steps

1. **Test the purchase flow**
2. **Capture the logs** (full output)
3. **Share the logs** focusing on the 🟢 [REPOSITORY] section
4. **Look for the exact payload** sent to Cloud Function
5. **Check if Cloud Function was called** (you'll see `📡 [REPOSITORY] Calling...`)
6. **See what response came back** (if any)

The logs will tell us **exactly** where the flow breaks!
