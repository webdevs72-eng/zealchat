# ZealChat Railway Migration - Complete Testing Checklist

## 🎯 Overview
This checklist covers all chat system features migrated from Firebase Cloud Functions to Railway Express server. Test each feature systematically to ensure full functionality.

---

## 1. 📱 CORE MESSAGING FEATURES

### 1.1 Text Messages
- [ ] Send text message in one-on-one chat
- [ ] Send text message in group chat
- [ ] Receive text message notification (FCM)
- [ ] Message appears in chat immediately
- [ ] Message persists after app restart
- [ ] Long messages (1000+ characters) work correctly
- [ ] Messages with emojis display correctly
- [ ] Messages with special characters work

### 1.2 Media Messages
- [ ] Send image message
- [ ] Send video message
- [ ] Send voice note
- [ ] Send file/document
- [ ] Upload status shows during upload (`upload_status: uploading`)
- [ ] Notification sent AFTER upload completes (not during upload)
- [ ] Media thumbnail displays correctly
- [ ] Full media opens/plays correctly
- [ ] Media download works

### 1.3 Message Status & Delivery
- [ ] Message shows "sending" status
- [ ] Message shows "sent" status (single checkmark)
- [ ] Message shows "delivered" status (double checkmark)
- [ ] Message shows "read" status (blue checkmarks)
- [ ] Failed messages show error state
- [ ] Retry failed messages works

---

## 2. 🔔 NOTIFICATIONS SYSTEM

### 2.1 Chat Notifications (FCM)
- [ ] Receive notification for new text message
- [ ] Receive notification for new image
- [ ] Receive notification for new video
- [ ] Receive notification for new voice note
- [ ] Receive notification for new file
- [ ] Notification title shows sender name
- [ ] Notification body shows message preview (or media type)
- [ ] Clicking notification opens correct chat
- [ ] Notification includes sender avatar (Android)
- [ ] Notification sound plays
- [ ] Notification badge updates on app icon

### 2.2 Notification Filtering
- [ ] No notification when sender is blocked by receiver
- [ ] No notification when conversation is muted
- [ ] No notification for system messages (group actions)
- [ ] No notification for call messages (call history)
- [ ] No notification for deleted messages
- [ ] No notification while media is still uploading
- [ ] Mute expiration works (notifications resume after mute expires)

### 2.3 Group Chat Notifications
- [ ] Notification title shows "Sender in Group Name"
- [ ] Group notifications work for all members (except sender)
- [ ] Leaving group stops notifications
- [ ] Group admin actions trigger system messages (not FCM)

---

## 3. 💬 CONVERSATION MANAGEMENT

### 3.1 Unread Counts (RTDB)
- [ ] Unread count increments when message received
- [ ] Unread count shows on conversation list
- [ ] Unread count resets to 0 when opening chat
- [ ] Sender's unread count stays at 0 for their own messages
- [ ] Unread counts sync across devices
- [ ] Unread counts persist after app restart

### 3.2 Last Message Updates (Firestore)
- [ ] `last_message` field updates on new message
- [ ] `last_message_type` updates correctly (text/image/video/voice/file)
- [ ] `last_message_at` timestamp updates
- [ ] `last_message_sender_id` updates
- [ ] Conversation moves to top of list on new message
- [ ] Last message preview truncates correctly in list

### 3.3 Conversation List
- [ ] Conversations sorted by most recent
- [ ] Unread conversations highlighted/bold
- [ ] Archived conversations hidden from main list
- [ ] Pinned conversations stay at top
- [ ] Deleted conversations removed from list
- [ ] Empty state shows when no conversations

---

## 4. 📞 VOICE/VIDEO CALLS

### 4.1 Call Creation & Joining
- [ ] Create one-on-one audio call
- [ ] Create one-on-one video call
- [ ] Create group audio call
- [ ] Create group video call
- [ ] Join incoming call
- [ ] Reject incoming call
- [ ] Call notification appears for receiver

### 4.2 Call Functionality (LiveKit/Dyte)
- [ ] Audio quality is good
- [ ] Video quality is good
- [ ] Mute/unmute microphone works
- [ ] Enable/disable camera works
- [ ] Switch camera (front/back) works
- [ ] Speaker/earpiece toggle works
- [ ] Screen sharing works (if enabled)
- [ ] Call duration displays correctly

### 4.3 Call Termination
- [ ] End call works correctly
- [ ] Call history shows ended calls
- [ ] Missed call notification works
- [ ] Call duration recorded correctly
- [ ] Missed call system message appears in chat

---

## 5. 👥 USER INTERACTIONS

### 5.1 Blocking Users
- [ ] Block user from profile
- [ ] Blocked user cannot send messages
- [ ] Blocked user's messages not shown
- [ ] No notifications from blocked users
- [ ] Unblock user restores functionality
- [ ] Blocked list displays correctly

### 5.2 Muting Conversations
- [ ] Mute conversation (1 hour)
- [ ] Mute conversation (8 hours)
- [ ] Mute conversation (1 week)
- [ ] Mute conversation (forever)
- [ ] No notifications while muted
- [ ] Unmute conversation manually
- [ ] Auto-unmute after expiration time

---

## 6. 🏪 MERCHANT FEATURES

### 6.1 Follow/Unfollow Notifications
- [ ] Follow merchant triggers notification to merchant
- [ ] Unfollow merchant triggers notification to merchant
- [ ] Notification shows follower's phone number
- [ ] Notification includes store name
- [ ] Rate limiting prevents spam (60s cooldown)

### 6.2 Product Notifications
- [ ] New product notification sent to all followers
- [ ] Product notification includes product name and price
- [ ] Product notification includes product image
- [ ] Clicking notification opens product page
- [ ] Inactive products don't trigger notifications
- [ ] In-app notification created for each follower

---

## 7. 🛍️ ORDER SYSTEM

### 7.1 Order Notifications
- [ ] New order notification to merchant
- [ ] Order accepted notification to customer
- [ ] Order rejected notification to customer
- [ ] Order delivered notification to customer
- [ ] Order cancelled notification
- [ ] Order timeout notification

### 7.2 Order Stats Updates
- [ ] Merchant stats update on order placement
- [ ] Merchant stats update on order completion
- [ ] Customer stats update correctly
- [ ] Frozen order resolution works

---

## 8. ⭐ REVIEWS & RATINGS

### 8.1 Review Notifications
- [ ] New review notification to merchant
- [ ] Review reply notification to customer
- [ ] Review rating displays correctly
- [ ] Review text appears in notification

---

## 9. 🔧 ADMIN FEATURES

### 9.1 Admin Dashboard
- [ ] Dashboard stats load correctly
- [ ] Real-time data displays (30s cache)
- [ ] Slow-change data displays (1h cache)
- [ ] Static data displays (24h cache)
- [ ] No Firestore quota exhaustion
- [ ] API logs display correctly
- [ ] Transaction reports work

### 9.2 Admin Notifications
- [ ] New user registration alerts admin
- [ ] Bill payment alerts admin
- [ ] Deposit alerts admin
- [ ] Merchant application alerts admin

---

## 10. 📊 STATUS & CLEANUP

### 10.1 Status Management
- [ ] Status upload works
- [ ] Status view count increments
- [ ] Status appears in status tab
- [ ] Status expires after 24 hours
- [ ] Expired status cleanup runs daily
- [ ] Status deletion works

### 10.2 Scheduled Cleanup Jobs
- [ ] Old chat notification data cleaned (7 days)
- [ ] Expired statuses removed (24 hours)
- [ ] Missed call scheduler runs correctly
- [ ] Order timeout scheduler works

---

## 11. 💰 PAYMENTS & WALLET

### 11.1 Wallet Operations
- [ ] Wallet balance displays correctly
- [ ] Deposit via StroWallet works
- [ ] Deposit via checkout link works
- [ ] Withdrawal to wallet works
- [ ] Transaction history loads
- [ ] Wallet freeze/unfreeze works

### 11.2 Transfers
- [ ] Send money to ZealChat user (chat transfer)
- [ ] Send money to bank account
- [ ] Bank list loads correctly
- [ ] Account name resolution works
- [ ] Transfer PIN verification works

### 11.3 Bill Payments (ON HOLD - awaiting Payscribe signing secrets)
- [ ] ⏸️ Airtime purchase
- [ ] ⏸️ Data bundle purchase
- [ ] ⏸️ Cable TV subscription
- [ ] ⏸️ Electricity payment
- [ ] ⏸️ Transaction history
- [ ] ⏸️ Provider selection (Payscribe/VTU.ng)

---

## 12. 🎁 ZEALPOINTS SYSTEM

### 12.1 ZealPoints Operations
- [ ] ZealPoints balance displays
- [ ] Earn ZealPoints on transactions
- [ ] Redeem ZealPoints for discounts
- [ ] Gift ZealPoints to other users
- [ ] ZealPoints transaction history
- [ ] Admin can grant/revoke ZealPoints

---

## 13. 🔐 SECURITY & AUTH

### 13.1 Authentication
- [ ] Login with phone number
- [ ] OTP verification works
- [ ] Auth token generation works
- [ ] Token refresh works
- [ ] Logout works correctly
- [ ] Session expires correctly

### 13.2 PIN System
- [ ] Set transaction PIN
- [ ] Verify PIN for transactions
- [ ] Change PIN works
- [ ] Reset PIN works
- [ ] PIN lockout after failed attempts (5 attempts)
- [ ] PIN auto-unlock after timeout

### 13.3 Idempotency
- [ ] Duplicate transaction prevention works
- [ ] Idempotency key validation works
- [ ] Retry with same key returns cached result

---

## 14. 🌐 WEBHOOKS

### 14.1 StroWallet Webhooks
- [ ] Deposit webhook processes correctly
- [ ] Webhook signature validation works
- [ ] Duplicate webhook prevention works
- [ ] Failed webhook logs correctly

### 14.2 Payscribe Webhooks (ON HOLD)
- [ ] ⏸️ Bill payment webhook
- [ ] ⏸️ Webhook signature verification
- [ ] ⏸️ Transaction status updates

---

## 15. 🚨 ERROR HANDLING

### 15.1 Error Logging
- [ ] Errors logged to Firestore (`temp_errors`)
- [ ] Error details include stack trace
- [ ] Admin can view error logs
- [ ] Errors categorized correctly

### 15.2 Graceful Degradation
- [ ] Missing FCM token doesn't break flow
- [ ] Invalid user ID handled gracefully
- [ ] Network errors show user-friendly message
- [ ] Retry mechanism works for transient errors

---

## 16. 📱 PLATFORM-SPECIFIC

### 16.1 Android
- [ ] Notification channels work correctly
- [ ] Notification priority respected
- [ ] Background notifications work
- [ ] Foreground service for calls works
- [ ] Push notification permission requested

### 16.2 iOS
- [ ] APNS notifications work
- [ ] Badge count updates
- [ ] Background notifications work
- [ ] Notification sound plays
- [ ] Push notification permission requested

---

## 17. ⚡ PERFORMANCE

### 17.1 Response Times
- [ ] API endpoints respond < 2 seconds
- [ ] Real-time message delivery < 1 second
- [ ] Notification delivery < 3 seconds
- [ ] Image upload < 10 seconds
- [ ] Video upload completes successfully

### 17.2 Resource Usage
- [ ] Firestore read quota normal (< 50K/day)
- [ ] RTDB usage normal
- [ ] Railway CPU/memory normal
- [ ] No memory leaks
- [ ] Rate limiting works (60 req/min per user)

---

## 18. 🔄 FIRESTORE TRIGGERS (Migrated to Railway)

### 18.1 Message Triggers
- [x] `onMessageCreate` - Updates unread counts and last message
- [x] `sendChatMessageNotification` - Sends FCM on message create
- [x] `sendChatNotificationOnUploadComplete` - Sends FCM after upload

### 18.2 Follow Triggers
- [x] `onMerchantFollowed` - Notifies merchant of new follower
- [x] `onMerchantUnfollowed` - Notifies merchant of lost follower
- [x] `onProductCreated` - Notifies all followers of new product

### 18.3 Order Triggers
- [x] Order notifications (all stages)

### 18.4 Review Triggers
- [x] Review notifications

### 18.5 Call Triggers
- [x] Call system messages
- [x] Missed call scheduler

---

## 19. 🧪 EDGE CASES

### 19.1 Offline Scenarios
- [ ] Messages queue when offline
- [ ] Messages send when online again
- [ ] Offline indicator shows in chat
- [ ] Cached data accessible offline

### 19.2 Concurrent Users
- [ ] Multiple users in group chat work
- [ ] Race conditions handled (e.g., simultaneous reads)
- [ ] Message ordering preserved
- [ ] Conflict resolution works

### 19.3 Data Limits
- [ ] Large media files (< 10MB limit enforced)
- [ ] Long messages (< 5000 chars)
- [ ] Many unread messages handled
- [ ] Large conversation history loads correctly

---

## 20. 🔍 MONITORING & LOGS

### 20.1 Logging
- [ ] Railway logs show all requests
- [ ] Error stack traces appear in logs
- [ ] Request/response times logged
- [ ] User actions logged correctly

### 20.2 Monitoring
- [ ] Railway health check endpoint works (`/health`)
- [ ] Uptime monitoring active
- [ ] Alert on errors/downtime
- [ ] Performance metrics tracked

---

## ✅ TESTING INSTRUCTIONS

### Setup
1. Ensure Railway deployment is live
2. Ensure Firebase service account credentials are set
3. Test on both iOS and Android devices
4. Test with multiple user accounts

### Testing Flow
1. Start with authentication (Section 13)
2. Test core messaging (Section 1-3)
3. Test notifications (Section 2)
4. Test calls (Section 4) if enabled
5. Test merchant features (Section 6-8)
6. Test payments (Section 11) - skip bill payments until Payscribe keys ready
7. Test admin features (Section 9)
8. Test edge cases (Section 19)
9. Monitor logs throughout (Section 20)

### Bug Reporting
When a test fails, note:
- [ ] Feature name
- [ ] Expected behavior
- [ ] Actual behavior
- [ ] Steps to reproduce
- [ ] Error logs (from Railway)
- [ ] Device/platform details

---

## 📝 NOTES

### Known Limitations
1. **Bill Payments**: ON HOLD awaiting `PAYSCRIBE_SANDBOX_SIGNING_SECRET` and `PAYSCRIBE_LIVE_SIGNING_SECRET` env vars in Railway
2. **Firestore Triggers**: All migrated but need webhook-style conversion for full compatibility
3. **Scheduled Functions**: Now using scheduled tasks on Railway instead of Firebase Scheduler

### Critical Environment Variables Required
```bash
# Firebase
FIREBASE_PROJECT_ID
FIREBASE_CLIENT_EMAIL
FIREBASE_PRIVATE_KEY
FIREBASE_DATABASE_URL

# Payscribe (ON HOLD)
PAYSCRIBE_LIVE_API_KEY
PAYSCRIBE_LIVE_SECRET_KEY
PAYSCRIBE_LIVE_PUBLIC_KEY
PAYSCRIBE_LIVE_SIGNING_SECRET  # ⚠️ MISSING

PAYSCRIBE_SANDBOX_API_KEY
PAYSCRIBE_SANDBOX_SECRET_KEY
PAYSCRIBE_SANDBOX_PUBLIC_KEY
PAYSCRIBE_SANDBOX_SIGNING_SECRET  # ⚠️ MISSING

# StroWallet
STROWALLET_SECRET_KEY
STROWALLET_PUBLIC_KEY

# VTU.ng
VTUNG_LIVE_USERNAME
VTUNG_LIVE_PASSWORD
VTUNG_SANDBOX_USERNAME
VTUNG_SANDBOX_PASSWORD
```

---

## 🎯 PRIORITY ORDER

**HIGH PRIORITY (Test First):**
1. Core Messaging (Section 1)
2. Notifications (Section 2)
3. Conversation Management (Section 3)
4. Authentication & Security (Section 13)

**MEDIUM PRIORITY:**
5. Calls (Section 4)
6. User Interactions (Section 5)
7. Merchant Features (Section 6)
8. Wallet & Transfers (Section 11)

**LOW PRIORITY (Test Last):**
9. Admin Features (Section 9)
10. Status & Cleanup (Section 10)
11. Edge Cases (Section 19)
12. Bill Payments (Section 11.3) - **ON HOLD**

---

**Last Updated**: 2024-01-XX
**Railway Deployment ID**: 86d4a50c-0a0f-4c05-a176-9571429e5f05
**Status**: ✅ Ready for systematic testing (except bill payments)
