# Jitsi Meet Server Setup for ZealChat

This guide covers the complete setup of Jitsi Meet with JWT authentication for ZealChat's self-hosted calling system.

## Part 1: Server Configuration (Already Completed)

You've already completed:
- ✅ Ubuntu VPS setup on Contabo
- ✅ Docker installation
- ✅ Firewall configuration (ports 80, 443, 10000/UDP, 3478/UDP, 5349/TCP)
- ✅ DNS configuration (call.yourdomain.com pointing to server IP)
- ✅ Jitsi Docker deployment

## Part 2: Jitsi JWT Authentication Configuration

### Step 1: Generate Application Secret

On your Jitsi server, generate a secure secret key:

```bash
openssl rand -hex 32
```

Save this output - you'll need it for:
1. Jitsi server configuration
2. Firebase Cloud Functions environment variable

### Step 2: Configure Jitsi Docker Environment

Edit your Jitsi `.env` file on the server:

```bash
cd /opt/zealchat/docker-jitsi-meet
nano .env
```

Update these JWT-related settings:

```bash
# Security
ENABLE_AUTH=1
ENABLE_GUESTS=0
AUTH_TYPE=jwt

# JWT Configuration
JWT_APP_ID=zealchat
JWT_APP_SECRET=your_generated_secret_from_step1
JWT_ACCEPTED_ISSUERS=zealchat
JWT_ACCEPTED_AUDIENCES=jitsi
JWT_ASAP_KEYSERVER=https://call.yourdomain.com
JWT_ALLOW_EMPTY=0
JWT_AUTH_TYPE=token
JWT_TOKEN_AUTH_MODULE=token_verification

# Public URL
PUBLIC_URL=https://call.yourdomain.com

# Disable public access
ENABLE_LOBBY=0
ENABLE_GUESTS=0
```

### Step 3: Configure Prosody for JWT

Edit the Prosody configuration in your Docker setup:

```bash
# This is typically auto-configured by docker-jitsi-meet
# But verify these settings exist in:
# /opt/zealchat/docker-jitsi-meet/prosody/prosody.cfg.lua

plugin_paths = { "/prosody-plugins/" }
VirtualHost "call.yourdomain.com"
    authentication = "token"
    app_id = "zealchat"
    app_secret = "your_generated_secret_from_step1"
    allow_empty_token = false
```

### Step 4: Restart Jitsi Services

```bash
cd /opt/zealchat/docker-jitsi-meet
docker compose down
docker compose up -d
```

Check logs to verify JWT is enabled:

```bash
docker compose logs -f prosody
```

You should see messages about JWT token authentication being enabled.

### Step 5: Test JWT Authentication

Try accessing your Jitsi server directly in a browser:

```
https://call.yourdomain.com/test-room
```

**Expected behavior:** You should be blocked from joining without a valid JWT token.

## Part 3: Firebase Cloud Functions Configuration

### Set the Jitsi Secret Environment Variable

On your development machine, set the Firebase environment variable:

```bash
firebase functions:config:set jitsi.app_secret="your_generated_secret_from_step1"
```

Verify it's set:

```bash
firebase functions:config:get
```

You should see:

```json
{
  "jitsi": {
    "app_secret": "your_secret_here"
  }
}
```

### Update the Jitsi Configuration in Cloud Functions

Edit `functions/src/calls/jitsiCallFunctions.ts` and update:

```typescript
const JITSI_CONFIG = {
  // Your actual domain
  serverDomain: "call.yourdomain.com",
  
  // Must match Jitsi server config
  appId: "zealchat",
  
  // Will be loaded from environment
  appSecret: process.env.JITSI_APP_SECRET || functions.config().jitsi?.app_secret,
  
  // Token valid for 1 hour
  tokenExpiration: 3600,
};
```

### Update Flutter App Configuration

Edit `lib/features/calls/services/jitsi_call_service.dart` and update the server URL:

```dart
final options = JitsiMeetConferenceOptions(
  serverURL: 'https://call.yourdomain.com', // Replace with your actual domain
  room: roomId,
  token: jwtToken,
  // ... rest of config
);
```

### Deploy Cloud Functions

```bash
cd functions
npm run build
cd ..
firebase deploy --only functions:generateJitsiTokens,functions:updateCallStatusOnJoin,functions:handleJitsiCallTimeout,functions:calculateCallDuration
```

## Part 4: Verify End-to-End

### Test 1: Verify JWT Configuration

Call the verification function from Flutter:

```dart
final functions = FirebaseFunctions.instance;
final result = await functions.httpsCallable('verifyJitsiConfig').call();
print(result.data);
```

Expected output:
```json
{
  "success": true,
  "config": {
    "serverDomain": "call.yourdomain.com",
    "appId": "zealchat",
    "secretConfigured": true,
    "tokenExpiration": 3600
  },
  "testTokenGenerated": true
}
```

### Test 2: Create a Test Call

From Flutter app:

```dart
final callId = await jitsiCallService.initiateCall(
  conversationId: 'test_conv',
  recipientIds: ['recipient_user_id'],
  type: 'video',
  initiatorName: 'Test User',
);

print('Call ID: $callId');
```

Check Firestore:
1. Call document should be created with `status: "initiating"`
2. After ~1 second, Cloud Function should update to `status: "ringing"`
3. Each participant should have a `jwtToken` field

### Test 3: Join the Call

```dart
final call = await jitsiCallService.getCall(callId);
final myParticipant = call.participants[currentUserId];

await jitsiCallService.joinConference(
  callId: callId,
  roomId: call.roomId,
  jwtToken: myParticipant.jwtToken!,
  displayName: 'Test User',
  avatarUrl: 'https://...',
  isVideoCall: true,
);
```

**Expected:** Jitsi conference should open and connect successfully.

## Part 5: SSL Certificate Setup

If you haven't set up SSL yet, use Let's Encrypt with Docker:

```bash
cd /opt/zealchat/docker-jitsi-meet

# Update .env
echo "ENABLE_LETSENCRYPT=1" >> .env
echo "LETSENCRYPT_DOMAIN=call.yourdomain.com" >> .env
echo "LETSENCRYPT_EMAIL=admin@yourdomain.com" >> .env

# Restart with SSL
docker compose down
docker compose up -d
```

Verify SSL:

```bash
curl -I https://call.yourdomain.com
```

Should return `200 OK` with valid SSL certificate.

## Part 6: Production Checklist

Before going live:

- [ ] JWT secret is strong (32+ characters, randomly generated)
- [ ] JWT secret is stored securely (Firebase config, not in code)
- [ ] Server firewall rules are active
- [ ] SSL certificate is valid and auto-renewing
- [ ] Jitsi logs show JWT authentication is working
- [ ] Firebase security rules for calls collection are deployed
- [ ] Test calls work between two real devices (not just emulator)
- [ ] FCM notifications are working for incoming calls
- [ ] Call timeout (30s) is working correctly
- [ ] Call history is being saved properly

## Troubleshooting

### "Token verification failed" Error

**Cause:** JWT secret mismatch between Jitsi server and Cloud Functions

**Fix:**
1. Verify secret in Jitsi `.env` matches Firebase config
2. Restart Jitsi Docker containers
3. Redeploy Cloud Functions
4. Clear any cached tokens

### "403 Forbidden" When Joining Room

**Cause:** JWT token expired or invalid

**Fix:**
- Tokens expire after 1 hour
- Generate new token by creating new call
- Check `exp` claim in JWT (use jwt.io to decode)

### No Video/Audio Connection

**Cause:** Firewall blocking UDP traffic

**Fix:**
```bash
# On Jitsi server
sudo ufw status
# Ensure 10000/UDP is open
sudo ufw allow 10000/udp
```

### Call Notifications Not Working

**Cause:** FCM notification function not triggered

**Fix:**
1. Check Cloud Function logs: `firebase functions:log`
2. Verify `generateJitsiTokens` updated status to "ringing"
3. Check `sendIncomingCallNotification` function is deployed (Task #5)

## Monitoring

View Cloud Function logs:

```bash
# All Jitsi functions
firebase functions:log --only generateJitsiTokens,updateCallStatusOnJoin,handleJitsiCallTimeout

# Real-time logs
firebase functions:log --follow
```

View Jitsi server logs:

```bash
cd /opt/zealchat/docker-jitsi-meet
docker compose logs -f web
docker compose logs -f prosody
docker compose logs -f jicofo
```

## Security Best Practices

1. **Never commit secrets to Git**
   - Add `.env` to `.gitignore`
   - Use Firebase environment config for secrets

2. **Rotate secrets regularly**
   - Generate new JWT secret every 90 days
   - Update both Jitsi and Firebase config

3. **Monitor access logs**
   - Check for unauthorized access attempts
   - Alert on unusual call patterns

4. **Rate limiting**
   - Limit calls per user per hour (implement in Cloud Function)
   - Block spam calls

5. **HTTPS only**
   - Never allow HTTP traffic
   - Force HTTPS redirects

## Cost Estimation

For 100 concurrent calls on Contabo VPS:

- **VPS:** ~$10-20/month (8GB RAM, 4 vCPU)
- **Bandwidth:** Included (usually 1TB+)
- **Firebase Functions:** ~$5-10/month (based on call volume)
- **Total:** ~$15-30/month

Compare to:
- **100ms:** ~$100-500/month (usage-based)
- **Twilio Video:** ~$200-1000/month
- **Agora:** ~$150-800/month

**Savings:** 80-95% cost reduction with self-hosted Jitsi

## Support

- **Jitsi Documentation:** https://jitsi.github.io/handbook/
- **JWT Auth Guide:** https://github.com/jitsi/lib-jitsi-meet/blob/master/doc/tokens.md
- **Docker Jitsi Meet:** https://github.com/jitsi/docker-jitsi-meet

## Next Steps

After completing this setup:

1. **Task #5:** Deploy `sendIncomingCallNotification` Cloud Function
2. **Task #6:** Build incoming call screen UI
3. **Task #7:** Build active call screen UI with controls
4. **Tasks #8-12:** Implement call flows and history
5. **Task #13:** Remove old 100ms code
6. **Tasks #14-15:** End-to-end testing
