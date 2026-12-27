# Railway Deployment Test Script

## Quick Health Check

```bash
# Replace YOUR_RAILWAY_URL with your actual Railway deployment URL
export RAILWAY_URL="https://your-app.railway.app"

# 1. Health Check (should show "Firestore listeners initialized")
curl $RAILWAY_URL/health
```

Expected response:
```json
{
  "status": "ok",
  "message": "ZealChat Backend is running",
  "timestamp": "2024-01-XX...",
  "listeners": "Firestore listeners initialized"
}
```

---

## Test Presence System (Online Status)

```bash
# 2. Send heartbeat (simulates user going online)
curl -X POST $RAILWAY_URL/api/v1/presence/heartbeat \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "test_user_123",
    "conversationId": "conv_456"
  }'
```

Expected response:
```json
{
  "success": true,
  "data": {
    "userId": "test_user_123",
    "isOnline": true,
    "lastSeen": "2024-01-XX...",
    "currentConversation": "conv_456"
  }
}
```

```bash
# 3. Get presence status
curl $RAILWAY_URL/api/v1/presence/test_user_123
```

Expected response:
```json
{
  "success": true,
  "data": {
    "userId": "test_user_123",
    "isOnline": true,
    "lastSeen": "2024-01-XX...",
    "currentConversation": "conv_456"
  }
}
```

```bash
# 4. Batch get presence (up to 100 users)
curl -X POST $RAILWAY_URL/api/v1/presence/batch \
  -H "Content-Type: application/json" \
  -d '{
    "userIds": ["test_user_123", "test_user_456", "test_user_789"]
  }'
```

Expected response:
```json
{
  "success": true,
  "data": {
    "test_user_123": {
      "userId": "test_user_123",
      "isOnline": true,
      "lastSeen": "2024-01-XX...",
      "currentConversation": "conv_456"
    },
    "test_user_456": {
      "userId": "test_user_456",
      "isOnline": false,
      "lastSeen": "2024-01-XX..."
    },
    "test_user_789": {
      "userId": "test_user_789",
      "isOnline": false,
      "lastSeen": null
    }
  }
}
```

---

## Test Typing Indicators

```bash
# 5. Set typing indicator (shows "User is typing..." in chat)
curl -X POST $RAILWAY_URL/api/v1/presence/typing \
  -H "Content-Type: application/json" \
  -d '{
    "conversationId": "conv_456",
    "userId": "test_user_123",
    "isTyping": true
  }'
```

Expected response:
```json
{
  "success": true,
  "message": "Typing indicator set"
}
```

```bash
# 6. Get who's typing in a conversation
curl $RAILWAY_URL/api/v1/presence/typing/conv_456
```

Expected response:
```json
{
  "success": true,
  "data": {
    "conversationId": "conv_456",
    "typingUsers": ["test_user_123"]
  }
}
```

---

## Test Unread Counts System

```bash
# 7. Get all unread counts for a user
curl $RAILWAY_URL/api/v1/presence/unread?userId=test_user_123
```

Expected response:
```json
{
  "success": true,
  "data": {
    "conv_456": 5,
    "conv_789": 2,
    "conv_012": 10
  }
}
```

```bash
# 8. Mark conversation as read (reset unread count to 0)
curl -X POST $RAILWAY_URL/api/v1/presence/unread/reset \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "test_user_123",
    "conversationId": "conv_456"
  }'
```

Expected response:
```json
{
  "success": true,
  "message": "Unread count reset"
}
```

---

## Test Chat Transfer (P2P Payment)

```bash
# 9. Send money in a chat
curl -X POST $RAILWAY_URL/api/v1/transfers/chat \
  -H "Content-Type: application/json" \
  -d '{
    "senderId": "test_user_123",
    "recipientId": "test_user_456",
    "amount": 500,
    "pin": "1234",
    "conversationId": "conv_456"
  }'
```

Expected response (success):
```json
{
  "success": true,
  "data": {
    "transactionId": "txn_...",
    "amount": 500,
    "fee": 0,
    "status": "completed",
    "timestamp": "2024-01-XX..."
  }
}
```

Expected response (insufficient funds):
```json
{
  "success": false,
  "error": "Insufficient balance"
}
```

Expected response (wrong PIN):
```json
{
  "success": false,
  "error": "Invalid PIN"
}
```

---

## Test Wallet Real-Time Updates

```bash
# 10. Get wallet balance
curl $RAILWAY_URL/api/v1/wallet/balance?userId=test_user_123
```

Expected response:
```json
{
  "success": true,
  "data": {
    "userId": "test_user_123",
    "balance": 10500.50,
    "currency": "NGN",
    "lastUpdated": "2024-01-XX..."
  }
}
```

```bash
# 11. Get transaction status (for bill payments, transfers, etc.)
curl $RAILWAY_URL/api/v1/wallet/transactions/txn_abc123/status
```

Expected response:
```json
{
  "success": true,
  "data": {
    "transactionId": "txn_abc123",
    "status": "completed",
    "amount": 500,
    "type": "bill_payment",
    "timestamp": "2024-01-XX...",
    "processingStep": null
  }
}
```

---

## Test FCM Notifications (Automatic)

**This happens automatically when messages are sent:**

1. User A sends a message in Firestore (`/conversations/{convId}/messages`)
2. Railway server detects new message via `.onSnapshot()` listener
3. Server checks:
   - ✅ Message was created AFTER listener started (no historical spam)
   - ✅ `notification_sent` field is not `true`
   - ✅ Message is within last hour
4. Server sends FCM notification to User B
5. Server marks message: `notification_sent: true`

**To verify FCM is working:**
1. Send a real message between two users in the app
2. Check Railway logs for: `📤 FCM notification sent to {userId}`
3. Recipient should receive notification on their device

---

## Automatic Cleanup (Background Tasks)

These run automatically in the background:

| Feature | Cleanup Interval | What Gets Cleaned |
|---------|-----------------|-------------------|
| Presence | 10 seconds | Users offline >30s marked as offline |
| Typing indicators | 5 seconds | Auto-clear typing status after 5s |
| Transaction status cache | 1 hour | Old transaction status entries |
| Processing data cache | 1 hour | Old bill payment processing steps |
| Processed docs tracking | 1 hour | FCM notification spam prevention set |

---

## Firestore Quota Usage (Spark Plan: 50K reads/day)

| Feature | Estimated Daily Reads | Notes |
|---------|---------------------|-------|
| Presence system | ~4,000 | 30s in-memory cache |
| Unread counts | ~2,000 | Firestore-backed, polled every 30s |
| Wallet balance | ~500 | 10s in-memory cache |
| Transaction status | ~1,000 | 5s in-memory cache |
| Dashboard stats | ~2,000 | Multi-tier caching (30s/1h/24h) |
| FCM listeners | ~100 | Only processes last hour of messages |
| **TOTAL** | **~10,000** | **20% of 50K Spark limit ✅** |

---

## Migration Status

### ✅ Completed
- FCM notifications (Firestore listeners with spam protection)
- Chat transfer route (POST /api/v1/transfers/chat)
- Online status / presence system (presenceManager.ts)
- Unread counts (unreadManager.ts)
- Wallet balance updates (walletRealtimeManager.ts)
- Deposit notifications (walletRealtimeManager.ts)
- Transaction status updates (walletRealtimeManager.ts)
- Bill payment processing steps (walletRealtimeManager.ts)
- All RTDB dependencies removed from backend

### 🔄 Needs Flutter Changes
See `RTDB_TO_RAILWAY_MIGRATION.md` for complete Flutter migration guide:
1. Remove `firebase_database` package
2. Add 20s heartbeat timer (POST to `/api/v1/presence/heartbeat`)
3. Replace RTDB listeners with Railway REST API calls
4. Update wallet/transaction UI to poll Railway APIs

### ⏸️ On Hold
- Bill payments (awaiting Payscribe signing secrets)
  - `PAYSCRIBE_SANDBOX_SIGNING_SECRET`
  - `PAYSCRIBE_LIVE_SIGNING_SECRET`

---

## Troubleshooting

### "Connection refused" or "Cannot connect"
- Check Railway deployment is running: `railway status`
- Verify Railway URL is correct (no trailing slash)
- Check Railway logs: `railway logs`

### "Firestore quota exceeded"
- Check daily usage in Firebase Console → Firestore → Usage tab
- Should be ~10K reads/day (20% of Spark limit)
- If higher, check for runaway queries or missing caching

### "Listeners not initialized"
- Check Railway logs for: `🎧 Initializing Firestore listeners...`
- Should see: `✅ Message notification listener active`
- If missing, server failed to start properly

### Online status not working
- **Backend is ready** ✅
- **Flutter needs updates** (see RTDB_TO_RAILWAY_MIGRATION.md)
- Until Flutter sends heartbeats, all users appear offline

### FCM notifications not arriving
- Check Railway logs for: `📤 FCM notification sent to {userId}`
- Verify recipient has valid FCM token in Firestore
- Check Firebase Cloud Messaging quota (Spark: unlimited)
- Test with Firebase Console → Cloud Messaging → Send test message

---

## Next Steps

1. **Test these endpoints** with your Railway URL
2. **Share RTDB_TO_RAILWAY_MIGRATION.md** with Flutter developer
3. **Wait for Flutter updates** (heartbeat timer, API calls)
4. **Test end-to-end** (online status, notifications, chat transfer)
5. **Get Payscribe secrets** to resume bill payments
6. **Complete RAILWAY_CHAT_TESTING_CHECKLIST.md** (200+ test cases)
