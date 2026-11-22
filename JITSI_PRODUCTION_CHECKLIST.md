# Jitsi Production Setup Checklist

## ✅ Server Configuration: call.zealmessenger.chat

### Step 1: Configure Jitsi JWT Secret

On your Jitsi server (`call.zealmessenger.chat`), edit the environment file:

```bash
ssh root@YOUR_SERVER_IP
cd /opt/zealchat/docker-jitsi-meet
nano .env
```

Update these values:

```bash
# Security
ENABLE_AUTH=1
ENABLE_GUESTS=0
AUTH_TYPE=jwt

# JWT Configuration
JWT_APP_ID=zealchat
JWT_APP_SECRET=YOUR_GENERATED_SECRET_HERE  # Generate with: openssl rand -hex 32
JWT_ACCEPTED_ISSUERS=zealchat
JWT_ACCEPTED_AUDIENCES=jitsi
JWT_ALLOW_EMPTY=0

# Public URL
PUBLIC_URL=https://call.zealmessenger.chat
```

Generate a secret if you haven't:
```bash
openssl rand -hex 32
```

Restart Jitsi:
```bash
docker compose down
docker compose up -d
```

### Step 2: Set Firebase Environment Variable

Set the same secret in Firebase Functions:

```bash
firebase functions:config:set jitsi.app_secret="YOUR_SECRET_FROM_STEP_1"
```

Verify it's set:
```bash
firebase functions:config:get
```

Redeploy functions with the secret:
```bash
firebase deploy --only functions:generateJitsiTokens,functions:verifyJitsiConfig
```

### Step 3: Verify Configuration

Test the configuration from Flutter:

```dart
// In your test code or admin panel
final functions = FirebaseFunctions.instance;
final result = await functions.httpsCallable('verifyJitsiConfig').call();
print(result.data);

// Expected output:
// {
//   "success": true,
//   "config": {
//     "serverDomain": "call.zealmessenger.chat",
//     "appId": "zealchat",
//     "secretConfigured": true,
//     "tokenExpiration": 3600
//   },
//   "testTokenGenerated": true
// }
```

## ✅ Code Updates Complete

All code has been updated to use `https://call.zealmessenger.chat`:

- ✅ `lib/features/calls/services/jitsi_call_service.dart` - Server URL updated
- ✅ `functions/src/calls/jitsiCallFunctions.ts` - Domain updated
- ✅ All Cloud Functions redeployed

## 🧪 Testing Checklist

### Pre-Test Requirements:
- [ ] Jitsi server running at `https://call.zealmessenger.chat`
- [ ] JWT secret configured (server + Firebase)
- [ ] SSL certificate valid
- [ ] Firewall ports open (80, 443, 10000/UDP, 3478/UDP)
- [ ] FCM tokens synced for both test users
- [ ] App built and running on real devices

### Test 1: Voice Call (App Foreground)
**Setup:**
- User A: App open on chat screen
- User B: App open on home screen

**Steps:**
1. [ ] User A taps voice call button (phone icon)
2. [ ] User A sees "Calling..." screen
3. [ ] User B sees incoming call screen within 3 seconds
4. [ ] User B sees caller name/avatar correctly
5. [ ] User B taps green "Accept" button
6. [ ] Both users see "Connecting..." then call screen
7. [ ] Both users can hear each other
8. [ ] Audio is clear, no echo/delay
9. [ ] User A taps mute button - User B can't hear
10. [ ] User A unmutes - User B can hear again
11. [ ] User A taps end button
12. [ ] Both users return to chat screen

**Expected Firestore States:**
- Initial: `status: 'initiating'`
- After 1-2s: `status: 'ringing'` (JWT tokens added)
- After accept: `status: 'active'`
- After end: `status: 'ended'`, `duration: X`

### Test 2: Video Call (App Background)
**Setup:**
- User A: App open
- User B: App in background (home screen)

**Steps:**
1. [ ] User A taps video call button
2. [ ] User B receives push notification
3. [ ] Notification shows: "Incoming video call" + caller name
4. [ ] User B taps notification
5. [ ] App opens to incoming call screen (not home)
6. [ ] User B taps accept
7. [ ] Both users see video
8. [ ] Video is smooth, not laggy
9. [ ] User B taps camera flip button
10. [ ] User B's camera switches (front/back)
11. [ ] User B taps video off button
12. [ ] User A sees black screen/avatar for User B
13. [ ] User B taps video on button
14. [ ] User A sees User B's video again
15. [ ] User B taps end button
16. [ ] Both return to chat

### Test 3: Call from Terminated State
**Setup:**
- User A: App open
- User B: App completely closed (swiped away)

**Steps:**
1. [ ] User A initiates call
2. [ ] User B receives notification (app icon + sound)
3. [ ] User B taps notification
4. [ ] App launches
5. [ ] Incoming call screen shows (within 2 seconds)
6. [ ] User B accepts
7. [ ] Call connects successfully
8. [ ] Everything works as Test 1/2

### Test 4: Call Rejection
**Setup:**
- User A: App open
- User B: App open

**Steps:**
1. [ ] User A initiates call
2. [ ] User B sees incoming call screen
3. [ ] User B taps red "Decline" button
4. [ ] User B's screen closes immediately
5. [ ] User A sees "Call declined" message
6. [ ] User A returns to chat
7. [ ] Firestore shows `status: 'ended'`, participant B `status: 'declined'`

### Test 5: Call Timeout (30 seconds)
**Setup:**
- User A: App open
- User B: Phone away, can't answer

**Steps:**
1. [ ] User A initiates call
2. [ ] Wait 30 seconds (don't answer)
3. [ ] User A sees "No answer" message
4. [ ] User B's notification disappears
5. [ ] Firestore shows `status: 'missed'`
6. [ ] User B sees "Missed call" in chat later

### Test 6: Network Quality
**Setup:**
- Poor network conditions

**Steps:**
1. [ ] Turn on airplane mode for 2 seconds during call
2. [ ] Turn off airplane mode
3. [ ] Call should reconnect automatically
4. [ ] Audio/video resumes

### Test 7: Multiple Calls
**Setup:**
- User A in call with User B
- User C tries to call User B

**Steps:**
1. [ ] User A and User B in active call
2. [ ] User C calls User B
3. [ ] User B sees "Already in a call" (or call waiting)
4. [ ] User C sees "User busy" or rings indefinitely
5. [ ] First call continues normally

## 🐛 Troubleshooting

### Issue: "JWT token not available"

**Symptoms:**
- Accept call → waiting → "Failed to join call"
- Logs show: "JWT token is null"

**Fix:**
1. Check Cloud Function logs:
   ```bash
   firebase functions:log --only generateJitsiTokens
   ```
2. Verify JWT secret is set:
   ```bash
   firebase functions:config:get
   ```
3. Check Firestore call document has `jwtToken` field
4. Redeploy if needed:
   ```bash
   firebase deploy --only functions:generateJitsiTokens
   ```

### Issue: "Failed to connect to Jitsi"

**Symptoms:**
- Call screen shows "Connecting..." forever
- Or immediate "Failed to connect"

**Fix:**
1. Verify server URL:
   - Open `https://call.zealmessenger.chat` in browser
   - Should redirect to Jitsi home page
2. Check JWT authentication:
   - Try joining without token → should be blocked
3. Check firewall:
   ```bash
   sudo ufw status
   # Should show 10000/udp ALLOW
   ```
4. Check Jitsi logs:
   ```bash
   docker compose logs -f prosody
   # Look for "token verification failed"
   ```

### Issue: No incoming call notification

**Symptoms:**
- User A calls User B
- User B never sees notification

**Fix:**
1. Check FCM token synced:
   - Open Firestore console
   - Check users/USER_ID has `fcm_token` field
2. Check Cloud Function logs:
   ```bash
   firebase functions:log --only sendJitsiIncomingCallNotification
   ```
3. Check call document status:
   - Should change from `initiating` → `ringing` within 2s
4. Test FCM manually:
   ```bash
   # Send test notification
   curl -X POST https://fcm.googleapis.com/fcm/send \
     -H "Authorization: key=YOUR_SERVER_KEY" \
     -H "Content-Type: application/json" \
     -d '{
       "to": "USER_FCM_TOKEN",
       "data": {
         "type": "incoming_call",
         "callId": "test123",
         "initiatorName": "Test User"
       }
     }'
   ```

### Issue: No audio/video

**Symptoms:**
- Call connects but can't hear/see other person

**Fix:**
1. Check app permissions:
   - Android: Settings → Apps → ZealChat → Permissions
   - Must have Camera + Microphone
2. Check Jitsi server UDP:
   ```bash
   # On server
   sudo netstat -tulpn | grep 10000
   # Should show jvb listening
   ```
3. Check network:
   - Try from different network (WiFi vs mobile data)
   - Some networks block UDP
4. Check Jitsi videobridge logs:
   ```bash
   docker compose logs -f jvb
   ```

## 📊 Monitoring

### Cloud Function Metrics
```bash
# View function execution logs
firebase functions:log

# Filter by Jitsi functions
firebase functions:log | grep Jitsi

# Check error rate
# Go to: https://console.firebase.google.com/project/flutterpay-b3e07/functions
```

### Jitsi Server Metrics
```bash
# Check running containers
docker compose ps

# Check resource usage
docker stats

# Check prosody authentication logs
docker compose logs prosody | grep -i token

# Check active conferences
docker compose logs jvb | grep "create_conference"
```

### Firestore Queries
```javascript
// Get recent calls
calls
  .where('createdAt', '>', NOW - 24h)
  .orderBy('createdAt', 'desc')
  
// Get failed calls
calls
  .where('status', '==', 'failed')
  
// Get missed calls for user
calls
  .where('participants.USER_ID.status', '==', 'missed')
```

## 🔐 Security Verification

### Checklist:
- [ ] JWT authentication enabled on Jitsi
- [ ] Guest access disabled (ENABLE_GUESTS=0)
- [ ] HTTPS only (no HTTP)
- [ ] Firestore rules deployed
- [ ] JWT secret is 32+ characters
- [ ] JWT secret stored in Firebase config (not in code)
- [ ] Tokens expire after 1 hour
- [ ] Room names are unique UUIDs
- [ ] Only participants can access calls

### Test Security:
1. Try joining Jitsi room without token → Should be blocked
2. Try using expired JWT → Should be rejected
3. Try accessing other user's call in Firestore → Should be denied
4. Try calling yourself → Should work (same user, different devices)

## 🚀 Production Deployment

### Final Steps Before Launch:

1. [ ] Complete all tests above
2. [ ] Set up monitoring/alerting
3. [ ] Document for support team
4. [ ] Train users on new call UI
5. [ ] Prepare rollback plan (keep HMS for 1 week)
6. [ ] Announce to users
7. [ ] Monitor first 24 hours closely
8. [ ] Gather user feedback
9. [ ] After 1 week: Remove HMS code (Task #13)

### Success Metrics:
- Call success rate > 95%
- Average call duration > 2 minutes
- User satisfaction > 4/5 stars
- Call quality complaints < 5%
- Cost reduction > 80%

## 📞 Support Contacts

**Jitsi Server Issues:**
- Server IP: [Your VPS IP]
- SSH: `ssh root@SERVER_IP`
- Provider: Contabo

**Firebase Issues:**
- Project: flutterpay-b3e07
- Console: https://console.firebase.google.com/project/flutterpay-b3e07

**Domain Issues:**
- Domain: zealmessenger.chat
- DNS: Check with domain provider

## 🎉 Launch Checklist

- [ ] Jitsi server configured and running
- [ ] JWT secret set on server and Firebase
- [ ] All Cloud Functions deployed
- [ ] Firestore rules deployed
- [ ] App tested on 2+ real devices
- [ ] Voice calls working
- [ ] Video calls working
- [ ] Notifications working
- [ ] Call rejection working
- [ ] Call timeout working
- [ ] Performance acceptable
- [ ] No critical bugs found
- [ ] Rollback plan ready

**When all checked: You're ready to go live! 🚀**
