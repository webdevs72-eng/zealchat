# Firebase Cloud Functions to Render Migration - Complete Analysis

## Migration Overview

**Problem:** Firebase Cloud Functions disabled due to billing card issues from your region.

**Solution:** Migrate all Cloud Functions to Render (or multiple services) while maintaining Firebase Firestore as the database.

**Status:** ✅ **FULLY FEASIBLE** - All functions can be migrated with architectural changes.

---

## Complete Function Inventory

### 📊 Total Functions: **80+ functions** across 11 systems

---

## System 1: 📞 **CALL SYSTEM** (6 functions)

### **Firestore Triggers (Must be replaced)**
1. **createDyteMeeting** - `onCreate('calls/{callId}')`
   - Creates Dyte meeting when call document is created
   - **Migration:** Call Render API from Flutter after creating call doc

2. **createHMSMeeting** - `onCreate('calls/{callId}')`
   - Creates HMS meeting when call document is created
   - **Migration:** Call Render API from Flutter after creating call doc

3. **addParticipantToMeeting** - `onUpdate('calls/{callId}')`
   - Adds participants when call is updated
   - **Migration:** Call Render API from Flutter after updating call doc

4. **onCallStatusChange** - `onUpdate('calls/{callId}')`
   - Sends system messages when call status changes
   - **Migration:** Call Render API from Flutter after status update

5. **handleHMSCallEvents** - `onWrite('/call_events/{callId}/{eventId}')`
   - Handles Realtime Database call events
   - **Migration:** Use Realtime Database triggers (still work on free tier) OR polling

6. **handleCallEvents** - `onWrite('/call_events/{callId}/{eventId}')`
   - Handles Realtime Database call events (Dyte)
   - **Migration:** Use Realtime Database triggers OR polling

### **HTTP Functions (Easy migration)**
7. **livekitCallFunctions.ts** - Multiple HTTP callable functions
   - Create meetings, tokens, etc.
   - **Migration:** Convert to Express REST endpoints on Render

---

## System 2: 🔔 **FCM NOTIFICATION SYSTEM** (3 triggers + 1 scheduled)

### **Firestore Triggers (Must be replaced)**
1. **sendFCMNotification** - `onCreate('fcm_notifications/{notificationId}')`
   - Sends FCM when document is created
   - **Migration:** Call Render API from Flutter/other triggers

2. **sendFCMTopicNotification** - `onCreate('fcm_topic_notifications/{notificationId}')`
   - Sends topic notifications
   - **Migration:** Call Render API from Flutter

3. **cleanupOldNotifications** - `schedule('every 24 hours')`
   - Cleans old notification records
   - **Migration:** Render Cron Job

---

## System 3: 💬 **CHAT NOTIFICATION SYSTEM** (3 triggers)

### **Firestore Triggers (Must be replaced)**
1. **sendChatMessageNotification** - `onCreate('conversations/{conversationId}/messages/{messageId}')`
   - Sends FCM when message is created
   - **Migration:** Call Render API from Flutter after sending message

2. **sendChatNotificationOnUploadComplete** - `onUpdate('conversations/{conversationId}/messages/{messageId}')`
   - Sends FCM after file upload completes
   - **Migration:** Call Render API from Flutter after upload

3. **cleanupOldChatNotifications** - `schedule('every 24 hours')`
   - Cleanup job
   - **Migration:** Render Cron Job

---

## System 4: 💳 **BILL PAYMENT SYSTEM** (3 HTTP functions)

### **HTTP Callable Functions (Easy migration)**
1. **processBillPaymentV2** - `https.onCall()`
   - Main bill payment processing
   - **Migration:** Convert to Express POST endpoint

2. **validateBillRecipient** - `https.onCall()`
   - Pre-validates meter numbers, etc.
   - **Migration:** Convert to Express POST endpoint

3. **requeryTransactionStatus** - `https.onCall()`
   - Requery pending transactions
   - **Migration:** Convert to Express POST endpoint

### **Scheduled Functions**
4. **scheduledCleanup** - `schedule('0 2 * * *')`
   - Daily cleanup at 2 AM
   - **Migration:** Render Cron Job

---

## System 5: 🪝 **WEBHOOK SYSTEM** (3 HTTP endpoints)

### **HTTP Functions (Easy migration)**
1. **unifiedWebhook** - `https.onRequest()`
   - Master webhook router for all providers
   - **Migration:** Express POST endpoint on Render

2. **payscribeWebhook** - `https.onRequest()`
   - Legacy Payscribe webhook
   - **Migration:** Express POST endpoint

3. **strowalletWebhook** - `https.onRequest()`
   - Legacy StroWallet webhook
   - **Migration:** Express POST endpoint

---

## System 6: 🏪 **MERCHANT SYSTEM** (3 triggers)

### **Firestore Triggers (Must be replaced)**
1. **onMerchantApplicationSubmitted** - `onWrite('merchants/{merchantId}')`
   - Notifies when merchant applies
   - **Migration:** Call Render API from Flutter after submission

2. **onMerchantApplicationReviewed** - `onUpdate('merchants/{merchantId}')`
   - Notifies merchant of review result
   - **Migration:** Call Render API from admin panel after review

3. **notifyFollowersOfNewProduct** - `onCreate('products/{productId}')`
   - Notifies followers when merchant adds product
   - **Migration:** Call Render API from Flutter after creating product

---

## System 7: 🛒 **ORDER SYSTEM** (5 functions)

### **Firestore Triggers (Must be replaced)**
1. **updateMerchantStats** - `onDocumentWritten('orders/{orderId}')`
   - Updates merchant statistics
   - **Migration:** Call Render API from Flutter after order changes

2. **updateCustomerStats** - `onDocumentWritten('orders/{orderId}')`
   - Updates customer statistics
   - **Migration:** Call Render API from Flutter after order changes

3. **onOrderCreated** - `onCreate('orders/{orderId}')`
   - Sends notifications on new order
   - **Migration:** Call Render API from Flutter after creating order

### **HTTP Functions**
4. **resolveFrozenOrder** - `https.onCall()`
   - Admin resolves disputed orders
   - **Migration:** Convert to Express POST endpoint

### **Scheduled Functions**
5. **processOrderTimeouts** - `schedule('every 1 minutes')`
   - Handles order timeouts and reminders
   - **Migration:** Render Cron Job (every 1-5 minutes)

---

## System 8: 🔒 **PIN SYSTEM** (5 HTTP functions)

### **HTTP Callable Functions (Easy migration)**
1. **setPIN** - `https.onCall()`
2. **verifyPIN** - `https.onCall()`
3. **changePIN** - `https.onCall()`
4. **resetPIN** - `https.onCall()`
5. **checkPINStatus** - `https.onCall()`

**Migration:** Convert all to Express POST endpoints

---

## System 9: 💰 **WALLET & TRANSFER SYSTEM** (4 HTTP functions)

### **HTTP Callable Functions (Easy migration)**
1. **chatTransfer** - `https.onCall()`
   - Send money between users
2. **initiateTransfer** - `https.onCall()`
   - Bank transfer from wallet
3. **resolveAccountNumber** - `https.onCall()`
   - Validate bank account
4. **listBanks** - `https.onCall()`
   - Get bank list

**Migration:** Convert to Express POST endpoints

---

## System 10: 💎 **ZEALPOINTS SYSTEM** (7 HTTP functions)

### **HTTP Callable Functions (Easy migration)**
1. **getZealPointBalance** - `https.onCall()`
2. **getZealPointTransactions** - `https.onCall()`
3. **getZealPointStats** - `https.onCall()`
4. **calculateZealPointDiscount** - `https.onCall()`
5. **giftZealPoints** - `https.onCall()`
6. **revokeZealPoints** - `https.onCall()`
7. **updateZealPointSettings** - `https.onCall()`

**Migration:** Convert to Express POST endpoints

---

## System 11: 👨‍💼 **ADMIN SYSTEM** (13 HTTP functions)

### **HTTP Callable Functions (Easy migration)**
1. **getDashboardStats** - `https.onCall()`
2. **getTransactionReports** - `https.onCall()`
3. **getAPILogs** - `https.onCall()`
4. **getTempErrors** - `https.onCall()`
5. **makeUserAdmin** - `https.onCall()`
6. **approveTransaction** - `https.onCall()`
7. **rejectTransaction** - `https.onCall()`
8. **updatePayscribeConfig** - `https.onCall()`
9. **updateStroWalletConfig** - `https.onCall()`
10. **updateProfitSettings** - `https.onCall()`
11. **checkVTUNaijaBalance** - `https.onCall()`
12. **checkStroWalletBalance** - `https.onCall()`
13. **getCloudFunctionIP** - `https.onCall()`

**Migration:** Convert to Express POST endpoints

---

## System 12: 🔔 **NOTIFICATION TRIGGERS** (8 triggers)

### **Firestore Triggers (Must be replaced)**
1. **onUserRegistration** - `onCreate('users/{userId}')`
2. **onBillPaymentComplete** - `onUpdate('bill_payment_transactions/{transactionId}')`
3. **onDepositComplete** - `onWrite('checkout_transactions/{transactionId}')`
4. **onReviewCreated** - `onCreate('products/{productId}/reviews/{reviewId}')`
5. **onMerchantReviewCreated** - `onCreate('merchants/{merchantId}/reviews/{reviewId}')`
6. **onMerchantFollowed** - `onCreate('merchant_follows/{followId}')`
7. **onMerchantUnfollowed** - `onDelete('merchant_follows/{followId}')`
8. **onMessageCreate** - `onCreate('conversations/{convId}/messages/{msgId}')`

**Migration:** Call Render API from Flutter after each action

### **Scheduled Functions**
9. **sendAnnouncement** - `https.onCall()` + `processScheduledAnnouncements` - `schedule('every 1 minutes')`
10. **checkVTUBalanceScheduled** - `schedule('every 1 hours')`

---

## System 13: 💳 **CHECKOUT SYSTEM** (3 functions)

### **HTTP Functions (Easy migration)**
1. **generateCheckoutLink** - `https.onCall()`
2. **payscribeVirtualAccountWebhook** - `https.onRequest()`
3. **strowalletCheckoutWebhook** - `https.onRequest()`

---

## System 14: ⭐ **REVIEW SYSTEM** (2 triggers)

### **Firestore Triggers (Must be replaced)**
1. **onProductReviewCreated** - `onCreate('products/{productId}/reviews/{reviewId}')`
2. **onMerchantReviewCreated** - `onCreate('merchants/{merchantId}/reviews/{reviewId}')`

---

## System 15: 👥 **FOLLOW SYSTEM** (3 triggers)

### **Firestore Triggers (Must be replaced)**
1. **onMerchantFollowed** - `onCreate('merchant_follows/{followId}')`
2. **onMerchantUnfollowed** - `onDelete('merchant_follows/{followId}')`
3. **notifyFollowersOfNewProduct** - `onCreate('products/{productId}')`

---

## System 16: 💬 **MESSAGING SYSTEM** (1 trigger)

### **Firestore Triggers (Must be replaced)**
1. **onMessageCreate** - `onCreate('conversations/{convId}/messages/{msgId}')`

---

## Migration Strategy Summary

### ✅ **EASY MIGRATION** (~60 functions)
**All HTTP Callable (`https.onCall`) and Request (`https.onRequest`) functions**
- Simply convert to Express REST endpoints
- No architectural changes needed
- **Services:**
  - Bill Payments
  - Webhooks
  - PIN System
  - Wallet/Transfer
  - ZealPoints
  - Admin Panel
  - Checkout

### ⚠️ **REQUIRES CHANGES** (~20 functions)
**All Firestore Triggers (`onCreate`, `onUpdate`, `onWrite`, `onDelete`)**
- **Options:**
  1. **Call Render API from Flutter** (Recommended)
  2. **Firestore Extension + Eventarc** (Still uses Firebase, may work on free tier)
  3. **Polling Service** (Less efficient)
  4. **Client-side logic** (Move trigger logic to Flutter)

**Services:**
  - Call System
  - FCM Notifications
  - Chat Notifications
  - Order Stats
  - Merchant Applications
  - Review Notifications
  - Follow Notifications

### 🕐 **SCHEDULED FUNCTIONS** (~8 functions)
**Replace with Render Cron Jobs**
- Render supports cron jobs (every minute to monthly)
- Or use external cron service (cron-job.org, EasyCron)

**Services:**
  - Cleanup jobs
  - Order timeout processing
  - Balance checks
  - Announcement processing

---

## Recommended Render Architecture

### **Option A: Single Monolithic Service** (Simplest)
```
Render Web Service (Node.js/Express)
├── /api/bill-payments/*
├── /api/calls/*
├── /api/admin/*
├── /api/wallet/*
├── /api/zealpoints/*
├── /api/webhooks/*
├── /api/notifications/*
└── /api/triggers/* (called from Flutter)

+ Render Cron Jobs (5-8 scheduled tasks)
```

**Cost:** $7-25/month

---

### **Option B: Microservices** (Better for scale)
```
Service 1: Bill Payments + Webhooks
Service 2: Calls + Notifications
Service 3: Admin + Reports
Service 4: Wallet + Transfers + ZealPoints
Service 5: Trigger Handler (all Firestore replacements)

+ Render Cron Jobs
```

**Cost:** Free tier (512MB each) or $7/service

---

## Critical Considerations

### 🔥 **Firebase Admin SDK Still Works**
- ✅ Firestore read/write from Render
- ✅ FCM sending from Render
- ✅ Firebase Auth verification from Render
- ✅ Realtime Database from Render
- ✅ Storage from Render

**You only lose:** Cloud Functions hosting, Firestore triggers

---

### 🔐 **Authentication**
Currently using `context.auth` from Firebase callable functions.

**Migration:**
1. Flutter sends Firebase ID token in header
2. Render verifies token with Firebase Admin SDK
3. Extract user ID and proceed

---

### 🌐 **Environment Variables Needed**
```env
# Firebase
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_PRIVATE_KEY=...
FIREBASE_CLIENT_EMAIL=...

# Payscribe
PAYSCRIBE_PUBLIC_KEY=...
PAYSCRIBE_SECRET_KEY=...
PAYSCRIBE_WEBHOOK_SECRET=...

# StroWallet
STROWALLET_API_KEY=...
STROWALLET_WEBHOOK_SECRET=...

# LiveKit
LIVEKIT_API_KEY=...
LIVEKIT_API_SECRET=...

# HMS
HMS_API_KEY=...
HMS_API_SECRET=...

# Dyte
DYTE_API_KEY=...
DYTE_ORG_ID=...
```

---

## Next Steps

### **Phase 1: Critical Systems (Week 1)**
1. ✅ Migrate Webhooks (Payscribe, StroWallet)
2. ✅ Migrate Bill Payment system
3. ✅ Migrate Wallet/Transfer system
4. ✅ Update Flutter app to call Render APIs

### **Phase 2: Notifications (Week 2)**
1. ✅ Migrate FCM trigger replacement
2. ✅ Migrate Chat notifications
3. ✅ Migrate Order notifications
4. ✅ Update Flutter to call notification APIs

### **Phase 3: Everything Else (Week 3)**
1. ✅ Migrate Admin panel
2. ✅ Migrate ZealPoints
3. ✅ Migrate Call system
4. ✅ Migrate scheduled jobs

### **Phase 4: Testing & Deployment (Week 4)**
1. ✅ Test all endpoints
2. ✅ Monitor for errors
3. ✅ Optimize performance
4. ✅ Decommission Firebase Functions

---

## Cost Comparison

### **Firebase Blaze (Current - Unavailable)**
- ~$10-50/month (estimated based on usage)

### **Render Migration**
- **Free Tier:** $0 (limited to 512MB RAM, sleeps after 15min)
- **Starter:** $7/month per service
- **Standard:** $25/month per service

**Recommendation:** Start with 1-2 services at $7-14/month total

---

## Questions to Answer

1. **Do you want a single monolithic service or microservices?**
   - Monolithic = simpler, 1 Render service
   - Microservices = better scalability, multiple services

2. **What's your budget?**
   - $0 (free tier with limitations)
   - $7-25/month (recommended)
   - $50+/month (multiple services)

3. **Migration timeline?**
   - Urgent (1 week): Focus on critical systems only
   - Normal (2-4 weeks): Full migration properly
   - Gradual (1-3 months): Migrate system by system

---

## Ready to Start?

I can:
1. ✅ Create the Express server structure for Render
2. ✅ Convert all HTTP functions to REST endpoints
3. ✅ Create trigger replacement APIs
4. ✅ Update Flutter app to call new endpoints
5. ✅ Set up Render deployment configuration
6. ✅ Create migration scripts

**What do you want to do first?**
