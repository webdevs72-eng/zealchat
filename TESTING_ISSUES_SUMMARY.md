# ZealChat Testing - Issues Summary & Status

## 📋 **Issues Reported**

### ✅ **Issue #1: FCM Notifications Not Working**
**Status**: FIXED ✓  
**Deployment**: Commit `0676875` - Deployed to Railway

**Problem:**
- Users not receiving FCM notifications when messages sent
- Firestore triggers (Cloud Functions) not migrated to Railway

**Root Cause:**
- Firebase Cloud Functions triggers (`onCreate`, `onUpdate`) run automatically on Firebase
- On Railway Express server, these triggers were defined but never executed
- Functions were exported but not registered as listeners

**Solution:**
- Created `backend/src/triggers/firestoreListeners.ts`
- Implemented real-time Firestore `.onSnapshot()` listeners
- Listeners run continuously in Express app (not event-driven)
- Added duplicate processing prevention with tracking set
- Listeners handle:
  - Message create → Updates unread counts + sends FCM
  - Message update → Sends FCM after upload completes
  - Merchant follow/unfollow → Notifies merchant
  - New product → Notifies all followers

**Changes:**
```
✓ backend/src/triggers/firestoreListeners.ts (NEW)
✓ backend/src/server.ts (initialize listeners on startup)
✓ backend/src/firebase-functions-mock.ts (expose handler functions)
```

**Testing:**
1. Send a message from User A to User B
2. User B should receive FCM notification within 2-3 seconds
3. Check Railway logs for: `📨 [Listener] New message detected`
4. Check Railway logs for: `✅ [Listener] Processed new message`

---

### ✅ **Issue #2: Chat Transfer 404 Error**
**Status**: FIXED ✓  
**Deployment**: Commit `0676875` - Deployed to Railway

**Problem:**
- In-chat money transfer failed with: `POST /api/v1/transfers/chat not found`

**Root Cause:**
- `chatTransfer` function exists in `backend/src/wallet/chatTransfer.ts`
- Route was never registered in `backend/src/routes/transfer.ts`
- Transfer router only had: `/listBanks`, `/resolveAccount`, `/initiate`

**Solution:**
- Added route: `POST /api/v1/transfers/chat`
- Imported `chatTransfer` function
- Used `convertCallableToExpress()` wrapper for compatibility

**Changes:**
```
✓ backend/src/routes/transfer.ts (added /chat route)
```

**Testing:**
1. Open chat with another user
2. Tap transfer/send money button
3. Enter amount and PIN
4. Transaction should complete successfully
5. Both users should see transfer message in chat
6. Both users should receive FCM notifications

---

### ⚠️ **Issue #3: Swipe-to-Reply UX Problems**
**Status**: FLUTTER UI/UX ISSUE (not backend)  
**Action Required**: Flutter developer

**Problems:**
1. **Too Sensitive**: Triggers accidentally while scrolling vertically
2. **No Visual Feedback**: Message doesn't drag horizontally during swipe
3. **Reply Navigation Broken**: Tapping quoted message doesn't scroll to original

**Documentation Created:**
- Detailed fix guide: `FLUTTER_SWIPE_TO_REPLY_FIX.md`
- Includes:
  - Root cause analysis
  - Complete implementation code
  - Testing checklist
  - WhatsApp-style behavior specs

**Not a Backend Issue:**
- Backend correctly handles reply metadata
- Backend creates reply relationships in Firestore
- Issue is purely Flutter gesture detection and animation

**Next Steps:**
1. Share `FLUTTER_SWIPE_TO_REPLY_FIX.md` with Flutter developer
2. Implement gesture detection improvements
3. Add visual swipe animation
4. Implement scroll-to-message functionality

---

## 🚀 **Deployment Status**

**Latest Deployment**: `0676875`  
**Railway URL**: Check Railway dashboard  
**Status**: ✅ Live

**What's Deployed:**
- ✅ Firestore real-time listeners (FCM notifications)
- ✅ Chat transfer route (`/api/v1/transfers/chat`)
- ✅ Duplicate processing prevention
- ✅ Comprehensive logging for debugging

---

## 🧪 **Testing Instructions**

### **Test FCM Notifications**
```
1. User A sends message to User B
2. User B should receive notification within 2-3s
3. Check notification title/body correct
4. Tap notification → opens correct chat
5. Test all message types: text, image, video, voice
```

### **Test Chat Transfer**
```
1. Open chat with User B
2. Tap send money button
3. Enter amount ≥ 100
4. Enter correct PIN
5. Confirm transfer completes
6. Check transfer message appears in chat
7. Check both users receive FCM notifications
8. Check wallet balances updated correctly
```

### **Monitor Logs**
```bash
# Railway logs should show:
📨 [Listener] New message detected: {msgId}
✅ [Listener] Processed new message: {msgId}
📤 Sending notification to: {userId}
✅ Notification sent to {userId}
```

---

## 📊 **Known Limitations**

### **Firestore Listeners Performance**
- Listeners use Firestore `.onSnapshot()` (real-time)
- Each listener maintains an open connection
- Current listeners:
  1. Messages (`collectionGroup('messages')`)
  2. Message updates (`collectionGroup('messages')`)
  3. Merchant follows (`collection('merchant_follows')`)
  4. Products (`collection('products')`)

**Impact:**
- Minimal at current scale (< 10K active users)
- May need optimization at > 100K active users
- Alternative: Firestore event arc + pub/sub (more complex)

### **Duplicate Prevention**
- Uses in-memory Set to track processed documents
- Set clears every hour if size > 10,000 entries
- After clear, recent documents may re-trigger once
- Mitigated by idempotency keys in handlers

---

## 📝 **Files Modified**

```
✓ backend/src/triggers/firestoreListeners.ts (NEW)
✓ backend/src/server.ts (initialize listeners)
✓ backend/src/firebase-functions-mock.ts (handler exposure)
✓ backend/src/routes/transfer.ts (chat route)
✓ RAILWAY_CHAT_TESTING_CHECKLIST.md (NEW - full testing checklist)
✓ FLUTTER_SWIPE_TO_REPLY_FIX.md (NEW - Flutter UX fix guide)
✓ TESTING_ISSUES_SUMMARY.md (NEW - this file)
```

---

## ✅ **Next Steps**

### **Backend (Complete)**
- [x] Fix FCM notifications
- [x] Fix chat transfer route
- [x] Add comprehensive logging
- [x] Deploy to Railway

### **Flutter (Pending)**
- [ ] Fix swipe-to-reply sensitivity
- [ ] Add swipe visual feedback
- [ ] Implement reply navigation
- [ ] Test on iOS and Android

### **Testing (In Progress)**
- [ ] Complete full testing checklist (200+ items)
- [ ] Test all notification scenarios
- [ ] Test all chat features
- [ ] Test wallet/transfers
- [ ] Test merchant features
- [ ] Load testing (concurrent users)

---

## 🔗 **Resources**

- Full Testing Checklist: `RAILWAY_CHAT_TESTING_CHECKLIST.md`
- Flutter Fix Guide: `FLUTTER_SWIPE_TO_REPLY_FIX.md`
- Railway Dashboard: https://railway.app
- GitHub Repo: https://github.com/webdevs72-eng/zealchat

---

**Last Updated**: 2024-01-XX  
**Author**: AI Assistant  
**Status**: 2/3 Issues Fixed (1 pending Flutter work)
