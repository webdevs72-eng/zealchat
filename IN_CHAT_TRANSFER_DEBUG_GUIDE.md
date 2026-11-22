# In-Chat Transfer Debug Guide

## ✅ Implementation Status

### Cloud Function
- **Status**: ✅ DEPLOYED (2026-10-24T12:20:40 UTC)
- **Name**: `peerToPeerTransfer`
- **Region**: `us-central1`
- **Runtime**: Node.js 20
- **Type**: Callable (HTTPS)

### Flutter App
- **Status**: ✅ CORRECTLY IMPLEMENTED
- **File**: `lib/features/chats/widgets/chat_transfer_modal.dart`
- **Calls**: Cloud Function via `FirebaseFunctions.instance.httpsCallable('peerToPeerTransfer')`

---

## 🐛 Issues Fixed

### 1. **Network Timeout Handling**
**Problem**: When network is slow, the function call times out and leaves the UI stuck in loading state.

**Solution**: Added 60-second timeout with proper error handling:
```dart
final callable = FirebaseFunctions.instance.httpsCallable(
  'peerToPeerTransfer',
  options: HttpsCallableOptions(
    timeout: const Duration(seconds: 60),
  ),
);

final result = await callable.call({...}).timeout(
  const Duration(seconds: 60),
  onTimeout: () {
    throw Exception('Transfer request timed out. Please check your connection and try again.');
  },
);
```

### 2. **"Unauthenticated" Error on Retry**
**Problem**: After first attempt times out, retry fails with "unauthenticated" error.

**Root Cause**: 
- Firebase auth token might expire during long operations
- App not checking auth state before retry

**Solution**: 
- Added explicit auth check at start of `_executeTransfer()`
- Added user-friendly error message for unauthenticated state
- Better error code handling with specific messages

```dart
final user = ref.read(currentUserProvider);
if (user == null) {
  setState(() {
    _errorMessage = 'Session expired. Please close and reopen the app, then try again.';
    _isProcessing = false;
  });
  return;
}
```

### 3. **Better Error Messages**
**Before**: Generic "Transfer failed" message
**After**: Specific messages based on error code:

| Error Code | User-Friendly Message |
|------------|----------------------|
| `unauthenticated` | Session expired. Please close and reopen the app, then try again. |
| `permission-denied` | Invalid PIN (shows remaining attempts) |
| `failed-precondition` | Insufficient balance / PIN locked |
| `invalid-argument` | Invalid transfer details / Amount too low |
| `not-found` | Recipient account not found |
| `deadline-exceeded` | Request timed out. Please check your connection and try again. |

### 4. **Swipe-to-Reply UX** ✅ FIXED
**Problem**: 
- Had to swipe LEFT for received messages, swipe RIGHT for sent messages
- Had to tap button after swiping (2-step process)

**Solution**: 
- Now: **Swipe RIGHT for BOTH** types of messages
- **Immediate reply** - no button tap needed (WhatsApp style)
- Used `DismissiblePane` with `onDismissed` callback

---

## 📋 How to Test

### Test Scenario 1: Normal Transfer
1. Open a chat with another user
2. Tap attachment icon → Transfer
3. Enter amount (e.g., ₦500)
4. Tap "Continue"
5. Review summary → Tap "Enter PIN to Confirm"
6. Enter your 4-digit PIN
7. Tap "Confirm Transfer"
8. **Expected**: Green success message with reference number
9. **Verify**: Check wallet balance decreased, transaction history updated

### Test Scenario 2: Network Timeout
1. Put phone in airplane mode or very slow network
2. Follow steps 1-7 above
3. **Expected**: After 60 seconds, shows "Transfer request timed out. Please check your connection and try again."
4. **Verify**: Loading spinner stops, UI returns to PIN entry screen
5. Turn network back on
6. Tap "Confirm Transfer" again
7. **Expected**: Should work now (no "unauthenticated" error)

### Test Scenario 3: Invalid PIN
1. Follow steps 1-6 above
2. Enter WRONG PIN (e.g., 0000)
3. **Expected**: "Invalid PIN. X attempt(s) remaining."
4. Try again with correct PIN
5. **Expected**: Transfer succeeds

### Test Scenario 4: Insufficient Balance
1. Try to send more than your wallet balance
2. **Expected**: "Insufficient balance. Your balance: ₦X.XX" at amount entry step
3. Try lower amount
4. **Expected**: Works correctly

### Test Scenario 5: Session Expired
1. Open app and wait 1 hour idle
2. Try to do transfer
3. **Expected**: "Session expired. Please close and reopen the app, then try again."

---

## 🔍 Debug Commands

### Check if Cloud Function is deployed
```bash
firebase functions:list | Select-String "peerToPeerTransfer"
```

### View recent Cloud Function logs
```bash
firebase functions:log --only peerToPeerTransfer
```

### View real-time logs (during testing)
```bash
firebase functions:log --only peerToPeerTransfer --follow
```

### Force redeploy Cloud Function
```bash
cd functions
npm run build
cd ..
firebase deploy --only functions:peerToPeerTransfer --force
```

---

## 🚨 Common Issues & Solutions

### Issue: "Function not found"
**Symptom**: `FirebaseFunctionsException: NOT_FOUND`
**Solution**: 
1. Verify function is deployed: `firebase functions:list`
2. Check `functions/src/index.ts` exports the function
3. Redeploy: `firebase deploy --only functions:peerToPeerTransfer`

### Issue: "Unauthenticated" immediately
**Symptom**: Error shows immediately without even trying
**Solution**:
1. Close and reopen the app completely
2. Sign out and sign back in
3. Check Firebase Auth console - user might be disabled

### Issue: Transfer hangs forever
**Symptom**: Loading spinner never stops
**Solution**:
1. Check Cloud Function logs for errors
2. Verify Firestore rules allow Cloud Function to write to `wallet_balances` and `wallet_transactions`
3. Check if user has `fcm_token` in Firestore (for notifications)

### Issue: "Insufficient balance" but balance is correct
**Symptom**: Error shows even when balance is enough
**Solution**:
1. Check `wallet_balances` collection in Firestore - verify `balance` field
2. Might be using old balance - refresh wallet screen first
3. Check if another transaction is in progress

---

## 📊 Architecture Diagram

```
Flutter App (chat_transfer_modal.dart)
    ↓ [FirebaseFunctions.httpsCallable]
    ↓
Cloud Function (peerToPeerTransfer.ts)
    ↓
    ├─→ Verify PIN (pinHelper.ts)
    ├─→ Check Balance (wallet_balances)
    ├─→ db.runTransaction() [ATOMIC]
    │   ├─→ Debit sender
    │   ├─→ Credit recipient
    │   ├─→ Create transaction records
    │   └─→ Commit or rollback
    ├─→ Send FCM Notifications
    └─→ Return {success, reference, amount}
```

---

## 🎯 Next Steps

1. **Test thoroughly** on slow network (3G/2G)
2. **Monitor Cloud Function logs** during testing
3. **Check FCM notifications** arrive for both sender and recipient
4. **Verify transaction history** shows correct records
5. **Test swipe-to-reply** - swipe right on any message

---

## 📝 Related Files

- **Flutter UI**: `lib/features/chats/widgets/chat_transfer_modal.dart`
- **Cloud Function**: `functions/src/wallet/peerToPeerTransfer.ts`
- **PIN Helper**: `functions/src/helpers/pinHelper.ts`
- **Function Index**: `functions/src/index.ts`
- **Chat Screen**: `lib/features/chats/screens/chat_screens.dart` (swipe-to-reply)
- **Firestore Rules**: `firestore.rules`

---

## ✨ Success Indicators

- ✅ No "unauthenticated" errors on retry
- ✅ Clear timeout messages after 60 seconds
- ✅ Specific error messages for each failure type
- ✅ Loading spinner always stops (no infinite loading)
- ✅ Both users receive FCM notifications
- ✅ Transaction history updates correctly
- ✅ Swipe right works on both sent and received messages
- ✅ Reply appears immediately on swipe (no button tap)
